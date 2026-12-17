// The two half-disks of the SumUp mark sit in the exact logo layout, then every ~11 s swing half a turn
// around the centre (briefly merging towards one circle) and settle back into the logo. Trails follow the motion.

float sdRoundBox(float2 p, float2 b, float r) {
    float2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdHalfDisk(float2 p, float2 c, float2 n) {
    float2 q = p - c;
    return max(length(q) - 0.45, -dot(q, n));
}

float2x2 rot(float a) { float s = sin(a), c = cos(a); return float2x2(c, -s, s, c); }

// Angle and spread of the half-disks at time t. Rest: spread 1 (logo layout), angle a multiple of pi,
// which is the logo again because it has half-turn symmetry.
float2 pose(float t) {
    float phase = t / 11.0;
    float n = floor(phase);
    float e = smoothstep(0.55, 0.95, fract(phase));
    float spread = 1.0 - 0.75 * sin(3.14159265 * e);   // dips towards a single disk mid-swing
    return float2(3.14159265 * (n + e), spread);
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

    float3 col = ink + blue * 0.10 * exp(-length(p) * 1.5);

    // The logo's rounded square stays put as a frame, so the half-disks always read as the mark.
    float frame = sdRoundBox(q, float2(1.0), 0.376);
    col = mix(col, float3(0.20, 0.19, 0.19), 1.0 - smoothstep(-aaq, aaq, frame));
    col += cream * 0.5 * smoothstep(aaq * 1.5, 0.0, abs(frame));

    const float2 c = float2(0.0721, 0.1688);
    const float2 n1 = float2(0.70710678, -0.70710678);

    for (int i = 5; i >= 0; i--) {
        float2 ps = pose(u.time - float(i) * 0.12);
        float2 qa = q * rot(ps.x);                       // rotate the shapes by ps.x
        float d1 = sdHalfDisk(qa, -c * ps.y, n1);
        float d2 = sdHalfDisk(qa, c * ps.y, -n1);
        if (i == 0) {
            col += 0.3 * size * (blue * exp(-max(d1, 0.0) * 7.0) + pink * exp(-max(d2, 0.0) * 7.0));
            col = mix(col, blue, 1.0 - smoothstep(-aaq, aaq, d1));
            col = mix(col, cream, 1.0 - smoothstep(-aaq, aaq, d2));
        } else {
            // Trails only show while the disks are actually moving (older poses equal the current one at rest).
            float fade = 1.0 - float(i) / 6.0;
            float moved = smoothstep(0.0, 0.05, length(pose(u.time) - ps));
            col += 0.5 * fade * fade * moved * (blue * smoothstep(0.012, 0.0, abs(d1)) + pink * smoothstep(0.012, 0.0, abs(d2)));
        }
    }
    return float4(col, 1.0);
}
