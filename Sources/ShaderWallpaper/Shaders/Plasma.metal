// Shader contract (every .metal file in the shaders folder follows it):
//
//   float4 mainImage(float2 fragCoord, constant Uniforms &u)
//
// fragCoord: pixel position, origin bottom-left (same as Shadertoy).
// Uniforms:
//   u.time        seconds since launch
//   u.resolution  drawable size in pixels
//   u.mouse       xy = cursor in pixels (bottom-left origin), zw unused
//
// Metal Shading Language, <metal_stdlib> already included, `using namespace metal`.
// Save the file and the wallpaper hot-reloads; compile errors show in the menu bar menu.

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    float t = u.time * 0.3;

    float v = sin(p.x * 6.0 + t)
            + sin(p.y * 7.0 - t * 1.3)
            + sin((p.x + p.y) * 5.0 + t * 0.7)
            + sin(length(p) * 9.0 - t * 2.0);

    float3 col = 0.5 + 0.5 * cos(6.28318 * (v * 0.15 + float3(0.0, 0.33, 0.67)) + t);
    return float4(col * 0.8, 1.0);
}
