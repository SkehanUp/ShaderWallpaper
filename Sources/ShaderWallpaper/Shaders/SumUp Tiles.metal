// A scrolling grid of SumUp logomarks. A highlight wave sweeps the grid and tiles near the cursor light up.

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

float hash21(float2 p) {
    float3 q = fract(float3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    const float3 ink = float3(0.118, 0.110, 0.110);
    const float3 tile = float3(0.34, 0.33, 0.32);
    const float3 cream = float3(0.961, 0.957, 0.929);
    float3 accents[4] = {
        float3(0.188, 0.388, 0.914), float3(1.0, 0.38, 0.95),
        float3(0.984, 0.533, 0.016), float3(0.161, 0.741, 0.243)
    };

    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 mouse = (u.mouse.xy - 0.5 * res) / res.y * 2.0;
    float t = u.time;

    float cell = 0.34;
    float2 scroll = float2(0.04, 0.025) * t;
    float2 g = (p + scroll) / cell;
    float2 id = floor(g);
    float2 centre = (id + 0.5) * cell - scroll;
    float2 q = (fract(g) - 0.5) * 2.0 / 0.78;      // tile fills 78% of its cell

    // Highlight: a diagonal band sweeping across the grid, plus the cursor.
    float band = fract((id.x + id.y) * 0.06 - t * 0.05);
    float wave = smoothstep(0.0, 0.04, band) * smoothstep(0.16, 0.04, band);
    float near = exp(-length(centre - mouse) * 3.2);
    float lit = clamp(wave + near, 0.0, 1.0);

    // Each tile is the exact logo most of the time; its cutouts drift out briefly, staggered across the grid.
    float slide = 0.3 * max(excursion(t / 9.0 + id.x * 0.045 + id.y * 0.07), near);
    float d = sdMark(q, slide) * 0.39;
    float aa = 2.0 / res.y;
    float body = 1.0 - smoothstep(-aa, aa, d);

    float h = hash21(id);
    float3 accent = accents[int(h * 4.0) & 3];
    float3 fill = mix(tile, mix(cream, accent, step(0.55, h)), lit);

    float3 col = ink * (1.0 - 0.2 * dot(p, p) * 0.3);
    col += accent * 0.12 * lit * exp(-max(d, 0.0) * 12.0);
    col = mix(col, fill, body);
    return float4(col, 1.0);
}
