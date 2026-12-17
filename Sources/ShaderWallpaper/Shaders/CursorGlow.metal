// Demonstrates u.mouse: a soft light follows the cursor over a drifting grid.
float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = fragCoord / u.resolution.y;
    float2 m = u.mouse.xy / u.resolution.y;

    float2 g = fract(p * 24.0 + float2(u.time * 0.1, 0.0)) - 0.5;
    float dots = smoothstep(0.12, 0.08, length(g));

    float glow = exp(-6.0 * length(p - m));
    float3 base = float3(0.03, 0.03, 0.06);
    float3 col = base + dots * (0.08 + 0.9 * glow) * float3(0.4, 0.7, 1.0) + glow * 0.15;
    return float4(col, 1.0);
}
