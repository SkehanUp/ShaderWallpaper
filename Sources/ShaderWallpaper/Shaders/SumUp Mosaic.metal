// A mosaic of full SumUp logomarks in brand colours. Each rests as the exact logo, then glides out, spins with
// its cutouts sliding and its two colours swapping, and glides back in. Neighbours ripple slightly out of step.

float hash21(float2 p) {
    float3 q = fract(float3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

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

float3 brand(int i) {
    float3 palette[6] = {
        float3(0.961, 0.957, 0.929),   // cream
        float3(0.118, 0.110, 0.110),   // ink
        float3(0.188, 0.388, 0.914),   // blue
        float3(1.0, 0.38, 0.95),       // pink
        float3(0.984, 0.533, 0.016),   // orange
        float3(0.161, 0.741, 0.243)    // green
    };
    return palette[((i % 6) + 6) % 6];
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float t = u.time;

    float cell = 0.5;
    float2 g = p / cell + float2(0.0, t * 0.03);
    float2 id = floor(g);
    float2 f = (fract(g) - 0.5) * 2.0;                 // -1..1 inside the cell

    float h = hash21(id);
    float u_ = t / 6.5 + (id.x + id.y) * 0.02 + h * 0.03;
    float4 ps = pose(u_);
    float swapFrom = fmod(floor(u_), 2.0);
    float s = smoothstep(0.3, 0.7, ps.w);
    float swap = swapFrom < 1.0 ? s : 1.0 - s;         // continuous across cycles

    int ia = int(floor(h * 6.0));
    int ib = ia + 1 + int(floor(hash21(id + 7.0) * 4.0));
    float3 a = mix(brand(ia), brand(ib), swap);        // body
    float3 b = mix(brand(ib), brand(ia), swap);        // cutouts

    float2 q = rot(ps.y) * f / (0.9 * ps.z);
    float aa = 2.0 / res.y / cell * 1.1;
    float square = sdRoundBox(q, float2(1.0), 0.376);
    float body = 1.0 - smoothstep(-aa, aa, sdMark(q, ps.x));

    float3 col = float3(0.118, 0.110, 0.110);
    col = mix(col, b, 1.0 - smoothstep(-aa, aa, square));
    col = mix(col, a, body);
    return float4(col, 1.0);
}
