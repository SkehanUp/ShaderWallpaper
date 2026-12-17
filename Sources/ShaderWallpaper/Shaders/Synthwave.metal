// Retro sun over a scrolling neon grid.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    const float horizon = -0.05;
    float3 col;

    if (p.y > horizon) {
        float k = (p.y - horizon) / (0.5 - horizon);
        col = mix(float3(1.0, 0.35, 0.6), float3(0.06, 0.0, 0.22), pow(clamp(k, 0.0, 1.0), 0.55));

        float2 sc = float2(0.0, horizon + 0.2);
        float d = length(p - sc);
        float sun = smoothstep(0.2, 0.196, d);
        float lower = clamp((sc.y - p.y) / 0.2, 0.0, 1.0);
        float stripe = step(lower * 0.85, 0.5 + 0.5 * sin(p.y * 110.0 - u.time * 0.6));
        float3 sunCol = mix(float3(1.0, 0.9, 0.3), float3(1.0, 0.2, 0.5), clamp((sc.y - p.y) / 0.4 + 0.5, 0.0, 1.0));
        col = mix(col, sunCol, sun * stripe);
        col += float3(1.0, 0.35, 0.5) * exp(-d * 5.0) * 0.45;
    } else {
        float z = 0.18 / (horizon - p.y);
        float x = p.x * z * 4.0;
        float zz = z * 4.0 + u.time * 1.6;
        float w = clamp(0.03 + 0.012 * z, 0.0, 0.3);
        float lx = smoothstep(0.5 - w, 0.5, abs(fract(x) - 0.5));
        float lz = smoothstep(0.5 - w, 0.5, abs(fract(zz) - 0.5));
        float line = max(lx, lz);
        float fade = 1.0 / (1.0 + z * 0.35);
        float3 ground = float3(0.05, 0.0, 0.14);
        float3 neon = mix(float3(1.0, 0.2, 0.8), float3(0.2, 0.9, 1.0), clamp(abs(p.x) * 2.0, 0.0, 1.0));
        col = mix(ground, neon, line * fade);
        col += float3(1.0, 0.3, 0.5) * exp((p.y - horizon) * 14.0) * 0.5;
    }
    return float4(col, 1.0);
}
