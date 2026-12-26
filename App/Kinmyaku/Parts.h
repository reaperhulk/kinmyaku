// Scenery cut out as parts: how they bend, and how they are printed. Compiles as C++ like Print.h.
#pragma once
#include "Print.h"

// Must match `PartInstance` in PartInstance.swift, which explains each number.
struct PartInstance {
    float4 axes;
    float4 box;
    float4 bend;
    float2 origin;
    float2 waves;
    uint pieces;
    uint flags;
    float opacity;
    uint flow;
};

// Must match `PartPiece` in PartSheet.swift.
struct PartPiece {
    float4 corner;      // on the part, from 0 to 1: x, y, width, height
    float4 page;        // the same in the picture of its set
};

/// How many bits of `pieces` hold the count.
constant uint pieceCountBits = 3;

constant uint bendsAlongX = 1, setInRock = 2, stopsAtGround = 4, hasFlow = 8, shines = 16, isBeyond = 32, isOnWall = 64, isHeavenly = 128;
/// How far away a part is, from 0 to 127, stands in the bits from here up.
constant uint distanceBits = 8;

// Must match `FlowInks` in PartPages.swift.
struct FlowInks {
    float4 gap;
    float4 band;
    float4 third;
    float4 place;       // on the flow picture, from 0 to 1
    float4 shape;       // bands, speed, wobble, waves
    float4 more;        // run, rough
};

constexpr sampler pageSampler(address::clamp_to_edge, filter::linear, mip_filter::linear);

/// Strips across a part, so that bends are smooth.
constant uint partStrips = 10;
constant uint partVertices = (partStrips + 1) * 2;

/// A corner of a part's outline.
struct PartCorner {
    float2 onPart;      // from 0 to 1 each way
    float2 onPage;
};

/// Only a part with one piece may bend. The corners of its strips are enough for four boxes in one ribbon, where the end of
/// a box and the start of the next stand twice, so that nothing shows between them.
static inline PartCorner partCorner(uint vertexID, constant PartInstance &part, constant PartPiece *pieces) {
    uint first = part.pieces >> pieceCountBits, last = (part.pieces & ((1u << pieceCountBits) - 1)) - 1;
    uint number = 0;
    float2 at;
    if (last == 0) {
        float along = float(vertexID / 2) / float(partStrips), side = float(vertexID & 1);
        at = (part.flags & bendsAlongX) != 0 ? float2(along, side) : float2(side, along);
    } else {
        uint corner = vertexID % 6;
        number = vertexID / 6;
        if (corner == 5) { number += 1; corner = 0; }
        if (number > last) { number = last; corner = 3; }
        if (corner > 3) corner = 3;
        at = float2(float(corner & 1), float(corner >> 1));
    }
    constant PartPiece &piece = pieces[first + number];
    return {piece.corner.xy + at * piece.corner.zw, piece.page.xy + at * piece.page.zw};
}

/// World place of a point on the part. The same sum as `PartInstance.place` in Swift, where it is tested.
static inline float2 partPlace(float2 corner, constant PartInstance &part) {
    const float turn = 6.2831853;
    float2 p = part.box.xy + corner * part.box.zw;
    bool alongX = (part.flags & bendsAlongX) != 0;
    if (part.bend.x != 0) {
        float far = min(abs(alongX ? p.x / part.box.z : p.y / part.box.w), 1.2);
        float wave = sin(turn * (part.waves.x - part.bend.z * far)) + 0.35 * sin(turn * (part.waves.y - part.bend.z * far));
        float push = part.bend.x * pow(far, part.bend.y) * (wave + part.bend.w);
        if (alongX) p.y += push; else p.x += push;
    }
    return part.origin + part.axes.xy * p.x + part.axes.zw * p.y;
}

/// Which band a point of running water is in, as a number that grows across the bands, and how far across the water it is.
static inline float2 bandAt(float2 corner, constant FlowInks &inks, float time, texture2d<float> flow) {
    const float turn = 6.2831853;
    float2 f = flow.sample(stretching, inks.place.xy + corner * inks.place.zw).xy;
    float band = f.x * inks.shape.x - time * inks.shape.y + inks.shape.z * sin(turn * (f.y * inks.shape.w - time * inks.more.x))
        + inks.more.y * sin(turn * (f.y * inks.shape.w * 2.6 + f.x * 1.7 - time * inks.more.x * 1.6));
    return float2(band, f.x);
}

/// `across` and `down` are how far one pixel of the screen moves on the part.
static inline float3 running(float2 corner, float2 across, float2 down, constant FlowInks &inks, float time, texture2d<float> flow) {
    const float turn = 6.2831853;
    float2 f = flow.sample(stretching, inks.place.xy + corner * inks.place.zw).xy;
    float2 here = bandAt(corner, inks, time, flow);
    float2 right = bandAt(corner + across, inks, time, flow) - here, below = bandAt(corner + down, inks, time, flow) - here;
    float q = here.x, step = max(length(float2(right.x, below.x)), 0.0001);
    float band = floor(q), within = q - band;
    float width = 0.74 + 0.16 * sin(band * 2.3 + turn * (f.y * 0.8 - time * 0.06));
    float edge = min(abs(within - width), min(within, 1 - within));
    // The bands stop short of both sides. In pixels from there, so that the cut is smooth and gets a line too.
    float side = min(f.x - 0.045, 0.955 - f.x) / max(length(float2(right.y, below.y)), 0.0001);
    float inside = saturate(side + 0.5);
    float kind = band - 3 * floor(band / 3);
    float3 colour = kind > 0.5 && kind < 1.5 ? inks.third.xyz : inks.band.xyz;
    colour = mix(inks.gap.xyz, colour, saturate((width - within) / step + 0.5) * inside);
    float line = max(saturate(1.1 - edge / step) * inside, saturate(1.6 - abs(side))) * (1 - smoothstep(0.86, 0.97, f.y)) * 0.95;
    return mix(colour, lineLit, line);
}

/// The printed part at a point, with its colour already multiplied by how solid it is. `uv` is the point in the picture of its set.
static inline float4 printedPart(float2 corner, float2 uv, float2 across, float2 down, float2 p, float4 light, constant PartInstance &part,
                                 constant FlowInks *flows, constant SkyInks &sky, float time, texture2d<float> pages,
                                 texture2d<float> glows, texture2d<float> flow) {
    bool beyond = (part.flags & isBeyond) != 0;
    if ((part.flags & stopsAtGround) != 0 && p.y > 0) return float4(0, 0, 0, 0);
    if (beyond && (light.w < 0.5 || p.y < part.waves.x || p.y > part.waves.y)) return float4(0, 0, 0, 0);
    float4 colour = pages.sample(pageSampler, uv);
    // Cut along the same edge as the opening in the wall.
    if (beyond) colour *= saturate((light.w - 0.5) / 0.012 + 0.5);
    if ((part.flags & isOnWall) != 0) colour *= saturate((0.488 - light.w) / 0.012 + 0.5);
    float solid = colour.w * part.opacity;
    if (solid <= 0) return float4(0, 0, 0, 0);
    float glow = glows.sample(pageSampler, uv).x;
    float3 ink = colour.xyz;
    if ((part.flags & hasFlow) != 0) {
        float line = ink.x / colour.w;
        ink = mix(running(corner, across, down, flows[part.flow], time, flow), lineLit, line) * colour.w;
    }

    bool inRock = (part.flags & setInRock) != 0;
    float level = inRock ? light.y : light.x;
    level = max(level, 1 - smoothstep(-0.2, 0.8, p.y));
    if ((part.flags & shines) != 0) level = max(level, 0.30);
    // What is set in the rock only shows once lamplight reaches it.
    if (inRock) { float seen = cuts(level).x; ink *= seen; solid *= seen; }
    ink *= part.opacity;
    float3 shaded = ink * spriteTint(level, 1);
    if ((part.flags & isHeavenly) == 0) {
        // The sky lights the village, and paper lanterns only show their own light when it is dark enough.
        float far = float(part.flags >> distanceBits) / 127;
        shaded *= skyTint(far > 0 ? sky.far.xyz : sky.light.xyz, p.y, light.x, 1);
        ink = mix(ink, ink * float3(.784, .769, .690) * sky.light.xyz, (1 - sky.light.w) * outdoors(p.y));
        ink = mix(shaded, ink, min(glow, 1.0));
        ink = mix(ink, sky.haze.xyz * solid, sky.haze.w * far * outdoors(p.y));
    } else ink = mix(shaded, ink, min(glow, 1.0));
    return float4(ink, solid);
}

// MARK: Characters, made of triangles

// Must match `Vertex` in the Puppets package.
struct FigureVertex {
    float2 position;
    half2 offset;
    ushort ink;
    ushort spare;
};

/// Inks from this number up give off light.
constant uint firstGlowingInk = 64;
constant float figureLine = 0.0115;

/// A figure is drawn twice: first with thick paper-coloured lines, for a rim of bare paper that sets it
/// apart from what is behind, and then as itself.
constant float rimLine = 0.036;

static inline float2 figurePlace(constant FigureVertex &corner, bool isRim) {
    return corner.position + float2(corner.offset) * (isRim ? rimLine : figureLine);
}

/// People keep more of their own colour in the dark than scenery does, so that they never get lost.
static inline float3 figureColour(uint ink, constant float4 *inks, float2 p, float4 light, bool isRim, constant SkyInks &sky) {
    float3 colour = isRim ? paper : inks[ink].xyz;
    if (!isRim && ink >= firstGlowingInk) return colour;
    float level = max(light.x, 1 - smoothstep(-0.2, 0.8, p.y));
    return colour * mix(float3(1, 1, 1), spriteTint(level, 1), isRim ? 0.95 : 0.7) * skyTint(sky.light.xyz, p.y, light.x, isRim ? 0.9 : 0.6);
}
