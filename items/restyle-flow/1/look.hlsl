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

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = currents(moved(i.uv), 0.15 + knobs.x, t);
    float3 color = fields(p, t, 1.0);
    // Long folds that catch the light, strongest where there is colour to light up.
    float fold = 0.5 + 0.5 * sin(p.x * 3.4 + p.y * 7.2 + 1.6 * sin(p.x * 2.1 - t * 0.07) + t * 0.05);
    color += color * knobs.y * (1.0 - 0.8 * paper()) * (0.75 * pow(fold, 5.0) - 0.12);
    color *= 1.0 + 0.22 * state.y;
    return finish(color, i, colors[5].rgb, 0.42);
}
