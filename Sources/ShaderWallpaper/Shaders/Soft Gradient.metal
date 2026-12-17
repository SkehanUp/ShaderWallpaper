// Slow mesh-style gradient. Very cheap: good for battery.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 uv = fragCoord / u.resolution;
    float aspect = u.resolution.x / u.resolution.y;
    float t = u.time * 0.12;

    const float3 colors[5] = {
        float3(0.98, 0.45, 0.55),
        float3(0.35, 0.40, 0.95),
        float3(0.10, 0.80, 0.80),
        float3(0.98, 0.75, 0.35),
        float3(0.55, 0.25, 0.85)
    };

    float3 sum = float3(0.0);
    float wsum = 0.0;
    for (int i = 0; i < 5; i++) {
        float fi = float(i);
        float2 c = 0.5 + 0.42 * float2(sin(t * (0.7 + 0.2 * fi) + fi * 2.3),
                                       cos(t * (0.6 + 0.17 * fi) + fi * 1.4));
        float2 d = (uv - c) * float2(aspect, 1.0);
        float w = 1.0 / (0.02 + dot(d, d) * dot(d, d) * 40.0 + dot(d, d) * 2.0);
        sum += colors[i] * w;
        wsum += w;
    }
    float3 col = sum / wsum;
    col = pow(col, float3(1.1)) * 0.92;
    return float4(col, 1.0);
}
