// Thread. The colours: the ground, the ground in light, the thread, and its glow.

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = moved(i.uv);
    float x = p.x / (clock.y / 1.78) + state.x * 1.8;
    float sway = 0.05 + 0.13 * knobs.x + 0.05 * state.y;
    float a = x * 2.1 + t * 0.060, b = x * 4.3 - t * 0.047 + 1.4;
    float y = 0.16 + sway * (sin(a) + 0.36 * sin(b));
    float slope = sway * (2.1 * cos(a) + 0.36 * 4.3 * cos(b));
    float d = abs(p.y - y) / sqrt(1.0 + slope * slope);
    // One bright place travels along it.
    float gleam = 0.5 + 0.5 * sin(x * 2.4 - t * 0.09 + 1.6);
    gleam = 0.24 + 0.76 * gleam * gleam * gleam;
    float thin = 1.1 / 1080.0;
    float3 color = lerp(colors[0].rgb, colors[1].rgb, exp(-d * 4.2) * 0.75 * gleam);
    color += colors[3].rgb * knobs.y * gleam * (0.40 * exp(-d * 20.0) + 0.42 * exp(-d * 120.0));
    color = lerp(color, colors[2].rgb, smoothstep(thin + state.z, thin - state.z * 0.5, d) * (0.25 + 0.75 * gleam));
    return finish(color, i, colors[3].rgb, 0.25);
}
