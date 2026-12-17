// Mirror-folded Kali fractal.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    float t = u.time * 0.15;

    float a = atan2(p.y, p.x) + t * 0.5;
    float r = length(p);
    const float seg = 6.2831853 / 8.0;
    a = a - seg * floor(a / seg);
    a = abs(a - seg * 0.5);
    float2 z = r * float2(cos(a), sin(a)) * 2.2;

    float2 k = float2(0.85 + 0.12 * sin(t * 1.3), 0.55 + 0.12 * cos(t));
    float acc = 0.0;
    float3 col = float3(0.0);
    for (int i = 0; i < 7; i++) {
        z = abs(z) / max(dot(z, z), 1e-3) - k;
        float m = length(z);
        acc += exp(-m * 1.5);
        col += (0.5 + 0.5 * cos(float(i) * 0.7 + m * 2.0 + t * 3.0 + float3(0.0, 2.0, 4.0))) * exp(-m * 1.2);
    }
    col = col / 5.0 + 0.05 * acc;
    col *= smoothstep(1.2, 0.2, r);
    return float4(col, 1.0);
}
