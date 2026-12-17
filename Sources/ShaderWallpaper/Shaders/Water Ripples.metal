// Raindrops on a pond. The cursor makes ripples too.

float2 hash22(float2 p) {
    float3 q = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
    q += dot(q, q.yzx + 33.33);
    return fract((q.xx + q.yz) * q.zy);
}

float surfaceHeight(float2 p, float aspect, float time, float2 mouse) {
    float h = 0.0;
    for (int i = 0; i < 8; i++) {
        float fi = float(i);
        float period = 4.0 + fi * 0.43;
        float ti = time + fi * 1.9;
        float id = floor(ti / period);
        float age = fract(ti / period) * period;
        float2 c = (hash22(float2(id, fi)) - 0.5) * float2(aspect, 1.0) * 0.95;
        float d = length(p - c);
        float front = age * 0.22;
        float env = smoothstep(front + 0.04, front - 0.03, d) * exp(-age * 0.7) * exp(-d * 1.5);
        h += sin(d * 70.0 - age * 9.0) * env;
    }
    float dm = length(p - mouse);
    h += 0.5 * sin(dm * 60.0 - time * 7.0) * exp(-dm * 9.0);
    return h;
}

float4 mainImage(float2 fragCoord, constant Uniforms &u) {
    float2 p = (fragCoord - 0.5 * u.resolution) / u.resolution.y;
    float aspect = u.resolution.x / u.resolution.y;
    float2 m = (u.mouse.xy - 0.5 * u.resolution) / u.resolution.y;

    const float e = 0.003;
    float h  = surfaceHeight(p, aspect, u.time, m);
    float hx = surfaceHeight(p + float2(e, 0), aspect, u.time, m);
    float hy = surfaceHeight(p + float2(0, e), aspect, u.time, m);
    float3 n = normalize(float3((h - hx) / e * 0.03, (h - hy) / e * 0.03, 1.0));

    float3 base = mix(float3(0.02, 0.10, 0.20), float3(0.04, 0.22, 0.32), clamp(p.y + 0.5, 0.0, 1.0));
    float3 l = normalize(float3(-0.4, 0.5, 0.75));
    float diff = clamp(dot(n, l), 0.0, 1.0);
    float spec = pow(clamp(dot(reflect(-l, n), float3(0, 0, 1)), 0.0, 1.0), 40.0);
    float3 col = base * (0.55 + 0.9 * diff) + spec * float3(0.8, 0.95, 1.0);
    return float4(col, 1.0);
}
