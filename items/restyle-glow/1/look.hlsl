// One pool of light: it wanders around `home` and breathes a little.
float pool(float2 p, float2 home, float size, float speed, float seed, float t) {
    float2 drift = float2(
        sin(t * speed + seed) * 0.22 + sin(t * speed * 0.47 + seed * 2.3) * 0.10,
        cos(t * speed * 0.81 + seed * 1.7) * 0.16 + cos(t * speed * 0.37 + seed) * 0.08);
    float2 d = p - home - drift;
    // Stretched and turned slowly, so it reads as light and not as a disc.
    float a = t * speed * 0.3 + seed;
    d = float2(d.x * cos(a) - d.y * sin(a), d.x * sin(a) + d.y * cos(a));
    d.y *= 1.35;
    float reach = size * (1.0 + 0.08 * sin(t * 0.21 + seed * 3.0) + 0.22 * state.y);
    return exp(-dot(d, d) / (reach * reach));
}

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = moved(i.uv);
    p += 0.035 * float2(sin(p.y * 4.0 + t * 0.13), cos(p.x * 3.2 - t * 0.11));

    float3 color = colors[0].rgb;
    color = lerp(color, colors[1].rgb, pool(p, float2(0.0, 0.05), 0.85, 0.05, 4.2, t));
    color = lerp(color, colors[2].rgb, pool(p, float2(-0.45, -0.02), 0.48, 0.10, 0.6, t));
    color = lerp(color, colors[3].rgb, pool(p, float2(0.52, -0.10), 0.45, 0.085, 2.4, t));
    color = lerp(color, colors[4].rgb, 0.7 * pool(p, float2(0.10, 0.38), 0.42, 0.075, 5.1, t));
    color += colors[5].rgb * (0.42 + 0.3 * state.y)
        * pool(p, float2(0.18, 0.06), 0.24, 0.13, 1.3, t);
    return finish(color, i, colors[5].rgb, 0.55);
}
