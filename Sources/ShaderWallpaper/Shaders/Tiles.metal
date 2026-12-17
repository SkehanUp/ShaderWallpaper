// Ported from xxidbr9/mac-os-shader-wallpaper (MIT).

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (2.0 * fragCoord - u.resolution) / u.resolution.y * 5.0;
    float v = length(tan(p) + p);
    float3 col = cos(v - u.time + float3(1.0, 0.7, 1.0));
    return float4(col, 1.0);
}
