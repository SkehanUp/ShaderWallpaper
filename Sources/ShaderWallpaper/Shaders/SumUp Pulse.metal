// Tap to pay: the SumUp mark in the centre sending out contactless-style pulses in brand colours.
// It rests as the exact logo, then every ~6 s glides out into a spin with sliding cutouts and settles back.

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

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    const float3 ink = float3(0.118, 0.110, 0.110);
    const float3 cream = float3(0.961, 0.957, 0.929);
    const float3 blue = float3(0.188, 0.388, 0.914);
    const float3 pink = float3(1.0, 0.38, 0.95);
    const float3 green = float3(0.161, 0.741, 0.243);

    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 m = u.mouse.xy / res - 0.5;
    float t = u.time;
    float aa = 2.0 / res.y;

    float2 centre = m * 0.04;
    float r = length(p - centre);
    float3 col = ink;

    // Expanding rings: one every 1.6 s, each fading as it travels. Colour cycles per ring.
    const float period = 1.6;
    for (int i = 0; i < 5; i++) {
        float age = fmod(t + float(i) * period, period * 5.0);   // 0..8 s
        float radius = 0.28 + age * 0.22;
        float fade = exp(-age * 0.45);
        float w = 0.012 + age * 0.006;
        float ring = smoothstep(w + aa, 0.0, abs(r - radius));
        float glow = exp(-abs(r - radius) * 14.0) * 0.22;
        float idx = floor((t + float(i) * period) / (period * 5.0)) * 5.0 + float(i);
        float3 tint = fmod(idx, 3.0) < 1.0 ? blue : (fmod(idx, 3.0) < 2.0 ? pink : green);
        col += tint * (ring + glow) * fade;
    }

    // Central mark: exact logo at rest, a small pump on each pulse, and a wild burst once per 6.4 s.
    float beat = pow(0.5 + 0.5 * cos(t * 6.2831853 / period), 6.0);
    float4 ps = pose(t / (period * 4.0));
    float activity = sin(3.14159265 * ps.w);
    float size = 0.24 * ps.z * (1.0 + 0.04 * beat);
    float2 q = rot(ps.y) * (p - centre) / size;
    float d = sdMark(q, ps.x + 0.06 * beat) * size;
    col += mix(blue, pink, activity) * 0.5 * exp(-max(d, 0.0) * 10.0) * (0.4 + beat + activity);
    col = mix(col, cream, 1.0 - smoothstep(-aa, aa, d));
    return float4(col, 1.0);
}
