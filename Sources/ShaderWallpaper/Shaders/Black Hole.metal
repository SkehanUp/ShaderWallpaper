// Ported from xxidbr9/mac-os-shader-wallpaper (MIT).

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 R = u.resolution;
    float T = u.time;
    float4 fragColor = float4(0.0);

    float2 p = float2(-(fragCoord.x * 2.0 - R.x), (fragCoord.y * 2.0 - R.y)) / R.y / 0.7;
    float2 d = float2(-1.0, 1.0);

    float denom = 0.1 + 5.0 / dot(5.0 * p - d, 5.0 * p - d);
    float2x2 m = float2x2(float2(1.0, 1.0), d / denom);
    float2 c = p * m;
    float2 v = c;

    float base = log(length(v)) + T * 0.2;
    float2x2 rotm = float2x2(float2(cos(base), cos(base + 33.0)),
                             float2(cos(base + 11.0), cos(base)));
    v = (rotm * v) * 5.0;

    for (float i = 1.0; i < 9.0; i += 1.0) {
        fragColor += sin(float4(v.x, v.y, v.y, v.x)) + 1.0;
        v += 0.7 * sin(v.yx * i + T) / i + 0.5;
    }

    float4 e = exp(c.x * float4(0.6, -0.4, -1.0, 0.0));
    float lenTerm = length(sin(v / 0.3) * 0.2 + c * float2(1.0, 2.0)) - 1.0;
    float shape = 0.1 + 0.1 * lenTerm * lenTerm;
    float falloff = 1.0 + 7.0 * exp(0.3 * c.y - dot(c, c));
    float ring = 0.03 + abs(length(p) - 0.7);

    fragColor = 1.0 - exp(-e / fragColor / shape / falloff / ring * 0.2);
    return float4(fragColor.rgb, 1.0);
}
