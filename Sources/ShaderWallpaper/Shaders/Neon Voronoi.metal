// Drifting Voronoi cells with glowing edges.

float2 hash22(float2 p) {
    float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.xx + q.yz) * q.zy);
}

float3 palette(float t) {
    return 0.5 + 0.5 * cos(6.2831853 * (t + float3(0.0, 0.33, 0.67)));
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = fragCoord / u.resolution.y * 7.0;
    float t = u.time * 0.4;
    float2 i = floor(p), f = fract(p);

    float d1 = 8.0, d2 = 8.0;
    float2 id = float2(0.0);
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            float2 g = float2(x, y);
            float2 o = 0.5 + 0.5 * sin(t + 6.2831853 * hash22(i + g));
            float2 r = g + o - f;
            float d = dot(r, r);
            if (d < d1) { d2 = d1; d1 = d; id = i + g; }
            else if (d < d2) { d2 = d; }
        }
    }

    float edge = sqrt(d2) - sqrt(d1);
    float3 tint = palette(hash22(id).x + u.time * 0.02);
    float3 col = tint * (0.06 + 0.12 * (1.0 - sqrt(d1)));
    col += tint * 1.2 * exp(-edge * 14.0);
    col += float3(1.0) * 0.5 * smoothstep(0.04, 0.0, edge);
    return float4(col, 1.0);
}
