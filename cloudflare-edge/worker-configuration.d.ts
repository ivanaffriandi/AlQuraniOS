// Generated binding types matching wrangler.jsonc (run `npm run cf-typegen` after changing bindings)
declare namespace Cloudflare {
  interface Env {
    EDGE_KV: KVNamespace;
    AUDIO_R2?: R2Bucket;
  }
}
interface Env extends Cloudflare.Env {}
