// Ported from xxidbr9/mac-os-shader-wallpaper (MIT). Heavy: lower Resolution in the menu if it stutters.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 R = u.resolution;
    float T = u.time;
    float4 fragColor = float4(0.0);

    float3 dir = normalize(float3(fragCoord * 2.0 - R, R.y));
    float z = 0.0;

    for (int i = 0; i < 64; i++) {
        float3 p = z * dir;
        p.z -= T;

        float d = 1.0;
        for (int j = 0; j < 6; j++) {
            p += cos(p.yzx * d + z * 0.2) / d;
            d /= 0.7;
        }

        d = 0.02 + 0.1 * abs(3.0 - length(p.xy));
        z += d;
        fragColor += (cos(z + T + float4(6.0, 1.0, 2.0, 3.0)) + 1.0) / d;
        if (z > 50.0) break;
    }

    fragColor = tanh(fragColor / 3000.0);
    return float4(fragColor.rgb, 1.0);
}
