// Drifting topographic contour lines over a noise terrain. The cursor raises a hill.

float hash21(float2 p) {
    float3 q = fract(float3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float vnoise(float2 p) {
    float2 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + float2(1, 0)), f.x),
               mix(hash21(i + float2(0, 1)), hash21(i + float2(1, 1)), f.x), f.y);
}

float terrain(float2 p, float t) {
    float h = 0.0, a = 0.5;
    for (int i = 0; i < 4; i++) {
        h += a * vnoise(p + float2(t * 0.15, -t * 0.1) * (1.0 + float(i) * 0.3));
        p = p * 2.03 + 17.0;
        a *= 0.5;
    }
    return h;
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 mouse = (u.mouse.xy - 0.5 * res) / res.y * 2.0;
    float t = u.time;

    float h = terrain(p * 1.1 + 3.0, t) + 0.35 * exp(-dot(p - mouse, p - mouse) * 2.5);
    float levels = h * 16.0;
    float aa = 1.5 * fwidth(levels);

    float line = 1.0 - smoothstep(0.0, aa + 0.04, abs(fract(levels - 0.5) - 0.5));
    float major = 1.0 - smoothstep(0.0, aa + 0.07, abs(fract(levels * 0.2 - 0.5) - 0.5) * 5.0);

    float3 low = float3(0.02, 0.07, 0.10), high = float3(0.09, 0.22, 0.20);
    float3 col = mix(low, high, smoothstep(0.2, 0.9, h));
    col += float3(0.25, 0.65, 0.55) * 0.55 * line;
    col += float3(0.95, 0.85, 0.55) * 0.55 * major;
    return float4(col, 1.0);
}
