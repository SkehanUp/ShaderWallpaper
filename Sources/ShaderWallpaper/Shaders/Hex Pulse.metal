// A hex grid lit by rings that radiate from the cursor and from a slowly wandering point.

float hexDist(float2 p) {
    p = abs(p);
    return max(dot(p, float2(0.8660254, 0.5)), p.y);
}

// xy: offset from the cell centre, zw: cell id.
float4 hexCell(float2 p) {
    const float2 s = float2(1.0, 1.7320508);
    float4 hc = floor(float4(p, p - float2(0.5, 1.0)) / s.xyxy) + 0.5;
    float4 h = float4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
    return dot(h.xy, h.xy) < dot(h.zw, h.zw) ? float4(h.xy, hc.xy) : float4(h.zw, hc.zw + 0.5);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 mouse = (u.mouse.xy - 0.5 * res) / res.y * 2.0;
    float t = u.time;

    float scale = 7.0;
    float4 hc = hexCell(p * scale);
    float2 centre = (hc.zw * float2(1.0, 1.7320508)) / scale;

    float2 wander = float2(sin(t * 0.31) * 1.2, cos(t * 0.23) * 0.6);
    float dm = length(centre - mouse), dw = length(centre - wander);
    float ringM = 0.5 + 0.5 * cos(dm * 7.0 - t * 2.5);
    float ringW = 0.5 + 0.5 * cos(dw * 5.0 - t * 1.6);
    float energy = pow(ringM, 6.0) * exp(-dm * 0.9) + 0.8 * pow(ringW, 8.0) * exp(-dw * 0.7);

    float d = hexDist(hc.xy);
    float aa = 1.5 * fwidth(d);
    float cell = 1.0 - smoothstep(0.46 - aa, 0.46 + aa, d);
    float edge = smoothstep(0.40, 0.46, d) * cell;

    float3 base = float3(0.035, 0.04, 0.07);
    float3 hot = 0.5 + 0.5 * cos(6.2831853 * (energy * 0.35 + t * 0.02 + float3(0.55, 0.7, 0.85)));
    float3 col = base + cell * (0.02 + 0.10 * energy) * hot;
    col += hot * edge * (0.12 + 1.1 * energy);
    return float4(col, 1.0);
}
