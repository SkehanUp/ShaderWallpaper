// Glowing metaballs on slow Lissajous paths. The cursor is one more ball.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 mouse = (u.mouse.xy - 0.5 * res) / res.y * 2.0;
    float t = u.time * 0.35;

    float field = 0.0;
    float3 tint = float3(0.0);
    for (int i = 0; i < 8; i++) {
        float fi = float(i);
        float2 c = float2(sin(t * (0.7 + 0.13 * fi) + fi * 2.1) * 1.3,
                          cos(t * (0.5 + 0.11 * fi) + fi * 1.3) * 0.7);
        float r = 0.17 + 0.05 * sin(fi * 3.0 + t);
        float2 d = p - c;
        float w = r * r / (dot(d, d) + 1e-4);
        field += w;
        tint += w * (0.5 + 0.5 * cos(6.2831853 * (fi / 8.0 + t * 0.05 + float3(0.0, 0.33, 0.67))));
    }
    float2 dm = p - mouse;
    float wm = 0.03 / (dot(dm, dm) + 1e-4);
    field += wm;
    tint += wm * float3(1.0);

    tint /= max(field, 1e-4);
    float3 bg = float3(0.03, 0.03, 0.07) + 0.04 * float3(0.2, 0.3, 0.6) * (1.0 - 0.3 * length(p));
    float inside = smoothstep(0.95, 1.05, field);
    float rim = exp(-abs(field - 1.0) * 6.0);
    float3 body = tint * (0.55 + 0.45 * smoothstep(1.0, 3.0, field));
    float3 col = bg + tint * 0.35 * smoothstep(0.1, 1.0, field) * (1.0 - inside);
    col = mix(col, body, inside);
    col += tint * 0.6 * rim * rim;
    return float4(col, 1.0);
}
