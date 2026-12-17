// A scrolling grid of SumUp logomarks. The whole wall pauses on the exact logo (cream), then every tile spins,
// slides its cutouts and flashes into brand colours in a rippling burst before gliding back. Tiles near the
// cursor are kicked into the burst early.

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

float2x2 rot(float a) { float s = sin(a), c = cos(a); return float2x2(c, -s, s, c); }

// One motion cycle per unit of u: (cutout slide, spin angle, scale, progress f).
// f eases 0 -> 1 with an 8% pause at each end and a slow glide in and out, so the middle races by.
// At f = 0 and f = 1 the pose is exactly the logo (slide 0, angle a multiple of 2 pi, scale 1).
float4 pose(float u) {
    float n = floor(u);
    float x = clamp((fract(u) - 0.08) / 0.84, 0.0, 1.0);
    float f = x * x * x * (x * (6.0 * x - 15.0) + 10.0);
    float e = sin(3.14159265 * f);
    float dir = fmod(n, 2.0) < 1.0 ? 1.0 : -1.0;
    float slide = e * (0.35 + 0.35 * sin(12.5663706 * f));
    return float4(slide, dir * 6.2831853 * f, 1.0 + 0.12 * sin(12.5663706 * f), f);
}

float hash21(float2 p) {
    float3 q = fract(float3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    const float3 ink = float3(0.118, 0.110, 0.110);
    const float3 cream = float3(0.90, 0.89, 0.86);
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
    float2 f = (fract(g) - 0.5) * 2.0;                 // -1..1 inside the cell

    float h = hash21(id);
    float near = exp(-length(centre - mouse) * 3.2);

    // Nearly in step across the grid (a slight ripple) so most tiles are the logo at the same time.
    float4 ps = pose(t / 6.5 + (id.x + id.y) * 0.012 + h * 0.015);
    float kick = smoothstep(0.15, 0.7, near);
    float slide = max(ps.x, 0.6 * kick);
    float scale = ps.z + 0.1 * kick;
    float activity = max(sin(3.14159265 * ps.w), kick);

    float2 q = rot(ps.y + 3.0 * kick * sin(t * 4.0)) * f / (0.78 * scale);
    float d = sdMark(q, slide) * 0.78 * scale * cell * 0.5;
    float aa = 2.0 / res.y;
    float body = 1.0 - smoothstep(-aa, aa, d);

    float3 accent = accents[int(h * 4.0) & 3];
    float3 fill = mix(cream, accent, smoothstep(0.0, 0.5, activity));

    float3 col = ink * (1.0 - 0.06 * dot(p, p));
    col += accent * 0.22 * activity * exp(-max(d, 0.0) * 14.0);
    col = mix(col, fill, body);
    return float4(col, 1.0);
}
