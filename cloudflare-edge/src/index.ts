// Al-Qur'an Global Edge Engine (Cloudflare Workers + KV + Global Edge Cache + Optional R2)
// Endpoints:
// - GET /v1/health
// - GET /v1/qsync/:reciter/:surah
// - GET /v1/qsync/:reciter/:surah/:ayah
// - GET /v1/wbw/:lang/:surah
// - GET /v1/tafsir/:edition/:surah
// - GET /v1/tafsir/:edition/:surah/:ayah
// - GET /v1/audio/everyayah/:folder/:file
// - GET /v1/audio/qcom/:path+

const RECITER_QCOM_IDS: Readonly<Record<string, number>> = {
  alafasy: 7,
  husary: 6,
  minshawy: 9,
  sudais: 3,
  abdulBasit: 2,
};

const ALLOWED_EVERYAYAH_FOLDERS: ReadonlySet<string> = new Set([
  "Alafasy_128kbps",
  "Husary_128kbps",
  "Minshawy_Murattal_128kbps",
  "Abdurrahmaan_As-Sudais_192kbps",
  "Abdul_Basit_Murattal_64kbps",
  "Ghamadi_40kbps",
]);

const TAFSIR_CONFIG: Readonly<
  Record<string, { slug?: string; qcomId?: number; isKemenag?: boolean }>
> = {
  kemenag: { isKemenag: true },
  ibnKathir: { slug: "en-tafisr-ibn-kathir", qcomId: 169 },
  jalalayn: { slug: "en-al-jalalayn" },
  maarif: { slug: "en-tafsir-maarif-ul-quran", qcomId: 168 },
};

const ALLOWED_WBW_LANGS: ReadonlySet<string> = new Set([
  "en",
  "id",
  "nl",
  "fr",
  "de",
  "zh",
  "ja",
]);

const CORS_HEADERS: Readonly<Record<string, string>> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, HEAD, OPTIONS",
  "Access-Control-Allow-Headers": "Range, Accept, Content-Type",
  "Access-Control-Expose-Headers":
    "Content-Length, Content-Range, Accept-Ranges, X-Edge-Cache, X-Edge-Colo",
};

const IMMUTABLE_CACHE_CONTROL =
  "public, max-age=2592000, s-maxage=2592000, stale-while-revalidate=604800, immutable";
const KV_TTL_SECONDS = 2592000; // 30 days

interface QComSegmentsPayload {
  audio_files?: Array<{
    verse_key: string;
    url?: string;
    segments?: number[][];
  }>;
  pagination?: {
    next_page?: number | null;
  };
}

interface NormalizedChapterSync {
  reciter: string;
  surah: number;
  segmentsByAyah: Record<string, Array<[number, number, number]>>;
  audioURLByAyah: Record<string, string>;
}

interface QComWordsPayload {
  verses?: Array<{
    verse_number: number;
    words?: Array<{
      position: number;
      char_type_name?: string;
      text_uthmani?: string;
      text?: string;
      translation?: { text?: string | null };
      transliteration?: { text?: string | null };
    }>;
  }>;
  pagination?: {
    next_page?: number | null;
  };
}

interface NormalizedChapterTafsir {
  edition: string;
  surah: number;
  ayahs: Record<string, string>;
}

function getColo(request: Request): string {
  const cf = request.cf as { colo?: string } | undefined;
  return cf?.colo ?? "EDGE";
}

function jsonResponse(
  body: unknown,
  status: number,
  colo: string,
  cacheState: string,
  cacheable = false
): Response {
  const headers = new Headers(CORS_HEADERS);
  headers.set("Content-Type", "application/json; charset=utf-8");
  headers.set("X-Edge-Colo", colo);
  headers.set("X-Edge-Cache", cacheState);
  if (cacheable) {
    headers.set("Cache-Control", IMMUTABLE_CACHE_CONTROL);
  } else {
    headers.set("Cache-Control", "no-store");
  }
  return new Response(JSON.stringify(body), { status, headers });
}

function rawJsonResponse(
  jsonText: string,
  colo: string,
  cacheState: string
): Response {
  const headers = new Headers(CORS_HEADERS);
  headers.set("Content-Type", "application/json; charset=utf-8");
  headers.set("Cache-Control", IMMUTABLE_CACHE_CONTROL);
  headers.set("X-Edge-Colo", colo);
  headers.set("X-Edge-Cache", cacheState);
  return new Response(jsonText, { status: 200, headers });
}

function sanitizeHtmlToPlainText(raw: string): string {
  return raw
    .replace(/\r\n/g, "\n")
    .replace(/<\/p>/gi, "\n\n")
    .replace(/<\/h[1-6]>/gi, "\n\n")
    .replace(/<br\s*\/?>/gi, "\n")
    .replace(/&quot;/g, '"')
    .replace(/&apos;|&#39;/g, "'")
    .replace(/&amp;/g, "&")
    .replace(/&nbsp;/g, " ")
    .replace(/<[^>]+>/g, "")
    .trim();
}

function resolveQuranComAudioUrl(rawPath?: string): string | null {
  const trimmed = (rawPath ?? "").trim();
  if (!trimmed) return null;
  if (trimmed.startsWith("http://") || trimmed.startsWith("https://")) {
    return trimmed;
  }
  if (trimmed.startsWith("//")) {
    return `https:${trimmed}`;
  }
  const clean = trimmed.startsWith("/") ? trimmed.slice(1) : trimmed;
  return `https://verses.quran.com/${clean}`;
}

function normalizeRawSegments(
  raw: number[][]
): Array<[number, number, number]> {
  const byWord = new Map<number, [number, number]>();
  for (const entry of raw) {
    let wordPos = 0;
    let startMs = 0;
    let endMs = 0;
    if (entry.length >= 4) {
      wordPos = Math.round(entry[1]);
      startMs = Math.round(entry[2]);
      endMs = Math.round(entry[3]);
    } else if (entry.length === 3) {
      wordPos = Math.round(entry[0]);
      startMs = Math.round(entry[1]);
      endMs = Math.round(entry[2]);
    } else {
      continue;
    }
    if (wordPos < 1 || endMs <= startMs) continue;
    const prev = byWord.get(wordPos);
    if (prev) {
      byWord.set(wordPos, [
        Math.min(prev[0], startMs),
        Math.max(prev[1], endMs),
      ]);
    } else {
      byWord.set(wordPos, [startMs, endMs]);
    }
  }
  return Array.from(byWord.entries())
    .sort((a, b) => a[0] - b[0])
    .map(([pos, span]) => [pos, span[0], span[1]]);
}

async function getOrFetchChapterSync(
  reciter: string,
  surah: number,
  env: Env,
  ctx: ExecutionContext
): Promise<{ payload: NormalizedChapterSync; source: string } | null> {
  const recitationId = RECITER_QCOM_IDS[reciter];
  if (!recitationId) return null;

  const kvKey = `qsync:v1:${reciter}:${surah}`;
  const cachedKv = await env.EDGE_KV.get(kvKey);
  if (cachedKv) {
    try {
      const parsed = JSON.parse(cachedKv) as NormalizedChapterSync;
      return { payload: parsed, source: "KV-HIT" };
    } catch {
      // Fall through to upstream refresh if corrupted
    }
  }

  const segmentsByAyah: Record<string, Array<[number, number, number]>> = {};
  const audioURLByAyah: Record<string, string> = {};
  let page = 1;

  while (page <= 4) {
    const upstreamUrl = `https://api.quran.com/api/v4/recitations/${recitationId}/by_chapter/${surah}?fields=segments&per_page=300&page=${page}`;
    const resp = await fetch(upstreamUrl, {
      cf: { cacheTtl: KV_TTL_SECONDS, cacheEverything: true },
    });
    if (!resp.ok) break;
    const data = (await resp.json()) as QComSegmentsPayload;
    for (const item of data.audio_files ?? []) {
      const parts = item.verse_key.split(":");
      if (parts.length !== 2) continue;
      const ayahKey = String(Number(parts[1]));
      const resolvedUrl = resolveQuranComAudioUrl(item.url);
      if (resolvedUrl) {
        audioURLByAyah[ayahKey] = resolvedUrl;
      }
      if (item.segments && item.segments.length > 0) {
        const norm = normalizeRawSegments(item.segments);
        if (norm.length > 0) {
          segmentsByAyah[ayahKey] = norm;
        }
      }
    }
    const nextPage = data.pagination?.next_page;
    if (nextPage && nextPage > page) {
      page = nextPage;
    } else {
      break;
    }
  }

  if (Object.keys(segmentsByAyah).length === 0) {
    return null;
  }

  const normalized: NormalizedChapterSync = {
    reciter,
    surah,
    segmentsByAyah,
    audioURLByAyah,
  };
  const serialized = JSON.stringify(normalized);
  ctx.waitUntil(
    env.EDGE_KV.put(kvKey, serialized, { expirationTtl: KV_TTL_SECONDS })
  );
  return { payload: normalized, source: "ORIGIN-MISS" };
}

async function handleQSync(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
  colo: string,
  reciter: string,
  surah: number,
  ayah?: number
): Promise<Response> {
  if (!RECITER_QCOM_IDS[reciter] || surah < 1 || surah > 114) {
    return jsonResponse({ error: "Invalid reciter or surah" }, 400, colo, "BYPASS");
  }
  if (ayah !== undefined && (ayah < 1 || ayah > 286)) {
    return jsonResponse({ error: "Invalid ayah" }, 400, colo, "BYPASS");
  }

  const cache = caches.default;
  const cacheKeyReq = new Request(request.url, { method: "GET" });
  const edgeHit = await cache.match(cacheKeyReq);
  if (edgeHit) {
    const headers = new Headers(edgeHit.headers);
    headers.set("X-Edge-Colo", colo);
    headers.set("X-Edge-Cache", "EDGE-HIT");
    return new Response(edgeHit.body, { status: edgeHit.status, headers });
  }

  const result = await getOrFetchChapterSync(reciter, surah, env, ctx);
  if (!result) {
    return jsonResponse({ error: "Upstream segments unavailable" }, 502, colo, "MISS");
  }

  let response: Response;
  if (ayah !== undefined) {
    const key = String(ayah);
    const segs = result.payload.segmentsByAyah[key];
    if (!segs) {
      return jsonResponse({ error: "Ayah segments not found" }, 404, colo, "MISS");
    }
    response = jsonResponse(
      {
        reciter,
        surah,
        ayah,
        audioUrl: result.payload.audioURLByAyah[key] ?? null,
        segments: segs,
      },
      200,
      colo,
      result.source,
      true
    );
  } else {
    response = jsonResponse(result.payload, 200, colo, result.source, true);
  }

  ctx.waitUntil(cache.put(cacheKeyReq, response.clone()));
  return response;
}

async function handleWordByWord(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
  colo: string,
  lang: string,
  surah: number
): Promise<Response> {
  if (!ALLOWED_WBW_LANGS.has(lang) || surah < 1 || surah > 114) {
    return jsonResponse({ error: "Invalid language or surah" }, 400, colo, "BYPASS");
  }

  const cache = caches.default;
  const cacheKeyReq = new Request(request.url, { method: "GET" });
  const edgeHit = await cache.match(cacheKeyReq);
  if (edgeHit) {
    const headers = new Headers(edgeHit.headers);
    headers.set("X-Edge-Colo", colo);
    headers.set("X-Edge-Cache", "EDGE-HIT");
    return new Response(edgeHit.body, { status: edgeHit.status, headers });
  }

  const kvKey = `wbw:v1:${lang}:${surah}`;
  const kvHit = await env.EDGE_KV.get(kvKey);
  if (kvHit) {
    const resp = rawJsonResponse(kvHit, colo, "KV-HIT");
    ctx.waitUntil(cache.put(cacheKeyReq, resp.clone()));
    return resp;
  }

  const versesMap: Record<
    string,
    Array<[number, string, string, string]>
  > = {};
  let page = 1;
  while (page <= 3) {
    const upstreamUrl = `https://api.quran.com/api/v4/verses/by_chapter/${surah}?language=${lang}&words=true&word_fields=text_uthmani&per_page=300&page=${page}`;
    const resp = await fetch(upstreamUrl, {
      cf: { cacheTtl: KV_TTL_SECONDS, cacheEverything: true },
    });
    if (!resp.ok) break;
    const data = (await resp.json()) as QComWordsPayload;
    for (const verse of data.verses ?? []) {
      const tuples: Array<[number, string, string, string]> = [];
      for (const w of verse.words ?? []) {
        if (w.char_type_name === "end") continue;
        const arab = (w.text_uthmani ?? w.text ?? "").trim();
        if (!arab) continue;
        const tr = (w.translation?.text ?? "").trim();
        const tl = (w.transliteration?.text ?? "").trim();
        tuples.push([w.position, arab, tr, tl]);
      }
      if (tuples.length > 0) {
        versesMap[String(verse.verse_number)] = tuples;
      }
    }
    const nextPage = data.pagination?.next_page;
    if (nextPage && nextPage > page) {
      page = nextPage;
    } else {
      break;
    }
  }

  if (Object.keys(versesMap).length === 0) {
    return jsonResponse({ error: "Upstream WBW unavailable" }, 502, colo, "MISS");
  }

  const serialized = JSON.stringify({ lang, surah, verses: versesMap });
  ctx.waitUntil(
    env.EDGE_KV.put(kvKey, serialized, { expirationTtl: KV_TTL_SECONDS })
  );
  const resp = rawJsonResponse(serialized, colo, "ORIGIN-MISS");
  ctx.waitUntil(cache.put(cacheKeyReq, resp.clone()));
  return resp;
}

async function getOrFetchChapterTafsir(
  edition: string,
  surah: number,
  env: Env,
  ctx: ExecutionContext
): Promise<{ payload: NormalizedChapterTafsir; source: string } | null> {
  const cfg = TAFSIR_CONFIG[edition];
  if (!cfg) return null;

  const kvKey = `tafsir:v1:${edition}:${surah}`;
  const kvHit = await env.EDGE_KV.get(kvKey);
  if (kvHit) {
    try {
      return {
        payload: JSON.parse(kvHit) as NormalizedChapterTafsir,
        source: "KV-HIT",
      };
    } catch {
      // Refresh if corrupted
    }
  }

  const ayahs: Record<string, string> = {};
  if (cfg.isKemenag) {
    const resp = await fetch(`https://equran.id/api/v2/tafsir/${surah}`, {
      cf: { cacheTtl: KV_TTL_SECONDS, cacheEverything: true },
    });
    if (!resp.ok) return null;
    const json = (await resp.json()) as {
      data?: { tafsir?: Array<{ ayat: number; teks: string }> };
    };
    for (const item of json.data?.tafsir ?? []) {
      const clean = sanitizeHtmlToPlainText(item.teks);
      if (clean) ayahs[String(item.ayat)] = clean;
    }
  } else if (cfg.slug) {
    const resp = await fetch(
      `https://cdn.jsdelivr.net/gh/spa5k/tafsir_api@main/tafsir/${cfg.slug}/${surah}.json`,
      { cf: { cacheTtl: KV_TTL_SECONDS, cacheEverything: true } }
    );
    if (resp.ok) {
      const json = (await resp.json()) as
        | Array<{ ayah: number; text: string }>
        | { ayahs?: Array<{ ayah: number; text: string }> };
      const items = Array.isArray(json) ? json : json.ayahs ?? [];
      for (const item of items) {
        const clean = sanitizeHtmlToPlainText(item.text);
        if (clean) ayahs[String(item.ayah)] = clean;
      }
    }
  }

  if (Object.keys(ayahs).length === 0) return null;

  const payload: NormalizedChapterTafsir = { edition, surah, ayahs };
  ctx.waitUntil(
    env.EDGE_KV.put(kvKey, JSON.stringify(payload), {
      expirationTtl: KV_TTL_SECONDS,
    })
  );
  return { payload, source: "ORIGIN-MISS" };
}

async function handleTafsir(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
  colo: string,
  edition: string,
  surah: number,
  ayah?: number
): Promise<Response> {
  const cfg = TAFSIR_CONFIG[edition];
  if (!cfg || surah < 1 || surah > 114) {
    return jsonResponse({ error: "Invalid edition or surah" }, 400, colo, "BYPASS");
  }
  if (ayah !== undefined && (ayah < 1 || ayah > 286)) {
    return jsonResponse({ error: "Invalid ayah" }, 400, colo, "BYPASS");
  }

  const cache = caches.default;
  const cacheKeyReq = new Request(request.url, { method: "GET" });
  const edgeHit = await cache.match(cacheKeyReq);
  if (edgeHit) {
    const headers = new Headers(edgeHit.headers);
    headers.set("X-Edge-Colo", colo);
    headers.set("X-Edge-Cache", "EDGE-HIT");
    return new Response(edgeHit.body, { status: edgeHit.status, headers });
  }

  const chapter = await getOrFetchChapterTafsir(edition, surah, env, ctx);
  if (chapter) {
    let response: Response;
    if (ayah !== undefined) {
      const text = chapter.payload.ayahs[String(ayah)];
      if (text) {
        response = jsonResponse(
          { edition, surah, ayah, text },
          200,
          colo,
          chapter.source,
          true
        );
        ctx.waitUntil(cache.put(cacheKeyReq, response.clone()));
        return response;
      }
    } else {
      response = jsonResponse(chapter.payload, 200, colo, chapter.source, true);
      ctx.waitUntil(cache.put(cacheKeyReq, response.clone()));
      return response;
    }
  }

  // Fallback for single English ayah via Quran.com v4 Tafsir API if jsDelivr chapter missed
  if (ayah !== undefined && cfg.qcomId) {
    const qcomResp = await fetch(
      `https://api.quran.com/api/v4/tafsirs/${cfg.qcomId}/by_ayah/${surah}:${ayah}`,
      { cf: { cacheTtl: KV_TTL_SECONDS, cacheEverything: true } }
    );
    if (qcomResp.ok) {
      const qcomJson = (await qcomResp.json()) as {
        tafsir?: { text?: string };
      };
      const clean = sanitizeHtmlToPlainText(qcomJson.tafsir?.text ?? "");
      if (clean) {
        const response = jsonResponse(
          { edition, surah, ayah, text: clean },
          200,
          colo,
          "QCOM-FALLBACK",
          true
        );
        ctx.waitUntil(cache.put(cacheKeyReq, response.clone()));
        return response;
      }
    }
  }

  return jsonResponse({ error: "Tafsir unavailable" }, 502, colo, "MISS");
}

async function handleAudioStream(
  request: Request,
  env: Env,
  ctx: ExecutionContext,
  colo: string,
  source: string,
  restSegments: string[]
): Promise<Response> {
  let upstreamUrl: string;
  let r2Key: string;

  if (source === "everyayah" && restSegments.length === 2) {
    const [folder, fileName] = restSegments;
    if (
      !ALLOWED_EVERYAYAH_FOLDERS.has(folder) ||
      !/^[0-9]{6}\.mp3$/.test(fileName)
    ) {
      return jsonResponse({ error: "Invalid audio path" }, 400, colo, "BYPASS");
    }
    upstreamUrl = `https://everyayah.com/data/${folder}/${fileName}`;
    r2Key = `everyayah/${folder}/${fileName}`;
  } else if (source === "qcom" && restSegments.length >= 1) {
    const relPath = restSegments.join("/");
    if (!/^[A-Za-z0-9_\-./]+\.mp3$/.test(relPath) || relPath.includes("..")) {
      return jsonResponse({ error: "Invalid qcom audio path" }, 400, colo, "BYPASS");
    }
    upstreamUrl = `https://verses.quran.com/${relPath}`;
    r2Key = `qcom/${relPath}`;
  } else {
    return jsonResponse({ error: "Unknown audio route" }, 404, colo, "BYPASS");
  }

  const rangeHeader = request.headers.get("Range");

  // 1. Zero-egress R2 Object Storage stream (when AUDIO_R2 bucket is attached)
  if (env.AUDIO_R2) {
    const r2Obj = await env.AUDIO_R2.get(
      r2Key,
      rangeHeader ? { range: request.headers } : undefined
    );
    if (r2Obj) {
      const headers = new Headers(CORS_HEADERS);
      r2Obj.writeHttpMetadata(headers);
      headers.set("Content-Type", "audio/mpeg");
      headers.set("Accept-Ranges", "bytes");
      headers.set("Cache-Control", IMMUTABLE_CACHE_CONTROL);
      headers.set("ETag", r2Obj.httpEtag);
      headers.set("X-Edge-Colo", colo);
      headers.set("X-Edge-Cache", "R2-HIT");
      if (r2Obj.range && "offset" in r2Obj.range && r2Obj.range.length !== undefined) {
        const start = r2Obj.range.offset ?? 0;
        const end = start + r2Obj.range.length - 1;
        headers.set("Content-Range", `bytes ${start}-${end}/${r2Obj.size}`);
        headers.set("Content-Length", String(r2Obj.range.length));
        return new Response(r2Obj.body, { status: 206, headers });
      }
      headers.set("Content-Length", String(r2Obj.size));
      return new Response(r2Obj.body, { status: 200, headers });
    }
  }

  // 2. Cloudflare Global Edge Cache + Zero-Buffer HTTP 206 Byte-Range Stream Pass-Through
  const cache = caches.default;
  const canonicalCacheReq = new Request(request.url, { method: "GET" });

  if (!rangeHeader) {
    const cachedAudio = await cache.match(canonicalCacheReq);
    if (cachedAudio) {
      const headers = new Headers(cachedAudio.headers);
      headers.set("X-Edge-Colo", colo);
      headers.set("X-Edge-Cache", "EDGE-HIT");
      return new Response(cachedAudio.body, {
        status: cachedAudio.status,
        headers,
      });
    }
  }

  const upstreamHeaders = new Headers();
  if (rangeHeader) {
    upstreamHeaders.set("Range", rangeHeader);
  }

  const upstreamResp = await fetch(upstreamUrl, {
    method: request.method === "HEAD" ? "HEAD" : "GET",
    headers: upstreamHeaders,
    cf: {
      cacheTtl: KV_TTL_SECONDS,
      cacheEverything: true,
    },
  });

  if (!upstreamResp.ok && upstreamResp.status !== 206) {
    return jsonResponse(
      { error: "Audio upstream unavailable", status: upstreamResp.status },
      502,
      colo,
      "MISS"
    );
  }

  const outHeaders = new Headers(CORS_HEADERS);
  outHeaders.set("Content-Type", "audio/mpeg");
  outHeaders.set("Accept-Ranges", "bytes");
  outHeaders.set("Cache-Control", IMMUTABLE_CACHE_CONTROL);
  outHeaders.set("X-Edge-Colo", colo);
  outHeaders.set(
    "X-Edge-Cache",
    upstreamResp.headers.get("cf-cache-status") ?? "STREAM"
  );

  for (const h of ["Content-Length", "Content-Range", "ETag", "Last-Modified"]) {
    const v = upstreamResp.headers.get(h);
    if (v) outHeaders.set(h, v);
  }

  // Stream response.body directly without arrayBuffer() buffering (128 MB isolate RAM safe)
  const streamedResponse = new Response(upstreamResp.body, {
    status: upstreamResp.status,
    headers: outHeaders,
  });

  if (upstreamResp.status === 200 && request.method === "GET" && !rangeHeader) {
    ctx.waitUntil(cache.put(canonicalCacheReq, streamedResponse.clone()));
  }

  return streamedResponse;
}

export default {
  async fetch(
    request: Request,
    env: Env,
    ctx: ExecutionContext
  ): Promise<Response> {
    const colo = getColo(request);
    const url = new URL(request.url);

    if (request.method === "OPTIONS") {
      return new Response(null, { status: 204, headers: CORS_HEADERS });
    }

    if (request.method !== "GET" && request.method !== "HEAD") {
      return jsonResponse({ error: "Method not allowed" }, 405, colo, "BYPASS");
    }

    const parts = url.pathname.split("/").filter(Boolean);

    try {
      // GET / or /v1/health
      if (
        parts.length === 0 ||
        (parts.length === 2 && parts[0] === "v1" && parts[1] === "health")
      ) {
        const cfInfo = request.cf as
          | { colo?: string; country?: string; httpProtocol?: string }
          | undefined;
        return jsonResponse(
          {
            ok: true,
            service: "alquran-edge",
            version: "1.0.0",
            colo,
            country: cfInfo?.country ?? "ID",
            httpProtocol: cfInfo?.httpProtocol ?? "HTTP/2",
            storage: {
              kv: Boolean(env.EDGE_KV),
              r2: Boolean(env.AUDIO_R2),
              edgeCache: true,
            },
          },
          200,
          colo,
          "DYNAMIC",
          false
        );
      }

      if (parts[0] === "v1") {
        // GET /v1/qsync/:reciter/:surah[/:ayah]
        if (parts[1] === "qsync" && (parts.length === 4 || parts.length === 5)) {
          const reciter = parts[2];
          const surah = Number(parts[3]);
          const ayah = parts.length === 5 ? Number(parts[4]) : undefined;
          console.log(
            JSON.stringify({
              route: "qsync",
              reciter,
              surah,
              ayah: ayah ?? null,
              colo,
            })
          );
          return await handleQSync(
            request,
            env,
            ctx,
            colo,
            reciter,
            surah,
            ayah
          );
        }

        // GET /v1/wbw/:lang/:surah
        if (parts[1] === "wbw" && parts.length === 4) {
          const lang = parts[2];
          const surah = Number(parts[3]);
          console.log(
            JSON.stringify({ route: "wbw", lang, surah, colo })
          );
          return await handleWordByWord(request, env, ctx, colo, lang, surah);
        }

        // GET /v1/tafsir/:edition/:surah[/:ayah]
        if (
          parts[1] === "tafsir" &&
          (parts.length === 4 || parts.length === 5)
        ) {
          const edition = parts[2];
          const surah = Number(parts[3]);
          const ayah = parts.length === 5 ? Number(parts[4]) : undefined;
          console.log(
            JSON.stringify({
              route: "tafsir",
              edition,
              surah,
              ayah: ayah ?? null,
              colo,
            })
          );
          return await handleTafsir(
            request,
            env,
            ctx,
            colo,
            edition,
            surah,
            ayah
          );
        }

        // GET /v1/audio/:source/...
        if (parts[1] === "audio" && parts.length >= 4) {
          const source = parts[2];
          const rest = parts.slice(3);
          console.log(
            JSON.stringify({
              route: "audio",
              source,
              target: rest.join("/"),
              range: Boolean(request.headers.get("Range")),
              colo,
            })
          );
          return await handleAudioStream(request, env, ctx, colo, source, rest);
        }
      }

      return jsonResponse({ error: "Not found" }, 404, colo, "BYPASS");
    } catch (err) {
      const message = err instanceof Error ? err.message : String(err);
      console.error(
        JSON.stringify({
          message: "edge_unhandled_error",
          path: url.pathname,
          colo,
          error: message,
        })
      );
      return jsonResponse(
        { error: "Edge processing error" },
        500,
        colo,
        "ERROR"
      );
    }
  },
} satisfies ExportedHandler<Env>;
