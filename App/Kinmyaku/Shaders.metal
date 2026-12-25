#include <metal_stdlib>
using namespace metal;

// Must match `FrameUniforms` in Renderer.swift.
struct FrameUniforms {
    float4 play;        // x, y, width, height in points
    float4 stick;       // base x, y then knob x, y
    float4 jump;        // centre x, y, radius, then 1 while held
    float4 darkness;
    float4 lampLight;
    float4 panel;
    float2 size;        // whole view in points
    float2 camera;      // tile at the middle of the play area
    float2 lamp;        // where the light comes from, in tiles
    float2 player;      // feet, in tiles
    float2 playerVelocity;  // tiles a second
    float time;         // seconds on screen, runs even in menus
    float lampRadius;
    float scale;        // pixels in a point
    float tile;         // points in a tile
    float stickVisible;
};

// Must match `Shape` in SceneBuilder.swift.
struct Shape {
    float2 center;
    float2 half_;
    float4 colour;
    float depth;
    uint surface;
    uint outline;
    float spare;
};

// MARK: World pass. Writes what is there, not how it looks.

struct ShapeVertex {
    float4 position [[position]];
    float2 local;
    float4 colour [[flat]];
    uint surface [[flat]];
    uint outline [[flat]];
};

struct WorldPixel {
    float4 colour [[color(0)]];
    float4 direction [[color(1)]];
    uint surface [[color(2)]];
};

vertex ShapeVertex worldVertex(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                               const device Shape *shapes [[buffer(0)]],
                               constant FrameUniforms &u [[buffer(1)]]) {
    Shape shape = shapes[instance];
    float2 local = float2(vertexID & 1, vertexID >> 1) * 2 - 1;
    float2 tiles = shape.center + local * shape.half_ - u.camera;
    float2 points = u.play.xy + u.play.zw * 0.5 + tiles * u.tile;
    float2 clip = points / u.size * 2 - 1;
    ShapeVertex out;
    out.position = float4(clip.x, -clip.y, shape.depth, 1);
    out.local = local;
    out.colour = shape.colour;
    out.surface = shape.surface;
    out.outline = shape.outline;
    return out;
}

fragment WorldPixel worldFragment(ShapeVertex in [[stage_in]]) {
    float3 direction = float3(0, 0, 1);
    if (in.outline == 1) {
        float d = length_squared(in.local);
        if (d > 1) discard_fragment();
        direction = float3(in.local, sqrt(max(0.0, 1 - d)));
    }
    return { in.colour, float4(direction, 0), in.surface };
}

// MARK: Final step. The whole look lives here: replace this function to change the style.

vertex float4 fullScreenVertex(uint id [[vertex_id]]) {
    float2 p = float2((id << 1) & 2, id & 2);
    return float4(p * 2 - 1, 0, 1);
}

fragment float4 finalFragment(float4 position [[position]],
                              constant FrameUniforms &u [[buffer(0)]],
                              texture2d<float> colours [[texture(0)]],
                              texture2d<float> directions [[texture(1)]],
                              texture2d<uint> surfaces [[texture(2)]],
                              depth2d<float> depths [[texture(3)]]) {
    float2 p = position.xy / u.scale;
    if (any(p < u.play.xy) || any(p >= u.play.xy + u.play.zw)) return u.panel;

    uint2 pixel = uint2(position.xy);
    float3 colour = colours.read(pixel).rgb;
    float2 tile = (p - u.play.xy - u.play.zw * 0.5) / u.tile + u.camera;

    float3 direction = directions.read(pixel).xyz;
    colour *= 0.75 + 0.25 * saturate(dot(direction, normalize(float3(-0.4, -0.6, 0.7))) / 0.7);

    float daylight = 1 - smoothstep(0.0, 3.0, tile.y);
    float lamp = 1 - smoothstep(u.lampRadius * 0.55, u.lampRadius, distance(tile, u.lamp));
    float3 light = max(float3(daylight), lamp * u.lampLight.rgb);
    return float4(mix(u.darkness.rgb, colour, light), 1);
}

// MARK: Touch controls, drawn over the finished picture.

fragment float4 controlsFragment(float4 position [[position]],
                                 constant FrameUniforms &u [[buffer(0)]]) {
    float2 p = position.xy / u.scale;
    float d = distance(p, u.jump.xy);
    float alpha = saturate(u.jump.z - d + 0.5) * (0.15 + 0.35 * u.jump.w);
    alpha = max(alpha, saturate(1.5 - abs(d - u.jump.z)) * 0.7);
    if (u.stickVisible > 0) {
        d = distance(p, u.stick.xy);
        alpha = max(alpha, saturate(56.5 - d) * 0.15);
        alpha = max(alpha, saturate(1.5 - abs(d - 56)) * 0.6);
        alpha = max(alpha, saturate(24.5 - distance(p, u.stick.zw)) * 0.7);
    }
    return float4(alpha);
}
