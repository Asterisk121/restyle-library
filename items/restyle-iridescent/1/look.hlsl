float capsule(float2 p, float2 a, float2 b, float r) {
    float2 pa = p - a;
    float2 ba = b - a;
    return length(pa - ba * saturate(dot(pa, ba) / dot(ba, ba))) - r;
}

float hoop(float2 p, float2 c, float radius, float r) {
    return abs(length(p - c) - radius) - r;
}

// Two shapes that run together like drops where they come close.
float join(float a, float b) {
    const float k = 0.075;
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

// Distance to the glass. The pieces keep to the edges, whatever the width of the screen, so that
// the middle stays free for a clock.
float shapes(float2 p, float t) {
    float side = clock.y * 0.5;
    float s = knobs.x * (1.0 + 0.05 * state.y);
    float2 sway = 0.022 * float2(sin(t * 0.19), cos(t * 0.16));
    float2 sway2 = 0.022 * float2(cos(t * 0.14 + 1.0), sin(t * 0.21 + 2.0));

    // Upper right: a large ring, partly off the screen, and a drop about to join it.
    float d = hoop(p, float2(side - 0.10, -0.36) + sway, 0.25 * s, 0.066 * s);
    d = join(d, length(p - float2(side - 0.47, -0.30 + 0.03 * sin(t * 0.17)) - sway2) - 0.062 * s);
    // Right: a pebble.
    d = join(d, capsule(p, float2(side - 0.13, 0.10) + sway2, float2(side - 0.07, 0.17) + sway, 0.066 * s));
    // Upper left: a bent bar.
    d = join(d, capsule(p, float2(-side + 0.02, -0.22) + sway2, float2(-side + 0.17, -0.40) + sway, 0.060 * s));
    d = join(d, capsule(p, float2(-side + 0.17, -0.40) + sway, float2(-side + 0.46, -0.43) + sway2, 0.050 * s));
    // Lower left: a ring with two drops beside it.
    d = join(d, hoop(p, float2(-side + 0.20, 0.42) + sway2, 0.19 * s, 0.060 * s));
    d = join(d, length(p - float2(-side + 0.53, 0.37 + 0.02 * cos(t * 0.23)) - sway) - 0.050 * s);
    d = join(d, length(p - float2(-side + 0.09, 0.05) - sway * 1.4) - 0.056 * s);
    // Lower right: a long bar leaving the screen.
    d = join(d, capsule(p, float2(side - 0.52, 0.52) + sway, float2(side - 0.24, 0.38) + sway2, 0.056 * s));
    return d;
}

// The film's three colours, one passing into the next as it gets thicker.
float3 film(float x) {
    float3 w = 0.5 + 0.5 * cos(6.28318 * (x - float3(0.0, 0.3333, 0.6667)));
    w *= w * w;
    return (colors[2].rgb * w.x + colors[3].rgb * w.y + colors[4].rgb * w.z) / (w.x + w.y + w.z);
}

float3 ground(float2 p) {
    return lerp(colors[0].rgb, colors[1].rgb, smoothstep(0.0, 1.0, length(p * float2(0.72, 1.0))));
}

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = moved(i.uv);
    float d = shapes(p, t);
    float pixel = state.z;
    float3 color = ground(p);
    // The shadow, down and to the right. Past its reach there is nothing to work out.
    if (d < 0.12) {
        color *= 1.0 - 0.5 * smoothstep(0.075, -0.03, shapes(p - float2(0.022, 0.032), t));
    }
    if (d < pixel) {
        float2 e = float2(max(pixel, 0.0015), 0.0);
        float2 slope = float2(
            shapes(p + e.xy, t) - shapes(p - e.xy, t),
            shapes(p + e.yx, t) - shapes(p - e.yx, t));
        slope /= max(length(slope), 1e-5);
        // Round at the rim and level further in.
        float rim = 1.0 - saturate(-d / (0.062 * knobs.x));
        float3 n = float3(slope * rim, sqrt(max(1.0 - rim * rim, 0.0)));
        float graze = pow(1.0 - n.z, 2.0);

        float3 sheen = film(0.75 * (1.0 - n.z) + 0.35 * p.x + 0.25 * p.y + 0.012 * t
            + 0.05 * sin(5.0 * p.y + 0.2 * t) + 0.15 * state.y);
        float grey = dot(sheen, float3(0.30, 0.59, 0.11));
        sheen = lerp(grey.xxx, sheen, knobs.y);

        // What the glass mirrors: a wide window above, a lamp to the left, a thin light below.
        float3 r = float3(2.0 * n.z * n.xy, 2.0 * n.z * n.z - 1.0);
        float window_ = smoothstep(0.35, 0.75, -r.y) * smoothstep(1.0, 0.86, -r.y);
        float lamp = pow(saturate(dot(r, normalize(float3(-0.55, -0.62, 0.56)))), 48.0);
        float under = smoothstep(0.45, 0.80, r.y) * smoothstep(0.98, 0.84, r.y);

        // Light that came in from above gathers along the lower inside of the shape.
        float gathered = saturate(slope.y * 0.8 + slope.x * 0.45)
            * smoothstep(0.30, 0.62, rim) * smoothstep(0.95, 0.70, rim);

        float3 through = ground(p - n.xy * 0.10) * lerp(1.35, 0.70, rim);
        float3 inside = through + sheen * (0.07 + 1.15 * graze) * knobs.z;
        inside += sheen * gathered * 0.9 * knobs.z;
        inside += lerp(sheen, colors[5].rgb, 0.22) * (0.6 * window_ + 0.28 * under) * knobs.z;
        inside += colors[5].rgb * lamp * 1.1 * knobs.z;
        color = lerp(color, inside, smoothstep(pixel, -pixel, d));
    }
    return finish(color, i, lerp(colors[2].rgb, colors[3].rgb, 0.5) * 0.6, 0.35);
}
