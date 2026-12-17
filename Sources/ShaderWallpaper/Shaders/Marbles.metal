// Ported from xxidbr9/mac-os-shader-wallpaper (MIT).

void marbleLayer(thread float2 &I, thread float4 &fragColor, float a, float time) {
    for (float n = -0.3; n < 8.0; n += 1.0) {
        float2 v = sin(I.yx * n + time * n) / n;
        I += 1.2 * max(v, float2(0.0));
    }
    fragColor += 1.0 + sin(I.y + float4(a, 0.0, 1.0, 0.0));
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 R = u.resolution;
    float2 I = 4.0 * (2.0 * fragCoord - R) / R.y;
    float4 fragColor = float4(0.0);

    marbleLayer(I, fragColor, 0.0, u.time);
    marbleLayer(I, fragColor, 0.0, u.time);
    marbleLayer(I, fragColor, 2.0, u.time);

    fragColor /= 6.0;
    return float4(fragColor.rgb, 1.0);
}
