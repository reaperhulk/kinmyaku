#include <metal_stdlib>
using namespace metal;
#include "Print.h"
#include "Parts.h"

// Must match `FrameUniforms` in Renderer.swift.
struct FrameUniforms {
    float4 play;        // x, y, width, height in points
    float4 stick;       // base x, y then knob x, y
    float4 jump;        // centre x, y, radius, then 1 while held
    float4 panel;
    float2 size;        // whole view in points
    float2 camera;      // tile at the middle of the play area
    float scale;        // pixels in a point
    float tile;         // points in a tile
    float stickVisible;
    float spare;
};

// Must match `Shape` in SceneBuilder.swift.
struct Shape {
    float2 center;
    float2 half_;
    float4 colour;      // alpha is how much lamplight tints it
    float depth;
    uint outline;       // 0 box, 1 round
    float wear;         // 1 prints it as worn as the rock, 0 clean
    float spare;
};

static inline bool isInPlay(float2 point, constant FrameUniforms &f) {
    return all(point >= f.play.xy) && all(point < f.play.xy + f.play.zw);
}

vertex float4 fullScreenVertex(uint id [[vertex_id]]) {
    float2 p = float2((id << 1) & 2, id & 2);
    return float4(p * 2 - 1, 0, 1);
}

// MARK: Lamplight, at a quarter of the size

constant float lightScale = 4;

fragment float4 lightFragment(float4 position [[position]],
                              constant PrintUniforms &u [[buffer(0)]],
                              constant Lamp *lamps [[buffer(1)]],
                              texture2d<uint> map [[texture(0)]],
                              texture2d<float> noise [[texture(2)]]) {
    return lightLevels(u.origin + position.xy * lightScale * u.pixel, u, lamps, map, noise);
}

static inline float4 lightAt(float2 pixel, texture2d<float> light) {
    return light.sample(stretching, pixel / lightScale / float2(light.get_width(), light.get_height()));
}

// MARK: The picture. Alpha carries how much wear each point takes.

fragment float4 mountainFragment(float4 position [[position]],
                                 constant PrintUniforms &u [[buffer(0)]],
                                 constant MaterialInks *materials [[buffer(1)]],
                                 constant FrameUniforms &f [[buffer(2)]],
                                 texture2d<uint> map [[texture(0)]],
                                 texture2d_array<float> textures [[texture(1)]],
                                 texture2d<float> noise [[texture(2)]],
                                 texture2d<float> light [[texture(3)]]) {
    if (!isInPlay(position.xy / f.scale, f)) return float4(f.panel.rgb, 0);
    float2 p = u.origin + position.xy * u.pixel;
    return float4(mountain(p, lightAt(position.xy, light), u, materials, map, textures, noise), 1);
}

struct PartVertex {
    float4 position [[position]];
    float2 corner;
    uint instance [[flat]];
};

vertex PartVertex partVertex(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                             constant PartInstance *parts [[buffer(0)]],
                             constant FrameUniforms &f [[buffer(1)]]) {
    PartVertex out;
    out.corner = partCorner(vertexID, parts[instance]);
    float2 points = f.play.xy + f.play.zw * 0.5 + (partPlace(out.corner, parts[instance]) - f.camera) * f.tile;
    float2 clip = points / f.size * 2 - 1;
    out.position = float4(clip.x, -clip.y, 0, 1);
    out.instance = instance;
    return out;
}

fragment float4 partFragment(PartVertex in [[stage_in]],
                             constant PrintUniforms &u [[buffer(0)]],
                             constant PartInstance *parts [[buffer(1)]],
                             constant FrameUniforms &f [[buffer(2)]],
                             constant FlowInks *flows [[buffer(3)]],
                             texture2d<float> light [[texture(3)]],
                             texture2d_array<float> pages [[texture(4)]],
                             texture2d_array<float> glows [[texture(5)]],
                             texture2d<float> flow [[texture(6)]]) {
    float2 across = dfdx(in.corner), down = dfdy(in.corner);
    if (!isInPlay(in.position.xy / f.scale, f)) discard_fragment();
    return printedPart(in.corner, across, down, u.origin + in.position.xy * u.pixel, lightAt(in.position.xy, light),
                       parts[in.instance], flows, u.time, pages, glows, flow);
}

struct FigurePoint {
    float4 position [[position]];
    uint ink [[flat]];
};

vertex FigurePoint figureVertex(uint vertexID [[vertex_id]],
                                constant FigureVertex *corners [[buffer(0)]],
                                constant FrameUniforms &f [[buffer(1)]],
                                constant bool &isRim [[buffer(2)]]) {
    float2 points = f.play.xy + f.play.zw * 0.5 + (figurePlace(corners[vertexID], isRim) - f.camera) * f.tile;
    float2 clip = points / f.size * 2 - 1;
    return {float4(clip.x, -clip.y, 0, 1), corners[vertexID].ink};
}

fragment float4 figureFragment(FigurePoint in [[stage_in]],
                               constant PrintUniforms &u [[buffer(0)]],
                               constant float4 *inks [[buffer(1)]],
                               constant FrameUniforms &f [[buffer(2)]],
                               constant bool &isRim [[buffer(3)]],
                               texture2d<float> light [[texture(3)]]) {
    if (!isInPlay(in.position.xy / f.scale, f)) discard_fragment();
    return float4(figureColour(in.ink, inks, u.origin + in.position.xy * u.pixel, lightAt(in.position.xy, light), isRim), 0.25);
}

struct ShapeVertex {
    float4 position [[position]];
    float2 local;
    float2 half_ [[flat]];
    float4 colour [[flat]];
    float wear [[flat]];
    uint outline [[flat]];
};

vertex ShapeVertex shapeVertex(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                               const device Shape *shapes [[buffer(0)]],
                               constant FrameUniforms &f [[buffer(1)]]) {
    Shape shape = shapes[instance];
    float2 local = (float2(vertexID & 1, vertexID >> 1) * 2 - 1) * shape.half_;
    float2 points = f.play.xy + f.play.zw * 0.5 + (shape.center + local - f.camera) * f.tile;
    float2 clip = points / f.size * 2 - 1;
    ShapeVertex out;
    out.position = float4(clip.x, -clip.y, 0, 1);
    out.local = local;
    out.half_ = shape.half_;
    out.colour = shape.colour;
    out.wear = shape.wear;
    out.outline = shape.outline;
    return out;
}

fragment float4 shapeFragment(ShapeVertex in [[stage_in]],
                              constant PrintUniforms &u [[buffer(0)]],
                              constant FrameUniforms &f [[buffer(2)]],
                              texture2d<float> light [[texture(3)]]) {
    if (!isInPlay(in.position.xy / f.scale, f)) discard_fragment();
    // Distance to the outline, in tiles, positive inside.
    float inside;
    if (in.outline == 1) inside = (1 - length(in.local / in.half_)) * min(in.half_.x, in.half_.y);
    else inside = min(in.half_.x - abs(in.local.x), in.half_.y - abs(in.local.y));
    if (inside < 0) discard_fragment();
    float level = lightAt(in.position.xy, light).x;
    // Above ground there is always enough light to see by.
    level = max(level, 1 - smoothstep(-0.2, 0.8, u.origin.y + in.position.y * u.pixel));
    float3 colour = in.colour.rgb * spriteTint(level, in.colour.a);
    colour = mix(lineLit, colour, saturate((inside - u.point * 1.1) / u.pixel + 0.5));
    return float4(colour, in.wear);
}

fragment float4 waterFragment(float4 position [[position]],
                              constant PrintUniforms &u [[buffer(0)]],
                              constant FrameUniforms &f [[buffer(2)]],
                              texture2d<uint> map [[texture(0)]],
                              texture2d<float> noise [[texture(2)]],
                              texture2d<float> light [[texture(3)]]) {
    if (!isInPlay(position.xy / f.scale, f)) return float4(0);
    return water(u.origin + position.xy * u.pixel, lightAt(position.xy, light), u, map, noise);
}

// MARK: Final step: wear, then the touch controls

fragment float4 wearFragment(float4 position [[position]],
                             constant PrintUniforms &u [[buffer(0)]],
                             constant FrameUniforms &f [[buffer(2)]],
                             texture2d<float> picture [[texture(0)]],
                             texture2d<float> noise [[texture(2)]]) {
    float2 at = position.xy / f.scale;
    float4 colour = picture.read(uint2(position.xy));
    if (!isInPlay(at, f)) return float4(colour.rgb, 1);
    float2 p = u.origin + position.xy * u.pixel;
    return float4(wear(colour.rgb, 1 - colour.a, p, at - f.play.xy, f.play.zw, u, noise), 1);
}

fragment float4 controlsFragment(float4 position [[position]],
                                 constant FrameUniforms &f [[buffer(2)]]) {
    float2 p = position.xy / f.scale;
    float d = distance(p, f.jump.xy);
    float alpha = saturate(f.jump.z - d + 0.5) * (0.15 + 0.35 * f.jump.w);
    alpha = max(alpha, saturate(1.5 - abs(d - f.jump.z)) * 0.7);
    if (f.stickVisible > 0) {
        d = distance(p, f.stick.xy);
        alpha = max(alpha, saturate(56.5 - d) * 0.15);
        alpha = max(alpha, saturate(1.5 - abs(d - 56)) * 0.6);
        alpha = max(alpha, saturate(24.5 - distance(p, f.stick.zw)) * 0.7);
    }
    return float4(paper * alpha, alpha);
}
