// Arc. The colours: the dark, the inside of the curve, the light near it and further out, and
// its brightest part.

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = moved(i.uv);
    const float big = 2.1;
    float2 d = p - float2(0.0, 0.42 - 0.30 * knobs.y + big);
    float r = length(d);
    float over = r - big;
    float where_ = 0.16 * sin(t * 0.021);
    float near = d.x / r - where_;
    float wide = exp(-near * near * 16.0);
    float core = exp(-near * near * 90.0);
    float air = max(over, 0.0);
    float in_ = max(-over, 0.0);
    float strong = (0.4 + 1.2 * knobs.x) * (1.0 + 0.4 * state.y);
    float3 sky = colors[0].rgb + strong * (colors[2].rgb * exp(-air * 30.0) * wide * 0.55 + colors[3].rgb * exp(-air * 7.0) * wide * 0.42
        + colors[4].rgb * exp(-air * 170.0) * (0.10 * wide + core) * 0.9);
    float3 land = colors[1].rgb + strong * (colors[2].rgb * exp(-in_ * 75.0) * wide * 0.35 + colors[4].rgb * exp(-in_ * 420.0) * core * 0.6);
    float3 color = lerp(land, sky, smoothstep(-1.2 * state.z, 1.2 * state.z, over));
    return finish(color, i, colors[2].rgb, 0.15);
}
