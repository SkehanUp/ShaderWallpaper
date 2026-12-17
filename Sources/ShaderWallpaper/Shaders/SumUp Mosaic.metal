// A mosaic of full SumUp logomarks in brand colours. Each one holds the exact logo, then spins a half turn
// (the logo has half-turn symmetry) while swapping its two colours, staggered so the change rolls across.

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

float sdMark(float2 p) {
    const float2 c = float2(0.0721, 0.1688);
    float h1 = sdHalfDisk(p, -c, float2(0.70710678, -0.70710678));
    float h2 = sdHalfDisk(p, c, float2(-0.70710678, 0.70710678));
    return max(sdRoundBox(p, float2(1.0), 0.376), -min(h1, h2));
}

float2x2 rot(float a) { float s = sin(a), c = cos(a); return float2x2(c, -s, s, c); }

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
    float2 f = (fract(g) - 0.5) * 2.0 / 0.9;        // the mark fills 90% of its cell

    float h = hash21(id);
    // 9 s cycle: 5.5 s at rest, then an eased half turn. Staggered diagonally.
    float phase = t / 9.0 + (id.x + id.y) * 0.07 + h * 0.1;
    float turn = floor(phase);
    float e = smoothstep(0.0, 0.3, fract(phase));
    float swap = fmod(turn, 2.0) < 1.0 ? e : 1.0 - e;   // continuous across turns

    int ia = int(floor(h * 6.0));
    int ib = ia + 1 + int(floor(hash21(id + 7.0) * 4.0));
    float3 a = mix(brand(ia), brand(ib), swap);        // body
    float3 b = mix(brand(ib), brand(ia), swap);        // cutouts

    float2 q = f * rot(3.14159265 * (turn + e));
    float aa = 2.0 / res.y / cell * 1.1;
    float square = sdRoundBox(f, float2(1.0), 0.376);
    float body = 1.0 - smoothstep(-aa, aa, sdMark(q));

    float3 col = float3(0.118, 0.110, 0.110);
    col = mix(col, b, 1.0 - smoothstep(-aa, aa, square));
    col = mix(col, a, body);
    return float4(col, 1.0);
}
