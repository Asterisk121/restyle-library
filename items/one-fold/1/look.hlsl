// One fold. The colours: the sheet below, the sheet above, its shade and its rim.

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 q = turned(moved(i.uv), -0.42);
    float x = q.x / (clock.y / 1.78);
    float a = x * 1.9 + 0.5 + 0.35 * sin(t * 0.031);
    float bend = 0.13 + 0.10 * knobs.x;
    float rim = 0.10 + bend * sin(a) + 0.02 * sin(t * 0.043);
    float slope = bend * 1.9 * cos(a);
    float d = (q.y - rim) / sqrt(1.0 + slope * slope);
    float3 below = colors[0].rgb * (1.0 + 0.10 * (0.3 - q.y));
    // A wide, weak shadow and a close one, as from one large window.
    float high = 0.55 + 0.45 * sin(a * 0.8 + 0.4);
    below = lerp(below, colors[2].rgb, (0.40 * exp(min(d, 0.0) * lerp(11.0, 5.0, high)) + 0.38 * exp(min(d, 0.0) * 38.0)) * (0.4 + 1.2 * knobs.y));
    float3 above = lerp(colors[1].rgb, colors[2].rgb, 0.24 * smoothstep(0.0, 0.75, d));
    above = lerp(above, colors[3].rgb, 0.75 * exp(-max(d, 0.0) * 20.0) * high + 0.25 * exp(-max(d, 0.0) * 300.0));
    float3 color = lerp(below, above, smoothstep(-state.z, state.z, d));
    return finish(color * (1.0 + 0.06 * state.y), i, colors[3].rgb, 0.10);
}
