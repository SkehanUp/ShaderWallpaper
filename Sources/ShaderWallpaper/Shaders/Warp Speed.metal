// Streaking stars flying out of the centre.
// Stars are binned by angle so each pixel only tests the 3 nearest slots per layer.

float hash11(float n) {
    return fract(sin(n * 127.1) * 43758.5453);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    float3 col = float3(0.0, 0.0, 0.015);
    col += 0.04 * float3(0.2, 0.4, 1.0) * exp(-length(p) * 3.0);

    const int slots = 90;
    const float twoPi = 6.2831853;
    int pixelSlot = int(floor(atan2(p.y, p.x) / twoPi * float(slots)));

    for (int layer = 0; layer < 3; layer++) {
        for (int o = -1; o <= 1; o++) {
            int slot = ((pixelSlot + o) % slots + slots) % slots;
            float id = float(slot + layer * 1000);

            float angle = (float(slot) + hash11(id)) / float(slots) * twoPi;
            float z = fract(hash11(id + 100.0) + u.time * (0.10 + 0.03 * float(layer)));
            float r0 = z * z * 1.6;
            float tail = max(z - 0.05, 0.0);
            float r1 = tail * tail * 1.6;
            float2 dir = float2(cos(angle), sin(angle));
            float2 a = dir * r1;
            float2 ba = dir * r0 - a;

            float2 pa = p - a;
            float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-6), 0.0, 1.0);
            float d = length(pa - ba * h);

            float width = 0.0012 + z * 0.0035;
            float3 tint = mix(float3(0.7, 0.85, 1.0), float3(1.0, 0.8, 0.6), hash11(id + 200.0));
            col += tint * smoothstep(width, 0.0, d) * z * 1.5;
        }
    }
    return float4(col, 1.0);
}
