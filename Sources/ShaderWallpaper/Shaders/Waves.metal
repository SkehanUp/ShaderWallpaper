float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 uv = fragCoord / u.resolution;
    float t = u.time * 0.4;

    float3 col = mix(float3(0.02, 0.03, 0.10), float3(0.05, 0.10, 0.25), uv.y);

    for (int i = 0; i < 5; i++) {
        float f = float(i);
        float y = 0.5 + 0.12 * sin(uv.x * (3.0 + f) + t * (1.0 + f * 0.3) + f * 1.7)
                      + 0.05 * sin(uv.x * 11.0 - t * 0.8 + f);
        float d = abs(uv.y - y);
        float glow = 0.004 / (d + 0.004);
        col += glow * (0.5 + 0.5 * cos(float3(0.0, 2.0, 4.0) + f * 0.9 + t * 0.3)) * 0.35;
    }
    return float4(col, 1.0);
}
