// Julia set with a slowly orbiting constant and smooth colouring.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y * 2.6;
    float t = u.time * 0.12;
    float2 c = 0.7885 * float2(cos(t), sin(t));
    float2 z = p;

    int i = 0;
    const int maxIter = 90;
    for (; i < maxIter; i++) {
        z = float2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c;
        if (dot(z, z) > 256.0) break;
    }
    if (i == maxIter) return float4(0.01, 0.0, 0.03, 1.0);

    float smooth_i = float(i) - log2(max(log2(dot(z, z)), 1e-4)) + 4.0;
    float3 col = 0.5 + 0.5 * cos(3.0 + smooth_i * 0.12 + u.time * 0.05 + float3(0.0, 0.6, 1.0));
    return float4(col, 1.0);
}
