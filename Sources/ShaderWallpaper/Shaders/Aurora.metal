// Northern lights: layered noise curtains over a starry sky.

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
    for (int i = 0; i < 3; i++) {
        v += a * vnoise(p);
        p = p * 2.0 + 17.0;
        a *= 0.5;
    }
    return v;
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 uv = fragCoord / u.resolution;
    float aspect = u.resolution.x / u.resolution.y;
    float t = u.time * 0.08;

    float3 col = mix(float3(0.0, 0.01, 0.04), float3(0.0, 0.0, 0.015), uv.y);

    // stars
    float2 cell = floor(fragCoord / max(2.0, u.resolution.y / 360.0));
    float s = step(0.997, hash21(cell));
    col += s * (0.4 + 0.6 * sin(u.time * 2.0 + hash21(cell + 7.0) * 30.0)) * smoothstep(0.25, 0.7, uv.y);

    for (int k = 0; k < 3; k++) {
        float fk = float(k);
        float x = uv.x * aspect * 1.4;
        float n = fbm(float2(x * 0.9 + fk * 3.1, t * 4.0 + fk * 1.3));
        float y = 0.5 + fk * 0.08 + (n - 0.5) * 0.45;
        float d = uv.y - y;
        float curtain = d < 0.0 ? exp(d * 22.0) : exp(-d * 5.5);
        float rays = 0.35 + 0.9 * fbm(float2(x * 14.0, t * 6.0 + fk * 5.0));
        float3 c = mix(float3(0.1, 1.0, 0.45), float3(0.55, 0.2, 1.0), clamp(d * 3.0 + fk * 0.25, 0.0, 1.0));
        col += c * curtain * rays * 0.42;
    }
    return float4(col, 1.0);
}
