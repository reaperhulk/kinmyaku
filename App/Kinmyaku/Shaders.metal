#include <metal_stdlib>
using namespace metal;
#include "Print.h"
#include "Parts.h"

// Must match `FrameUniforms` in Renderer.swift.
struct FrameUniforms {
    float4 play;        // x, y, width, height in points
    float4 panel;
    float2 size;        // whole view in points
    float2 camera;      // tile at the middle of the play area
    float scale;        // pixels in a point
    float tile;         // points in a tile
    float2 spare;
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
                                 constant SkyInks &sky [[buffer(4)]],
                                 texture2d<uint> map [[texture(0)]],
                                 texture2d_array<float> textures [[texture(1)]],
                                 texture2d<float> noise [[texture(2)]],
                                 texture2d<float> light [[texture(3)]]) {
    if (!isInPlay(position.xy / f.scale, f)) return float4(f.panel.rgb, 0);
    float2 p = u.origin + position.xy * u.pixel;
    return float4(mountain(p, lightAt(position.xy, light), u, sky, materials, map, textures, noise), 1);
}

struct PartVertex {
    float4 position [[position]];
    float2 corner;
    float2 uv;
    uint instance [[flat]];
};

vertex PartVertex partVertex(uint vertexID [[vertex_id]], uint instance [[instance_id]],
                             constant PartInstance *parts [[buffer(0)]],
                             constant FrameUniforms &f [[buffer(1)]],
                             constant PartPiece *pieces [[buffer(2)]]) {
    PartVertex out;
    PartCorner corner = partCorner(vertexID, parts[instance], pieces);
    out.corner = corner.onPart;
    out.uv = corner.onPage;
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
                             constant SkyInks &sky [[buffer(4)]],
                             texture2d<float> light [[texture(3)]],
                             texture2d<float> pages [[texture(4)]],
                             texture2d<float> glows [[texture(5)]],
                             texture2d<float> flow [[texture(6)]]) {
    float2 across = dfdx(in.corner), down = dfdy(in.corner);
    return printedPart(in.corner, in.uv, across, down, u.origin + in.position.xy * u.pixel, lightAt(in.position.xy, light),
                       parts[in.instance], flows, sky, u.time, pages, glows, flow);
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
                               constant SkyInks &sky [[buffer(4)]],
                               texture2d<float> light [[texture(3)]]) {
    return float4(figureColour(in.ink, inks, u.origin + in.position.xy * u.pixel, lightAt(in.position.xy, light), isRim, sky), 0.25);
}

fragment float4 waterFragment(float4 position [[position]],
                              constant PrintUniforms &u [[buffer(0)]],
                              constant FrameUniforms &f [[buffer(2)]],
                              texture2d<uint> map [[texture(0)]],
                              texture2d<float> noise [[texture(2)]],
                              texture2d<float> light [[texture(3)]]) {
    return water(u.origin + position.xy * u.pixel, lightAt(position.xy, light), u, map, noise);
}

// MARK: Final step: wear

/// Drawn once for each size of the screen.
fragment float4 sheetFragment(float4 position [[position]],
                              constant FrameUniforms &f [[buffer(2)]],
                              texture2d<float> noise [[texture(2)]]) {
    return float4(sheet(position.xy / f.scale - f.play.xy, f.play.zw, noise), 1);
}

fragment float4 wearFragment(float4 position [[position]],
                             constant PrintUniforms &u [[buffer(0)]],
                             constant FrameUniforms &f [[buffer(2)]],
                             texture2d<float> picture [[texture(0)]],
                             texture2d<float> paperSheet [[texture(1)]],
                             texture2d<float> noise [[texture(2)]]) {
    float2 at = position.xy / f.scale;
    float4 colour = picture.read(uint2(position.xy));
    if (!isInPlay(at, f)) return float4(colour.rgb, 1);
    float2 p = u.origin + position.xy * u.pixel;
    return float4(wear(colour.rgb, 1 - colour.a, p, paperSheet.read(uint2(position.xy)).xyz, noise), 1);
}
