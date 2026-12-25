#include <metal_stdlib>
using namespace metal;

// Must match `Uniforms` in Renderer.swift.
struct Uniforms {
    float4 play;
    float4 control;
    float4 stick;
    float4 jump;
    float2 camera;
    float2 marker;
    float scale;
    float tile;
    float stickVisible;
    float split;
};

vertex float4 fullScreenVertex(uint id [[vertex_id]]) {
    float2 p = float2((id << 1) & 2, id & 2);
    return float4(p * 2 - 1, 0, 1);
}

static bool inside(float2 p, float4 r) {
    return all(p >= r.xy) && all(p < r.xy + r.zw);
}

static float disc(float2 p, float2 c, float radius) {
    return saturate(radius - distance(p, c) + 0.5);
}

static float ring(float2 p, float2 c, float radius) {
    return saturate(1.5 - abs(distance(p, c) - radius));
}

static float3 world(float2 p, constant Uniforms &u) {
    float2 w = (p - u.play.xy - u.play.zw * 0.5) / u.tile + u.camera;
    float2 cell = floor(w);
    float2 f = fract(w);
    float3 colour;
    if (w.y < 0) {
        colour = mix(float3(0.98, 0.72, 0.52), float3(0.36, 0.45, 0.72), saturate(-w.y / 10));
    } else {
        float n = fract(sin(dot(cell, float2(12.9898, 78.233))) * 43758.5453);
        colour = mix(float3(0.42, 0.29, 0.21), float3(0.17, 0.14, 0.24), saturate(w.y / 14));
        colour *= 0.86 + 0.22 * n;
        if (n > 0.93) colour = float3(0.93, 0.72, 0.26);
        float edge = min(min(f.x, 1 - f.x), min(f.y, 1 - f.y)) * u.tile;
        colour *= edge < 1 ? 0.65 : 1;
    }
    float2 d = abs(w - u.marker);
    if (max(d.x, d.y) < 0.42) colour = float3(0.62, 0.34, 0.86);
    return colour;
}

fragment float4 placeholderFragment(float4 position [[position]],
                                    constant Uniforms &u [[buffer(0)]]) {
    float2 p = position.xy / u.scale;
    float3 colour = float3(0.05, 0.05, 0.08);
    if (inside(p, u.play)) {
        colour = world(p, u);
    } else if (u.split > 0 && inside(p, u.control)) {
        colour = float3(0.11, 0.10, 0.16);
    }
    float held = u.jump.w;
    colour = mix(colour, float3(0.95, 0.80, 0.40), disc(p, u.jump.xy, u.jump.z) * (0.25 + 0.5 * held));
    colour = mix(colour, float3(1), ring(p, u.jump.xy, u.jump.z) * 0.7);
    if (u.stickVisible > 0) {
        colour = mix(colour, float3(1), disc(p, u.stick.xy, 56) * 0.15);
        colour = mix(colour, float3(1), ring(p, u.stick.xy, 56) * 0.6);
        colour = mix(colour, float3(1), disc(p, u.stick.zw, 24) * 0.7);
    }
    return float4(colour, 1);
}
