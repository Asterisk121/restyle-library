// Raked sand. The colours: sand in the sun and in the shade, dark and light stone, moss, and the sun.

// Distance from the side of the screen, height, radius, angle. They lie in two pairs, one to the
// lower right and one to the upper left, and only the nearer pair counts.
static const float4 STONES[4] = {
    float4(-0.39, 0.17, 0.125, 0.35), float4(-0.225, 0.265, 0.052, 2.1),
    float4(0.27, -0.25, 0.085, -0.5), float4(0.145, -0.165, 0.036, 1.2),
};
static const float2 OVAL = float2(0.80, 1.22);

// The middle of a pair.
float2 pair(bool right) {
    return right ? float2(clock.y * 0.5 - 0.33, 0.20) : float2(clock.y * -0.5 + 0.22, -0.22);
}

bool on_right(float2 p) {
    float2 a = p - pair(true);
    float2 b = p - pair(false);
    return dot(a, a) < dot(b, b);
}

float4 lying(int n, bool right) {
    float4 spot = right ? STONES[n] : STONES[n + 2];
    spot.x += right ? clock.y * 0.5 : clock.y * -0.5;
    spot.z *= knobs.z;
    return spot;
}

// The nearest stone. xy: place in units of its radius, z: distance to its edge, w: its radius.
float4 stone(float2 p) {
    float4 best = float4(0.0, 0.0, 9.0, 1.0);
    bool right = on_right(p);
    [unroll] for (int n = 0; n < 2; n++) {
        float4 spot = lying(n, right);
        float2 q = turned(p - spot.xy, spot.w) * OVAL / spot.z;
        float far = max(length(q), 1e-4);
        // A few slow waves around the rim, so that no stone is an oval.
        float2 u = q / far;
        float twice = u.x * u.y;
        float thrice = u.y * (3.0 - 4.0 * u.y * u.y);
        float d = (far * (1.0 + 0.10 * twice + 0.030 * thrice + 0.03 * u.x * thrice) - 1.0) * spot.z;
        if (d < best.z) best = float4(q, d, spot.z);
    }
    return best;
}

// How much of the sun reaches the sand at `p`: how closely the way to it passes each stone,
// taken for half an egg.
float sunlit(float2 p, float2 toward) {
    float shade = 1.0;
    bool right = on_right(p);
    [unroll] for (int n = 0; n < 2; n++) {
        float4 spot = lying(n, right);
        float2 q = turned(p - spot.xy, spot.w) * OVAL / spot.z;
        float3 way = float3(turned(toward, spot.w) * OVAL, 0.52) / spot.z;
        float along = min(dot(q, way.xy), 0.0);
        float miss = dot(q, q) - along * along / dot(way, way);
        shade *= smoothstep(0.80, 1.18, miss);
    }
    return shade;
}

float4 ps_look(VsOut i) : SV_Target {
    float t = clock.x + state.x * 40.0;
    float2 p = place(i.uv);
    float pixel = state.z;
    // The slider is in pixels of a screen 1080 tall.
    float rake = knobs.x * 100.0 / 1080.0;
    float rings = 5.0 * rake;
    // The low sun swings slowly to and fro, and the shadows with it. It never shines along the
    // grooves, where they would vanish.
    float angle = -1.95 + 0.50 * sin(t * 0.03);
    float2 toward = float2(cos(angle), sin(angle));
    const float low = 0.34;
    float3 sun = float3(toward * sqrt(1.0 - low * low), low);

    // Far from the stones there is only sand to work out.
    float4 s = float4(0.0, 0.0, 9.0, 1.0);
    bool close = length(p - pair(on_right(p))) < 0.24 * knobs.z + max(rings, 0.17);
    [branch] if (close) s = stone(p);

    // Rings around the stones, long straight strokes elsewhere.
    float along = p.y + 0.012 * sin(p.x * 1.6 + 0.8);
    float2 slope = float2(0.0192 * cos(p.x * 1.6 + 0.8), 1.0);
    [branch] if (s.z < rings) {
        const float e = 0.002;
        along = s.z;
        slope = float2(stone(p + float2(e, 0.0)).z - s.z, stone(p + float2(0.0, e)).z - s.z) / e;
    }
    // The pointer draws in the sand.
    along -= dot(pushed(i.uv).xy, slope) * 0.22;
    along += 0.0022 * (hills(p * 26.0).x - 0.5);
    // Rounded crests with flatter troughs between them.
    float wave, crest;
    sincos(along / rake * 6.2831853, wave, crest);
    float tilt = -wave * (0.675 + 0.325 * crest);
    float depth = knobs.y * 1.24 * (0.75 + 0.5 * hills(p * 3.0 + 4.0).x);
    float2 lumps = hills(p * 300.0).xy - 0.5;
    float3 n = normalize(float3(-tilt * depth * slope + lumps * 0.30, 1.0));
    float lit = saturate(dot(n, sun)) / low;

    float shade = close ? sunlit(p, toward) : 1.0;
    lit *= 0.22 + 0.78 * shade;
    lit *= 1.0 - 0.45 * smoothstep(0.022, 0.0, s.z);
    float3 color = lerp(colors[1].rgb, colors[0].rgb, saturate(0.16 + lit * 0.52));
    color = lerp(color, colors[5].rgb, saturate(lit - 1.15) * 0.55);
    color *= 0.95 + 0.10 * speck(floor(i.pos.xy * 0.5));

    [branch] if (s.z < pixel) {
        float r = saturate(1.0 + s.z / s.w);
        float rise = sqrt(1.0 - r * r * 0.96);
        float2 bumps = 0.5 * hills(p * 60.0).xy + 0.25 * hills(p * 131.0).xy + 0.125 * hills(p * 283.0).xy - 0.44;
        float3 m = normalize(float3(slope / max(length(slope), 1e-4) * r + bumps * 0.75, rise + 0.10));
        float day = saturate(dot(m, normalize(float3(toward, 0.75))));
        float3 body = lerp(colors[2].rgb, colors[3].rgb,
            saturate(rough(turned(p, 0.6) * float2(20.0, 64.0) + 3.0, 4) * 1.5 - 0.28));
        // Moss in the hollows on top.
        float moss = 0.42 * smoothstep(0.46, 0.66, rough(p * 34.0, 4)) * smoothstep(0.2, 0.8, rise);
        body = lerp(body, colors[4].rgb * 0.8, moss);
        body *= (0.26 + 1.0 * day) * (0.86 + 0.28 * speck(i.pos.xy));
        color = lerp(color, body, smoothstep(pixel, -pixel, s.z));
    }
    color *= 1.0 + 0.16 * state.y;
    return finish(color, i, colors[5].rgb, 0.30);
}
