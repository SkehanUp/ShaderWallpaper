// Three parallax layers of oversized SumUp marks drifting over a blue gradient.

float sdRoundBox(float2 p, float2 b, float r) {
    float2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdHalfDisk(float2 p, float2 c, float2 n) {
    float2 q = p - c;
    return max(length(q) - 0.45, -dot(q, n));
}

float sdMark(float2 p, float slide) {
    const float2 along = float2(0.70710678);
    const float2 c = float2(0.0721, 0.1688);
    float h1 = sdHalfDisk(p, -c - slide * along, float2(0.70710678, -0.70710678));
    float h2 = sdHalfDisk(p, c + slide * along, float2(-0.70710678, 0.70710678));
    return max(sdRoundBox(p, float2(1.0), 0.376), -min(h1, h2));
}

// 0 (the exact logo) for 55% of each cycle, eases up to 1 and back down in the rest.
float excursion(float phase) {
    float k = fract(phase);
    return smoothstep(0.0, 0.15, k) * smoothstep(0.45, 0.3, k);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    const float3 blue = float3(0.188, 0.388, 0.914);
    const float3 deep = float3(0.055, 0.12, 0.42);
    const float3 cream = float3(0.961, 0.957, 0.929);

    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 m = u.mouse.xy / res - 0.5;
    float t = u.time;
    float aa = 2.0 / res.y;

    // Diagonal gradient with a soft light that follows the cursor a little.
    float3 col = mix(deep, blue, smoothstep(-1.4, 1.4, p.x * 0.7 + p.y * 0.8));
    col += float3(0.5, 0.6, 1.0) * 0.18 * exp(-length(p - m * 1.2) * 1.6);

    // Back to front: big and faint, to small and bright.
    for (int layer = 0; layer < 3; layer++) {
        float fl = float(layer);
        float cell = 1.9 - 0.55 * fl;
        float2 drift = float2(0.045, 0.03) * (1.0 + fl * 0.8) * t + m * (0.05 + 0.06 * fl);
        float2 g = (p + drift + fl * 0.37) / cell;
        float2 f = (fract(g) - 0.5) * 2.0 / 0.72;
        float slide = 0.3 * excursion(t / 10.0 + fl * 0.31 + floor(g.x) * 0.13 + floor(g.y) * 0.21);
        float d = sdMark(f, slide) * cell * 0.36;
        float body = 1.0 - smoothstep(-aa, aa, d);
        float alpha = 0.14 + 0.09 * fl;
        col = mix(col, cream, body * alpha);
        col += cream * 0.03 * smoothstep(aa * 2.0, 0.0, abs(d)) * (fl + 1.0);   // crisp edge
    }
    return float4(col, 1.0);
}
