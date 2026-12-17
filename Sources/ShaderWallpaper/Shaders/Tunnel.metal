// Endless twisting tunnel (no raymarching, so it's cheap).

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    float t = u.time;

    // gentle camera sway
    p += 0.04 * float2(sin(t * 0.7), cos(t * 0.5));

    float r = length(p) + 1e-4;
    float a = atan2(p.y, p.x);
    float depth = 0.25 / r + t * 0.8;
    float twist = a * 6.0 / 2.0 + depth * 0.4;       // integer harmonics keep the seam closed

    float cells = sin(twist * 2.0) * sin(depth * 3.14159 * 1.5);
    float lines = smoothstep(0.12, 0.0, abs(cells));
    float checker = step(0.0, cells);

    float3 base = 0.5 + 0.5 * cos(depth * 0.25 + float3(0.0, 2.0, 4.0));
    float3 col = base * (0.12 + 0.28 * checker) + float3(1.0, 0.9, 0.7) * lines * 0.8 * base;
    col *= smoothstep(0.0, 0.35, r);                  // fade into the vanishing point
    col += 0.25 * base * exp(-r * 9.0);
    return float4(col, 1.0);
}
