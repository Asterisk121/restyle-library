// Space pushed around by a few slow currents, each finer and weaker than the last.
float2 currents(float2 p, float amount, float t) {
    p += amount * 0.34 * float2(sin(p.y * 2.3 + t * 0.110 + 0.4), cos(p.x * 1.7 - t * 0.090));
    p += amount * 0.21 * float2(sin(p.y * 3.9 - t * 0.140 + 2.1), cos(p.x * 3.1 + t * 0.120 + 1.3));
    p += amount * 0.12 * float2(sin(p.y * 6.1 + t * 0.170 + 4.0), cos(p.x * 5.3 - t * 0.150 + 3.7));
    return p;
}

// Five fields of colour. Each pulls the picture toward itself, more strongly the nearer it is;
// mixing squares keeps the blends between two colours bright.
float3 fields(float2 p, float t, float firmness) {
    static const float4 homes[5] = {
        float4(-0.27, 0.24, 0.40, 3.2),
        float4(0.24, 0.06, 0.38, 3.0),
        float4(0.44, -0.34, 0.30, 2.4),
        float4(-0.40, -0.30, 0.42, 2.2),
        float4(0.42, 0.40, 0.22, 1.6),
    };
    float wide = lerp(1.0, clock.y / 1.78, 0.6);
    float3 sum = colors[0].rgb * colors[0].rgb * 0.55;
    float total = 0.55;
    [unroll] for (int n = 0; n < 5; n++) {
        float k = n * 1.9 + state.x;
        float2 c = float2(homes[n].x * clock.y, homes[n].y)
            + 0.09 * float2(sin(t * (0.13 + 0.021 * n) + k), cos(t * (0.11 + 0.017 * n) + k * 1.6));
        float2 d = (p - c) / (homes[n].z * wide * (1.0 + 0.16 * state.y));
        float pull = homes[n].w * exp(-pow(dot(d, d), firmness));
        sum += pull * colors[n + 1].rgb * colors[n + 1].rgb;
        total += pull;
    }
    return sqrt(sum / total);
}

float3 behind(float2 p, float t) {
    // Drawn out along the ribs, as real reeded glass does.
    p.y *= 0.62;
    return fields(currents(p, 0.42, t), t, 1.7);
}

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    // The light behind moves; the glass stays where it is.
    float2 p = place(i.uv);
    float2 q = moved(i.uv);
    // The slider is in pixels of a screen 1080 tall.
    float rib = knobs.x * 100.0 / 1080.0;
    float along = p.x / rib;
    // Across one rib, from -1 to 1: half a cylinder standing on the glass.
    float n = frac(along) * 2.0 - 1.0;
    float rise = sqrt(max(1.0 - n * n, 0.0));

    // Toward its edges the cylinder bends the view further aside, red less than blue.
    float bend = knobs.y * (0.10 + rib * 1.6) * n * (0.55 + 0.45 * n * n);
    float3 color;
    float split = 0.05 * bend;
    float3 near = behind(float2(q.x - bend + split, q.y), t);
    float3 far = behind(float2(q.x - bend - split, q.y), t);
    color = float3(near.r, 0.5 * (near.g + far.g), far.b);

    // A lamp to the upper left: a bright line down each rib, and shade on its far side.
    float lamp = -0.62 * n + 0.78 * rise;
    float line_ = pow(saturate(lamp), 42.0);
    color *= 1.0 + knobs.z * (0.42 * lamp - 0.30);
    color += (0.12 + color) * knobs.z * line_ * (0.42 + 0.3 * state.y);
    // The groove between two ribs, about two pixels wide at any size.
    float groove = (1.0 - abs(n)) * 0.5 * rib / state.z;
    color *= 1.0 - knobs.z * 0.55 * (1.0 - smoothstep(0.0, 2.2, groove));
    return finish(color, i, colors[5].rgb, 0.42);
}
