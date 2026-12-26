#include <metal_stdlib>
#include <SwiftUI/SwiftUI_Metal.h>
using namespace metal;

/// Physical 3D Spherical Liquid Glass Lens with 5-Tap Spectral Chromatic Dispersion,
/// Sapphire-Cyan Touch Caustic Crescent, and Fresnel Optical Rim.
[[ stitchable ]] half4 quranLiquidGlassLens(
    float2 position,
    SwiftUI::Layer layer,
    float2 center,
    float radius,
    float liftProgress,
    float touchEnergy,
    float isDark
) {
    half4 baseSample = layer.sample(position);
    if (radius < 4.0) {
        return baseSample;
    }

    float2 delta = position - center;
    float dist = length(delta);

    // Soft physical elevation shadow outside the glass sphere / dome
    if (dist >= radius) {
        float2 shadowDelta = position - (center + float2(0.0, min(14.0, radius * 0.085)));
        float shadowDist = length(shadowDelta) - radius;
        if (shadowDist < 28.0) {
            float s = exp(-max(0.0, shadowDist) * 0.135);
            float shadowAlpha = s * (isDark > 0.5 ? 0.26 : 0.085);
            return half4(baseSample.rgb * half(1.0 - shadowAlpha), baseSample.a);
        }
        return baseSample;
    }

    float2 u = delta / radius;
    float r = clamp(length(u), 0.0, 0.9992);
    float z = sqrt(max(0.0004, 1.0 - r * r));

    // Smooth 3D spherical magnification & rim curvature (sharp 1.32x center, strong grazing wrap at rim)
    float activeLens = clamp(0.42 + 0.58 * max(liftProgress, touchEnergy), 0.0, 1.0);
    float centerScale = mix(0.88, 0.75, activeLens);
    float rimWrap = pow(r, 3.0) * mix(0.20, 0.42, activeLens);
    float baseScale = max(0.24, centerScale - rimWrap);

    // Continuous 5-tap spectral Abbe dispersion (0 at center -> vivid red/amber/cyan/cobalt prism near rim)
    float graze = 1.0 - z;
    float disp = pow(r, 2.45) * (0.042 + 0.078 * graze) * mix(0.45, 1.0, activeLens);

    float2 p0 = center + delta * (baseScale + disp * 1.05);   // Deep Ruby-Red (bends least)
    float2 p1 = center + delta * (baseScale + disp * 0.50);   // Warm Amber-Gold
    float2 p2 = center + delta * baseScale;                   // Pure Emerald-Green
    float2 p3 = center + delta * (baseScale - disp * 0.56);   // Electric Cyan
    float2 p4 = center + delta * (baseScale - disp * 1.16);   // Deep Cobalt-Violet (bends most)

    half4 s0 = layer.sample(p0);
    half4 s1 = layer.sample(p1);
    half4 s2 = layer.sample(p2);
    half4 s3 = layer.sample(p3);
    half4 s4 = layer.sample(p4);

    // Energy-preserving spectral weights (sums to (1, 1, 1) -> zero color tint on flat canvas, vivid prism on edges!)
    half3 refracted;
    refracted.r = s0.r * 0.58h + s1.r * 0.42h;
    refracted.g = s1.g * 0.25h + s2.g * 0.50h + s3.g * 0.25h;
    refracted.b = s3.b * 0.38h + s4.b * 0.62h;
    half outAlpha = s2.a;

    // Luminous Sapphire-Cyan-Violet Touch Caustic Crescent inside lower curvature during lift/press
    float causticDrive = clamp(touchEnergy * (1.0 - smoothstep(0.62, 0.98, liftProgress)), 0.0, 1.0);
    if (causticDrive > 0.005) {
        float lowerArc = smoothstep(-0.18, 0.72, u.y);
        float bandOuter = exp(-pow((r - 0.80) / 0.135, 2.0));
        float bandInner = exp(-pow((r - 0.67) / 0.120, 2.0));
        float causticMask = lowerArc * clamp(bandOuter * 0.95 + bandInner * 0.45, 0.0, 1.15) * causticDrive;

        half3 cobalt = half3(0.09h, 0.30h, 0.98h);
        half3 electricCyan = half3(0.22h, 0.76h, 1.00h);
        half3 softViolet = half3(0.46h, 0.34h, 0.98h);
        half3 causticColor = mix(electricCyan, cobalt, half( clamp((r - 0.66) / 0.20, 0.0, 1.0) ));
        causticColor = mix(causticColor, softViolet, half( clamp(abs(u.x) * 0.55, 0.0, 0.55) ));

        if (isDark > 0.5) {
            refracted = clamp(refracted + causticColor * half(causticMask * 0.72), half3(0.0h), half3(1.0h));
        } else {
            // Vivid optical filter transmission on light ivory/paper canvas (matches video f_01 / f_02 / f_19!)
            refracted = mix(refracted, causticColor, half(clamp(causticMask * 0.84, 0.0, 0.88)));
        }
    }

    // Subtle glass body clarity + Fresnel thickness rim + crown specular reflection
    float fresnel = pow(1.0 - z, 3.4);
    float topCrown = clamp(dot(u, normalize(float2(-0.16, -0.98))), 0.0, 1.0);
    float bottomBounce = clamp(dot(u, normalize(float2(0.12, 0.98))), 0.0, 1.0);

    // Delicate inner glass thickness shadow right inside the rim
    float innerThickness = exp(-pow((r - 0.935) / 0.042, 2.0));
    refracted *= half(1.0 - innerThickness * (isDark > 0.5 ? 0.16 : 0.055));

    // Crisp specular crown sheen & rim reflection
    float crownHighlight = pow(topCrown, 3.2) * smoothstep(0.68, 0.99, r) * (isDark > 0.5 ? 0.38 : 0.62);
    float rimGleam = smoothstep(0.955, 0.998, r) * (0.22 + 0.36 * pow(bottomBounce, 2.0));
    half3 glassHighlight = isDark > 0.5 ? half3(0.88h, 0.93h, 1.0h) : half3(1.0h, 1.0h, 1.0h);
    refracted = mix(refracted, glassHighlight, half(clamp(crownHighlight + rimGleam + fresnel * 0.10, 0.0, 0.78)));

    // Sub-pixel anti-aliased blend at r == 1.0
    float edgeAA = smoothstep(radius, radius - 1.35, dist);
    return mix(baseSample, half4(refracted, max(outAlpha, baseSample.a)), half(edgeAA));
}
