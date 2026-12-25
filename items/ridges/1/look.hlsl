// Ridges. The colours: the sky above and at the horizon, far and near ridges, the mist, and the sun.

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = moved(i.uv);
    float pixel = state.z;
    float trees = knobs.y * 2.0;
    // From the front to the back, until a ridge hides all that is behind it.
    float3 color = 0.0;
    float left = 1.0;
    [loop] for (int n = 6; n >= 0; n--) {
        float k = n / 6.0;
        float tall = lerp(0.20, 0.30, k);
        float base = lerp(-0.055, 0.44, pow(max(k, 1e-4), 0.92));
        float many = lerp(150.0, 34.0, saturate((n - 3) / 3.0));
        float high = n >= 3 ? trees * 1.9 / many : 0.0;
        // Above anything this ridge could reach.
        if (p.y < base - 0.42 * tall - 0.05 - high) continue;

        float x = (p.x + state.x) * lerp(5.2, 2.3, k) + n * 13.7 + 77.7;
        float2 q = float2(x, n * 3.1);
        float crags = 0.0;
        float broad = 0.0;
        float size = 0.5;
        [unroll] for (int o = 0; o < 5; o++) {
            crags += size * hills(q).x;
            if (o == 1) broad = crags;
            q = float2(q.x * 1.62 + q.y * 1.21, q.y * 1.62 - q.x * 1.21) + 17.3;
            size *= 0.5;
        }
        float rim = base - 0.05 * sin(x * 0.55 + n * 2.0);
        float down = p.y - (rim - (crags - 0.48) * tall);
        // Below the same ridge without its crags, which is what the mist settles along.
        float calm = p.y - (rim - (broad - 0.36) * tall);
        float above = -down;
        [branch] if (above > 0.0 && above < high) {
            // Spruces along the nearer ridges.
            [unroll] for (int m = 0; m < 2; m++) {
                float at = p.x * many * (1.0 + 0.37 * m) + n * 5.3 + m * 0.5;
                float id = floor(at);
                float4 luck = table.Load(int3(int2(id + 128.0, n * 3 + m) & 255, 0));
                float up = above / (high * (0.35 + 0.65 * luck.x));
                // Branches droop, so each tier is wider at its foot.
                float width_ = (1.0 - up) * (0.29 + 0.15 * (1.0 - frac(up * 7.0)));
                float inside = width_ - abs(at - id - 0.5 - 0.3 * (luck.y - 0.5));
                if (up < 1.0) down = max(down, clamp(inside / many, -pixel, pixel));
            }
        }
        float cover = smoothstep(-pixel, pixel, down);
        [branch] if (cover > 0.0) {
            float3 body = lerp(colors[2].rgb, colors[3].rgb, pow(max(k, 1e-4), 1.25));
            // Mist lies in the valley behind the next ridge and drifts along it.
            float2 m = float2(p.x * 1.5 - t * 0.012 * (1.0 + k), p.y * 4.0 + n * 5.0) + 0.5 * hills(p * 3.0 + n).x;
            float drift = rough(m, 3);
            float mist = smoothstep(0.0, lerp(0.10, 0.26, k), calm + 0.10 * (drift - 0.44))
                * (0.30 + 1.15 * drift + 0.25 * state.y) * lerp(0.95, 0.72, k) * knobs.x * 2.0;
            body = lerp(body, lerp(colors[1].rgb, colors[4].rgb, 0.45 + 0.4 * k), saturate(mist));
            color += left * cover * body;
            left *= 1.0 - cover;
        }
        if (left < 0.004) break;
    }
    [branch] if (left >= 0.004) {
        float3 sky = lerp(colors[0].rgb, colors[1].rgb, smoothstep(-0.52, 0.10, p.y));
        float2 d = p - float2(clock.y * 0.214, -0.17);
        float disc = 0.09 * knobs.z;
        sky += colors[5].rgb * (0.22 + 0.10 * state.y) * saturate(knobs.z * 4.0) * exp(-dot(d, d) * 9.0) * (1.0 - 0.5 * paper());
        // The sun sinks into the haze at its foot.
        sky = lerp(sky, colors[5].rgb, smoothstep(disc + pixel, disc - pixel, length(d)) * smoothstep(0.075, -0.05, d.y));
        color += left * sky;
    }
    return finish(color, i, colors[5].rgb, 0.35);
}
