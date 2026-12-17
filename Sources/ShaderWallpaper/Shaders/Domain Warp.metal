// Domain-warped fractal noise: slow, ink-in-water marbling.

float hash21(float2 p) {
    p = fract(p * float2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float vnoise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i), b = hash21(i + float2(1, 0));
    float c = hash21(i + float2(0, 1)), d = hash21(i + float2(1, 1));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(float2 p) {
    float v = 0.0, a = 0.5;
    for (int i = 0; i < 5; i++) {
        v += a * vnoise(p);
        p = p * 2.02 + 11.7;
        a *= 0.5;
    }
    return v;
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = fragCoord / u.resolution.y * 2.2;
    float t = u.time * 0.06;

    float2 q = float2(fbm(p + t), fbm(p + float2(5.2, 1.3) - t));
    float2 r = float2(fbm(p + 4.0 * q + float2(1.7, 9.2) + 1.5 * t),
                      fbm(p + 4.0 * q + float2(8.3, 2.8) + 1.2 * t));
    float f = fbm(p + 4.0 * r);

    float3 col = mix(float3(0.05, 0.08, 0.25), float3(0.95, 0.45, 0.25), clamp(f * f * 4.0, 0.0, 1.0));
    col = mix(col, float3(0.0, 0.02, 0.12), clamp(length(q), 0.0, 1.0));
    col = mix(col, float3(1.0, 0.85, 0.65), clamp(r.x * r.x, 0.0, 1.0));
    col *= 0.35 + 1.1 * f;
    return float4(col, 1.0);
}
