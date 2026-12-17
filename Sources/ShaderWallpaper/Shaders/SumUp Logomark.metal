// SumUp logomark floating over a glowing field. Mostly the exact logo; the two half-disks occasionally slide apart and back.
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

// 0 (the exact logo) for 55% of each cycle, eases up to 1 and back down in the rest.
float excursion(float phase) {
    float k = fract(phase);
    return smoothstep(0.0, 0.15, k) * smoothstep(0.45, 0.3, k);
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

    float size = 0.5;
    float2 centre = float2(0.0, 0.03 * sin(t * 0.7)) + m * 0.05;
    float2 q = rot(0.025 * sin(t * 0.45) - m.x * 0.08) * (p - centre) / size;
    float slide = 0.3 * excursion(t / 9.0 + 0.1);   // cutouts drift apart now and then, then settle back into the logo

    float d = sdMark(q, slide) * size;
    float aa = 2.0 / res.y;

    // Background: ink with two coloured lights that orbit behind the mark.
    float2 l1 = centre + 0.45 * float2(cos(t * 0.5), sin(t * 0.5));
    float2 l2 = centre - 0.45 * float2(cos(t * 0.5 + 0.8), sin(t * 0.4));
    float3 col = ink;
    col += blue * 0.55 * exp(-length(p - l1) * 2.2);
    col += pink * 0.30 * exp(-length(p - l2) * 2.6);
    col *= 1.0 - 0.25 * dot(p, p) * 0.4;

    // Halo around and between the shapes, then the solid body.
    col += mix(blue, pink, 0.5 + 0.5 * sin(t * 0.3)) * 0.5 * exp(-max(d, 0.0) * 9.0);
    float body = 1.0 - smoothstep(-aa, aa, d);
    float3 face = mix(cream, cream * 0.9, smoothstep(-0.5, 0.5, q.y));
    col = mix(col, face, body);

    return float4(col, 1.0);
}
