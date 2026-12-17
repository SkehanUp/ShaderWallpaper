// The two half-disks of the SumUp mark rest in the exact logo layout inside their rounded square, then
// glide out, whirl around the centre (spreading, crossing and merging) with trails, and glide back in.

float sdRoundBox(float2 p, float2 b, float r) {
    float2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdHalfDisk(float2 p, float2 c, float2 n) {
    float2 q = p - c;
    return max(length(q) - 0.45, -dot(q, n));
}

float2x2 rot(float a) { float s = sin(a), c = cos(a); return float2x2(c, -s, s, c); }

// One cycle per unit of u: (angle, spread, progress f). f eases 0 -> 1 with an 8% pause at each end and a
// slow glide in and out. At both ends spread = 1 and the angle is a multiple of pi: the logo (it has
// half-turn symmetry).
float3 pose(float u) {
    float n = floor(u);
    float x = clamp((fract(u) - 0.08) / 0.84, 0.0, 1.0);
    float f = x * x * x * (x * (6.0 * x - 15.0) + 10.0);
    float dir = fmod(n, 2.0) < 1.0 ? 1.0 : -1.0;
    float turns = fmod(n, 3.0) < 1.0 ? 2.0 : 4.0;      // 1 or 2 full spins per cycle
    float spread = 1.0 + 1.3 * sin(3.14159265 * f) * sin(15.7079633 * f);
    return float3(dir * 3.14159265 * turns * f, spread, f);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    const float3 ink = float3(0.118, 0.110, 0.110);
    const float3 cream = float3(0.961, 0.957, 0.929);
    const float3 blue = float3(0.188, 0.388, 0.914);
    const float3 pink = float3(1.0, 0.38, 0.95);

    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 m = u.mouse.xy / res - 0.5;
    float aa = 2.0 / res.y;
    float size = 0.5;
    float2 q = (p - m * 0.05) / size;
    float aaq = aa / size;
    float cyc = u.time / 6.5;

    float3 now = pose(cyc);
    float activity = sin(3.14159265 * now.z);
    float land = fract(cyc - 0.92);
    float pulse = land < 0.3 ? pow(1.0 - land / 0.3, 2.0) : 0.0;

    float3 col = ink + blue * (0.10 + 0.12 * activity) * exp(-length(p) * 1.5);

    // The logo's rounded square stays put as a frame, so the half-disks always read as the mark.
    float frame = sdRoundBox(q, float2(1.0), 0.376);
    col = mix(col, float3(0.20, 0.19, 0.19), 1.0 - smoothstep(-aaq, aaq, frame));
    col += mix(cream, blue + 0.4, pulse) * (0.45 + 1.0 * pulse) * smoothstep(aaq * 1.5, 0.0, abs(frame));
    col += blue * pulse * 0.25 * exp(-max(frame, 0.0) * 6.0);

    const float2 c = float2(0.0721, 0.1688);
    const float2 n1 = float2(0.70710678, -0.70710678);

    for (int i = 6; i >= 0; i--) {
        float3 ps = pose(cyc - 0.009 * float(i));
        float2 qa = q * rot(ps.x);                       // rotate the shapes by ps.x
        float d1 = sdHalfDisk(qa, -c * ps.y, n1);
        float d2 = sdHalfDisk(qa, c * ps.y, -n1);
        if (i == 0) {
            col += 0.3 * size * (1.0 + activity) * (blue * exp(-max(d1, 0.0) * 7.0) + pink * exp(-max(d2, 0.0) * 7.0));
            col = mix(col, blue, 1.0 - smoothstep(-aaq, aaq, d1));
            col = mix(col, cream, 1.0 - smoothstep(-aaq, aaq, d2));
        } else {
            // Older poses equal the current one at rest, so trails only show while moving.
            float fade = 1.0 - float(i) / 7.0;
            float moved = smoothstep(0.0, 0.08, abs(ps.y - now.y) + 0.3 * abs(ps.x - now.x));
            col += 0.6 * fade * fade * moved * (blue * smoothstep(0.014, 0.0, abs(d1)) + pink * smoothstep(0.014, 0.0, abs(d2)));
        }
    }
    return float4(col, 1.0);
}
