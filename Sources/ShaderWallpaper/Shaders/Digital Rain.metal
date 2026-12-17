// Falling green glyph columns.

float hash11(float n) {
    return fract(sin(n * 127.1) * 43758.5453);
}

float hash21(float2 p) {
    return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453);
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float cellSize = u.resolution.y / 44.0;
    float2 cell = floor(fragCoord / cellSize);
    float2 local = fract(fragCoord / cellSize);
    float rows = floor(u.resolution.y / cellSize);

    float speed = 0.25 + 0.75 * hash11(cell.x);
    float phase = fract(hash11(cell.x + 11.0) + u.time * speed * 0.18);
    float headRow = rows * (1.0 - phase) * 1.4 - rows * 0.2;
    float dist = cell.y - headRow;               // > 0 means above (behind) the head
    float trail = dist > 0.0 ? exp(-dist * 0.16) * step(dist, rows) : 0.0;
    float isHead = step(abs(dist), 0.5);

    // glyph: random 3x5 pixel pattern that changes over time
    float tick = floor(u.time * (isHead > 0.5 ? 14.0 : 3.0) * (0.5 + hash21(cell)));
    float2 gp = floor(local * float2(3.0, 5.0));
    float bit = step(0.5, hash21(gp + cell * 1.37 + tick));
    float inside = step(0.15, local.x) * step(local.x, 0.85) * step(0.1, local.y) * step(local.y, 0.9);
    float glyph = bit * inside;

    float3 col = float3(0.0, 0.015, 0.0);
    col += float3(0.05, 1.0, 0.25) * glyph * trail * 0.85;
    col += float3(0.8, 1.0, 0.85) * glyph * isHead;
    return float4(col, 1.0);
}
