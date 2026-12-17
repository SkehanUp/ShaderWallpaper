// SumUp logomark floating over a glowing field. It pauses on the exact logo, then glides out, races through a
// spinning, sliding, stretching burst with ghost trails, and glides back in with a landing ring.
// Mark geometry: official 48x48 logomark (rounded square minus two half-disks), normalised to half-size 1.

float sdRoundBox(float2 p, float2 b, float r) {
    float2 q = abs(p) - b + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sdHalfDisk(float2 p, float2 c, float2 n) {
    float2 q = p - c;
    return max(length(q) - 0.45, -dot(q, n));
}

// Negative inside the filled part of the mark. `slide` moves the cutouts along their diagonal.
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

    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 m = u.mouse.xy / res - 0.5;
    float t = u.time;
    float aa = 2.0 / res.y;
    float cyc = t / 6.5;

    float2 centre = float2(0.0, 0.03 * sin(t * 0.7)) + m * 0.05;
    float tilt = 0.02 * sin(t * 0.45) - m.x * 0.08;
    float4 ps = pose(cyc);
    float activity = sin(3.14159265 * ps.w);
    float size = 0.5 * ps.z;
    float2 q = rot(ps.y + tilt) * (p - centre) / size;
    float d = sdMark(q, ps.x) * size;

    // Landing: a ring and a flash as the mark settles back into the logo.
    float land = fract(cyc - 0.92);
    float pulse = land < 0.3 ? pow(1.0 - land / 0.3, 2.0) : 0.0;
    float r = length(p - centre);

    // Background: ink with two coloured lights orbiting behind the mark.
    float2 l1 = centre + 0.45 * float2(cos(t * 0.5), sin(t * 0.5));
    float2 l2 = centre - 0.45 * float2(cos(t * 0.5 + 0.8), sin(t * 0.4));
    float3 col = ink;
    col += blue * (0.55 + 0.4 * activity) * exp(-length(p - l1) * 2.2);
    col += pink * (0.30 + 0.4 * activity) * exp(-length(p - l2) * 2.6);
    col *= 1.0 - 0.1 * dot(p, p);
    col += mix(blue, cream, 0.4) * pulse * 0.9 * exp(-abs(r - (0.55 + land * 3.6)) * 28.0);

    // Ghost outlines of earlier poses; they coincide with the mark at rest, so only show while moving.
    for (int i = 1; i <= 4; i++) {
        float4 pg = pose(cyc - 0.011 * float(i));
        float sg = 0.5 * pg.z;
        float dg = sdMark(rot(pg.y + tilt) * (p - centre) / sg, pg.x) * sg;
        float moved = smoothstep(0.0, 0.05, abs(pg.x - ps.x) + 0.3 * abs(pg.y - ps.y));
        float fade = 1.0 - float(i) / 5.0;
        col += (i % 2 == 0 ? pink : blue) * 0.9 * fade * fade * moved * smoothstep(aa * 3.0, 0.0, abs(dg));
    }

    // Halo around and between the shapes, then the solid body.
    col += mix(blue, pink, 0.5 + 0.5 * sin(t * 0.3)) * 0.5 * exp(-max(d, 0.0) * 9.0) * (1.0 + 1.5 * pulse + activity);
    float body = 1.0 - smoothstep(-aa, aa, d);
    float3 face = mix(cream, cream * 0.9, smoothstep(-0.5, 0.5, q.y));
    face = mix(face, cream + blue * 0.25, pulse * 0.6);
    col = mix(col, face, body);

    return float4(col, 1.0);
}
