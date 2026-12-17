// Soft fireflies drifting and blinking at night, in two depth layers. They scatter away from the cursor.

float2 hash22(float2 p) {
    float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.xx + q.yz) * q.zy);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 res = u.resolution;
    float2 p = (fragCoord - 0.5 * res) / res.y * 2.0;
    float2 mouse = (u.mouse.xy - 0.5 * res) / res.y * 2.0;
    float t = u.time;

    float3 col = mix(float3(0.01, 0.03, 0.05), float3(0.02, 0.07, 0.08), smoothstep(-1.0, 1.0, p.y));

    for (int layer = 0; layer < 2; layer++) {
        float fl = float(layer);
        float scale = 3.0 + fl * 2.6;                    // far layers are denser and smaller
        float2 drift = float2(t * 0.05 * (1.0 + fl), t * 0.03 * (fl + 0.5)) + fl * 11.0;
        float2 g = p * scale + drift;
        float2 id = floor(g);
        // The push falls off as exp(-6 r^2): under 0.0005 units beyond r = 1, so skip it there.
        bool nearMouse = length(p - mouse) < 1.0;
        for (int y = -1; y <= 1; y++) {
            for (int x = -1; x <= 1; x++) {
                float2 cid = id + float2(x, y);
                float2 h = hash22(cid + fl * 31.0);
                float2 pos = cid + 0.5 + 0.35 * sin(t * (0.3 + h.yx * 0.5) + h * 6.2831853);
                if (nearMouse) {
                    float2 away = (pos - drift) / scale - mouse;
                    pos += normalize(away + 1e-4) * 0.18 * exp(-dot(away, away) * 6.0) * scale;
                }
                float size = (0.012 + 0.01 * h.x) / (1.0 + fl * 0.4);
                float d = length(g - pos) / scale;
                if (d > size * 12.0) continue;

                float blink = pow(0.5 + 0.5 * sin(t * (0.6 + h.x) + h.y * 20.0), 3.0);
                float core = size * size / (d * d + size * size * 0.25);
                float halo = exp(-d / (size * 5.0));
                float3 tint = mix(float3(1.0, 0.85, 0.35), float3(0.45, 1.0, 0.7), h.y);
                col += tint * (0.9 * core * core + 0.18 * halo) * blink / (1.0 + fl * 0.5);
            }
        }
    }
    return float4(col, 1.0);
}
