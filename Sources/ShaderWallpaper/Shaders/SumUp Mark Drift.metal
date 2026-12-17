// Three parallax layers of oversized SumUp marks drifting over a blue gradient. All layers rest on the exact
// logo together, then spin and slide their cutouts in a rippling burst and glide back.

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
    const float3 blue = float3(0.188, 0.388, 0.914);
    const float3 deep = float3(0.055, 0.12, 0.42);
    const float3 cream = float3(0.961, 0.957, 0.929);
    const float3 pink = float3(1.0, 0.38, 0.95);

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
        float2 id = floor(g);
        // Layers and neighbours are only slightly out of step, so the logo appears together.
        float4 ps = pose(t / 7.0 + fl * 0.03 + id.x * 0.012 + id.y * 0.02);
        float activity = sin(3.14159265 * ps.w);
        float2 f = rot(ps.y) * ((fract(g) - 0.5) * 2.0) / (0.62 * ps.z);
        float d = sdMark(f, ps.x) * cell * 0.31 * ps.z;
        float body = 1.0 - smoothstep(-aa, aa, d);
        float alpha = 0.14 + 0.09 * fl + 0.12 * activity;
        float3 tint = mix(cream, pink, 0.5 * activity * (1.0 - 0.3 * fl));
        col = mix(col, tint, body * alpha);
        col += cream * 0.03 * smoothstep(aa * 2.0, 0.0, abs(d)) * (fl + 1.0);   // crisp edge
    }
    return float4(col, 1.0);
}
