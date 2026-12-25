// Floating ink. The colours: the paper, two inks, the ink of the brightest drop and of a quiet one, and the light.

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = moved(i.uv);
    float swirl = knobs.z * 2.0;
    p += swirl * 0.020 * float2(sin(p.y * 6.3 + t * 0.090 + 1.0), cos(p.x * 5.1 - t * 0.075));
    p += swirl * 0.050 * float2(sin(p.y * 2.9 - t * 0.060), cos(p.x * 2.3 + t * 0.050 + 2.0));
    p += swirl * 0.012 * float2(sin(p.y * 13.0 + p.x * 5.0 + t * 0.10), cos(p.x * 11.0 - p.y * 4.0 - t * 0.09));
    p += swirl * 0.0045 * float2(sin(p.y * 31.0 + p.x * 9.0 - t * 0.12), cos(p.x * 27.0 + p.y * 12.0 + t * 0.10));
    // Two breaths drawn across the water.
    float breath = (p.x * 0.48 + p.y - 0.10) * 5.0;
    p += swirl * float2(0.90, -0.43) * 0.20 / (1.0 + breath * breath);
    breath = (p.x * -0.8 + p.y + 0.55) * 5.5;
    p += swirl * float2(-0.62, -0.78) * 0.13 / (1.0 + breath * breath);
    // The drops keep to the sides of the screen, whatever its width.
    p.x *= 1.7778 / clock.y;

    // Drops let fall one after another. Each pushes the earlier ones aside without squeezing
    // them, so what lies outside it is traced back to where it was before.
    // Centre, radius, rings.
    static const float4 fell[8] = {
        float4(-0.30, 1.05, 0.98, 22.0), float4(-0.62, -0.62, 0.70, 21.0), float4(0.92, -0.42, 0.60, 21.0),
        float4(-0.86, 0.20, 0.33, 15.0), float4(0.42, 0.26, 0.29, 13.0), float4(-0.40, 0.36, 0.17, 9.0),
        float4(0.74, 0.12, 0.16, 8.0), float4(0.20, 0.42, 0.09, 5.0),
    };
    float swell = 1.0 + 0.10 * state.y;
    float ring = 0.0;
    float which = -1.0;
    [unroll] for (int n = 7; n >= 0; n--) {
        float2 d = p - fell[n].xy;
        float l = dot(d, d);
        float r = fell[n].z * fell[n].z * swell;
        if (which < 0.0) {
            if (l < r) {
                which = n;
                ring = l / r * fell[n].w * knobs.x;
            } else {
                p = fell[n].xy + d * sqrt(1.0 - r / l);
            }
        }
    }
    float fibre = rough(i.uv * float2(clock.y, 1.0) * float2(60.0, 190.0), 2) - 0.38;
    float3 sheet = colors[0].rgb * (1.0 + 0.06 * fibre);
    float3 color = sheet;
    float wide = clamp(fwidth(ring) * 0.8, 0.002, 0.25);
    [branch] if (which >= 0.0) {
        float id = floor(ring);
        float at = ring - id;
        float4 luck = table.Load(int3(id, which * 7.0 + 3.0, 0));
        float share = (0.16 + 0.42 * luck.x * sqrt(luck.x)) * (0.5 + knobs.y);
        // The heart of a drop is filled.
        if (id < 0.5) share = 0.45;
        float ink = (id < 0.5 ? 1.0 : smoothstep(0.0, wide, at)) * smoothstep(share + wide, share, at);
        ink *= 0.62 + 0.75 * hills(p * 5.0 + which + id * 0.21).x;
        float3 dye = which == 4.0 ? colors[3].rgb
            : which == 5.0 ? colors[4].rgb
            : lerp(colors[1].rgb, colors[2].rgb, luck.y);
        color = lerp(sheet, dye * (1.0 + 0.10 * fibre), saturate(ink));
    }
    return finish(color, i, lerp(colors[5].rgb, colors[0].rgb, 0.5), 0.25);
}
