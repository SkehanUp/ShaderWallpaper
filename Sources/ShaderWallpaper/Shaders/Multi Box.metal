// Ported from xxidbr9/mac-os-shader-wallpaper (MIT). Heavy: lower Resolution in the menu if it stutters.

float2 boxRot(float2 p, float a) {
    float s = sin(a), c = cos(a);
    return float2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 R = u.resolution;
    float T = u.time;
    float3 dir = normalize(float3(fragCoord - 0.5 * R, R.y));

    float z = 0.0;
    float4 O = float4(0.0);

    for (int i = 0; i < 64; i++) {
        float3 p = z * 0.5 * dir;
        float angle = p.z * 0.1 - 11.0;
        p = float3(boxRot(p.xy, cos(angle)), p.z + T);

        float3 q = abs(fract(p) - 0.5) - 0.5;
        float boxDist = length(max(q, float3(0.4))) + max(q.x, max(q.y, q.z)) - 0.4;
        float wave = abs(sin(length(p.xy) + p.z - T * 0.5) * 0.4) * 0.01;

        float d = abs(boxDist) + wave + 0.0001;
        z += d;
        O += 4.0 / d;
        if (z > 50.0) break;
    }

    O *= float4(1.0, 1.0, 3.0, 0.0) / 400000.0;
    return float4(O.rgb, 1.0);
}
