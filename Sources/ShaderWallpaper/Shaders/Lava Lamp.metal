// Metaballs drifting through a warm gradient.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    float aspect = u.resolution.x / u.resolution.y;
    float t = u.time * 0.35;

    float field = 0.0;
    float2 grad = float2(0.0);
    for (int i = 0; i < 9; i++) {
        float fi = float(i);
        float2 c = float2(sin(t * (0.5 + 0.13 * fi) + fi * 1.9) * 0.45 * aspect,
                          cos(t * (0.4 + 0.11 * fi) + fi * 2.7) * 0.42);
        float r = 0.07 + 0.035 * sin(fi * 3.1);
        float2 d = p - c;
        float q = dot(d, d) + 1e-4;
        field += r * r / q;
        grad += -2.0 * d * r * r / (q * q);
    }

    float3 bg = mix(float3(0.10, 0.02, 0.18), float3(0.45, 0.06, 0.12), clamp(p.y + 0.5, 0.0, 1.0));
    float blob = smoothstep(1.0, 1.08, field);
    float3 n = normalize(float3(-grad * 0.02, 1.0));
    float light = clamp(dot(n, normalize(float3(-0.4, 0.6, 0.7))), 0.0, 1.0);
    float3 blobCol = mix(float3(1.0, 0.45, 0.1), float3(1.0, 0.85, 0.35), light) * (0.6 + 0.6 * light);
    float glow = smoothstep(0.3, 1.0, field) * 0.35;

    float3 col = mix(bg + glow * float3(1.0, 0.3, 0.2), blobCol, blob);
    return float4(col, 1.0);
}
