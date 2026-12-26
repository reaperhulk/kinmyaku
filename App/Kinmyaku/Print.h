// The weathered woodblock print look: ground, cave walls, lamplight and sky.
//
// Everything here is written so that it also compiles as C++ against Art/preview/metal_shim.h, which
// draws still pictures on any computer. Sizes are in tiles unless a name says otherwise.
#pragma once

constant int maxLamps = 12;

struct Lamp {
    float2 position;
    float radius;
    float strength;
    float violet;       // 1 for crystals, which tint the rock they light
    float spare;
};

// Must match `PrintUniforms` in PrintUniforms.swift.
struct PrintUniforms {
    float2 origin;      // tile position of the picture's top left corner
    float2 camera;      // tile in the middle of the play area
    float2 mapSize;
    float pixel;        // size of one pixel
    float point;        // size of one point
    float time;
    float skyHeight;    // tiles from the ground to the top colour of the sky
    int lampCount;
    int spare;
};

// Must match `MaterialInks` in Grounds.swift.
struct MaterialInks {
    float4 first[4];
    float4 second[4];
    float4 far[2];      // the distance behind an opening in this wall, at the top and the bottom of the screen
    float hasSecond;
    float glows;
    float tiles;        // tiles covered by one repeat of the texture
    float slot;         // slice of the texture that holds its picture
};

// Must match `SkyInks` in Sky.swift.
struct SkyInks {
    float4 stops[8];    // ink, and its height from 0 at the top of the sky to 1 at the ground
    float4 light;       // what the street is multiplied by, and how bright lit paper is
    float4 far;         // the same for things far away
    float4 haze;        // ink, and how much of it covers the farthest things
};

#ifndef __METAL_VERSION__
/// `SkyInks.evening` in Sky.swift, for pictures drawn without the app.
static const SkyInks eveningSky = {
    {{0.1373f, 0.2902f, 0.4392f, 0.f},
     {0.2353f, 0.3922f, 0.5176f, 0.07f},
     {0.6627f, 0.6980f, 0.6275f, 0.24f},
     {0.8627f, 0.8039f, 0.6353f, 0.36f},
     {0.8392f, 0.7804f, 0.6196f, 0.55f},
     {0.6078f, 0.6471f, 0.6118f, 0.74f},
     {0.3725f, 0.4784f, 0.5333f, 0.9f},
     {0.3725f, 0.4784f, 0.5333f, 1.f}},
    {1, 1, 1, 1}, {1, 1, 1, 0}, {0.8627f, 0.8039f, 0.6353f, 0}};
#endif

struct LightLevel { float level; float violet; };

constexpr sampler wrapping(address::repeat, filter::linear, mip_filter::linear);
constexpr sampler stretching(address::clamp_to_edge, filter::linear);

constant float3 lineLit = float3(0.078, 0.157, 0.290);
constant float3 lineDark = float3(0.255, 0.396, 0.541);
constant float3 paper = float3(0.918, 0.851, 0.690);
constant float3 foamDim = float3(0.624, 0.722, 0.698);

static inline float hash(float2 p) { return fract(sin(dot(p, float2(127.1, 311.7))) * 43758.5453); }

// MARK: The shape of the ground

/// The map holds one texel a tile: ground material + 1 (0 for open), wall material, damage, freshness of a cut.
/// Open tiles have the depth of the water in them where rock has its damage.
#ifdef __METAL_VERSION__
// In the app the map has a border: a row of open air above it, and a column of rock at each side.
constexpr sampler tiles(address::clamp_to_edge, filter::nearest);

static inline uint4 tileAt(texture2d<uint> map, float2 size, float2 tile) {
    // The last row stands for all the rock below it.
    return map.read(uint2(clamp(tile + 1, float2(0, 0), size + float2(1, 0))));
}

/// Which of the tiles at this place, to the right of it, below it, and both are solid.
static inline float4 fourSolid(texture2d<uint> map, float2 size, float2 tile) {
    return float4(min(map.gather(tiles, (tile + 2) / (size + float2(2, 1))).wzxy, 1u));
}
#else
static inline uint4 tileAt(texture2d<uint> map, float2 size, float2 tile) {
    if (tile.y < 0) return uint4(0, 0, 0, 0);
    if (tile.x < 0 || tile.x >= size.x) return uint4(255, 0, 0, 0);
    // The last row stands for all the rock below it.
    return map.read(uint2(tile.x, min(tile.y, size.y - 1)));
}

static inline float isSolid(texture2d<uint> map, float2 size, float2 tile) { return tileAt(map, size, tile).x > 0 ? 1.0 : 0.0; }
static inline float4 fourSolid(texture2d<uint> map, float2 size, float2 tile) {
    return float4(isSolid(map, size, tile), isSolid(map, size, tile + float2(1, 0)), isSolid(map, size, tile + float2(0, 1)), isSolid(map, size, tile + float2(1, 1)));
}
#endif

/// Side of the square that corners are rounded with.
constant float rounding = 0.46;

/// How much of a small square around the point is solid. The edge of the ground is where it is one half.
static inline float solidity(texture2d<uint> map, float2 size, float2 p) {
    float2 low = p - rounding * 0.5;
    float2 tile = floor(low);
    float2 next = saturate((low + rounding - tile - 1) / rounding);
    float4 four = fourSolid(map, size, tile);
    return mix(mix(four.x, four.y, next.x), mix(four.z, four.w, next.x), next.y);
}

/// Bends the straight tile edges so they look cut by hand. The village ground stays level.
static inline float2 handCut(texture2d<float> noise, float2 p) {
    float2 n = noise.sample(wrapping, p / 7.0).xy - 0.5;
    float2 fine = noise.sample(wrapping, p / 2.6 + 0.37).xy - 0.5;
    return p + (n * 0.22 + fine * 0.07) * float2(1, smoothstep(0.0, 1.0, p.y));
}

// MARK: Lamplight. Drawn small, because only its cut edges need to be sharp and those are made later.

/// Rows from one distant view to the next. Must match `Scenery.bandHeight`.
constant float bandHeight = 12;

/// Above one half where the cave wall opens on to farther caves. Openings keep well away from the rock.
/// It has to change smoothly, because it is worked out at a quarter of the size and a jump would show as steps.
static inline float opening(float2 p, constant PrintUniforms &u, texture2d<uint> map, texture2d<float> noise) {
    if (p.y < 2) return 0;
    float2 cut = handCut(noise, p);
    float near = 0;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) near += solidity(map, u.mapSize, cut + float2(float(x), float(y)) * 0.62);
    float slow = noise.sample(wrapping, p / float2(27, 21) + 0.83).x - 0.5;
    float fine = noise.sample(wrapping, p / 6.3).y - 0.5;
    // Behind the great bowl the wall is always open, so that no scrap of it shows through the cracks.
    float bowl = saturate(1.6 - length((p - float2(u.mapSize.x / 2, u.mapSize.y - 4.4)) / float2(4.4, 2.6)));
    slow += 0.25 * bowl;
    // Shut where one distant view ends and the next begins.
    float band = abs(fract(p.y / bandHeight + 0.5) - 0.5) * bandHeight;
    return saturate(0.56 + slow * 1.1 + fine * 0.10 - near * 0.20 - saturate(near - 2) - 0.6 * saturate(1.7 - band) * (1 - bowl));
}

/// How far a point is inside an opening of the wall: one half at its edge, and one half more for each tile.
/// As a distance it lets the edge be cut as cleanly as every other line, whether the wall ends slowly or all at once.
static inline float beyondWall(float2 p, constant PrintUniforms &u, texture2d<uint> map, texture2d<float> noise) {
    float here = opening(p, u, map, noise);
    if (here <= 0 || here >= 1) return here;
    float2 slope = float2(opening(p + float2(0.25, 0), u, map, noise), opening(p + float2(0, 0.25), u, map, noise)) - here;
    return saturate(0.5 + 0.5 * (here - 0.5) / max(length(slope) * 4, 0.07));
}

/// The wall that is not there. Must match its place in `GroundMaterial.names`.
constant int openAir = 47;

/// Returns light on open space, light on rock, how violet it is, and how far beyond the wall the point is.
static inline float4 lightLevels(float2 p, constant PrintUniforms &u, constant Lamp *lamps, texture2d<uint> map,
                                 texture2d<float> noise) {
    float open = 0, rock = 0, violet = 0, plain = 0;
    for (int i = 0; i < u.lampCount; i++) {
        Lamp lamp = lamps[i];
        float2 path = lamp.position - p;
        float distance = length(path);
        if (distance >= lamp.radius) continue;
        float level = pow(1 - distance / lamp.radius, 1.25) * lamp.strength;
        const int steps = 22;
        float solid = 0;
        for (int s = 0; s < steps; s++) solid += solidity(map, u.mapSize, p + path * ((float(s) + 0.5) / float(steps)));
        solid *= distance / float(steps);
        float lit = level * exp(-7.0 * solid), through = level * exp(-0.95 * solid);
        if (lamp.violet > 0.5) violet = max(violet, through); else plain = max(plain, through);
        open = max(open, lit);
        rock = max(rock, through);
    }
    // On the peak there is no wall, only sky right up to the rock, and daylight falls on everything.
    if (int(tileAt(map, u.mapSize, floor(clamp(p, float2(0, 0), u.mapSize - 1))).y) == openAir)
        return float4(max(open, 0.8), max(rock, 0.62), 0, saturate(0.5 - 4 * (solidity(map, u.mapSize, handCut(noise, p)) - 0.5)));
    return float4(open, rock, saturate((violet - plain) * 60), beyondWall(p, u, map, noise));
}

// MARK: Inks

/// A change of ink is a hard cut, not a blend.
static inline float3 cuts(float level) { return saturate((level - float3(0.055, 0.19, 0.46)) / 0.012 + 0.5); }

static inline float3 pick(constant float4 *inks, float level) {
    float3 c = cuts(level);
    float3 ink = mix(inks[0].xyz, inks[1].xyz, c.x);
    ink = mix(ink, inks[2].xyz, c.y);
    return mix(ink, inks[3].xyz, c.z);
}

/// Shaded parts take the ink of a dimmer light, raised parts that of a brighter one.
static inline float3 pickForm(constant float4 *inks, float level, float form) {
    if (level < 0.022) return inks[0].xyz;      // far from any lamp all three are the same
    float3 shaded = pick(inks, level * 0.52), plain = pick(inks, level), raised = pick(inks, level * 1.7 + 0.01);
    return form < 0.5 ? mix(shaded, plain, saturate(form * 2)) : mix(plain, raised, saturate(form * 2 - 1));
}

static inline float3 lineColour(float level) { return mix(lineDark, lineLit, cuts(level).x); }
static inline float lineStrength(float level) { return 0.60 + 0.32 * cuts(level).x; }

/// The size of picture is given, not left to the graphics chip: it compares neighbouring points, and some of those may not be printed.
static inline float3 carved(texture2d_array<float> textures, float2 uv, uint slot, float size) {
#ifdef __METAL_VERSION__
    return textures.sample(wrapping, uv, slot, level(size)).xyz;
#else
    return textures.sample(wrapping, uv, slot).xyz;
#endif
}

/// Colour of one material, with its carved lines.
static inline float3 printed(float2 p, int index, float level, constant PrintUniforms &u, constant MaterialInks *materials,
                             texture2d_array<float> textures) {
    constant MaterialInks &m = materials[index];
    float2 uv = p / m.tiles;
    float shift = 1.0 / 1024.0;
    // Colour is printed slightly off the lines, as on paper.
    float size = log2(u.pixel / (m.tiles * shift));
    float3 block = carved(textures, uv - float2(2, 1) * shift, uint(m.slot), size);
    float line = carved(textures, uv, uint(m.slot), size).x;
    float3 ink = pickForm(m.first, level, block.y);
    if (m.hasSecond > 0.5) {
        float3 second = m.glows > 0.5 ? pick(m.second, max(level, 0.1) * 1.6) : pickForm(m.second, level, block.y);
        ink = mix(ink, second, block.z);
    }
    return mix(ink, lineColour(level), line * lineStrength(level));
}

// MARK: Sprites in lamplight

/// Things standing in the open are tinted by the same steps of light as the wall behind them.
static inline float3 spriteTint(float level, float amount) {
    float3 c = cuts(level);
    float3 tint = mix(float3(.40, .50, .66), float3(.62, .70, .80), c.x);
    tint = mix(tint, float3(.94, .92, .86), c.y);
    tint = mix(tint, float3(1.02, .99, .92), c.z);
    return mix(float3(1, 1, 1), tint, amount);
}

// MARK: Ground

/// Material at a point. Borders between materials wander instead of following the tiles.
/// `found` is what the map has at `p + wander`.
static inline int materialAt(float2 p, uint found, constant PrintUniforms &u, texture2d<uint> map) {
    if (found == 0 || found == 255) found = tileAt(map, u.mapSize, floor(p)).x;
    if (found == 255) {
        // Beside the mountain, under the ends of the street, the ground goes on as its mirror image. Its top row is all earth, as there.
        float2 tile = floor(p);
        tile.x = tile.x < 0 ? -1 - tile.x : 2 * u.mapSize.x - 1 - tile.x;
        found = tile.y < 1 ? 1 : tileAt(map, u.mapSize, tile).x;
    }
    if (found == 0 || found == 255) {
        // Just outside a rounded inner corner: use whichever neighbour is solid.
        float2 side = sign(fract(p) - 0.5);
        found = tileAt(map, u.mapSize, floor(p) + float2(side.x, 0)).x;
        if (found == 0 || found == 255) found = tileAt(map, u.mapSize, floor(p) + float2(0, side.y)).x;
        if (found == 0 || found == 255) found = 1;
    }
    return int(found) - 1;
}

/// Flakes that have broken off along one straight edge: slanted facets of every size, with bare edge between some of them.
/// `along` runs with the edge and `into` runs into the rock.
static inline float flakes(float along, float into, float row, float fresh) {
    const float spacing = 0.23;
    float place = along / spacing, cell = floor(place);
    float low = cell + (hash(float2(cell, row)) - 0.5) * 0.7;
    if (place < low) {
        cell -= 1; low = cell + (hash(float2(cell, row)) - 0.5) * 0.7;
    }
    float high = cell + 1 + (hash(float2(cell + 1, row)) - 0.5) * 0.7;
    if (place > high) {
        cell += 1; low = high; high = cell + 1 + (hash(float2(cell + 1, row)) - 0.5) * 0.7;
    }
    float r = hash(float2(cell + 7.3, row));
    float depth = 0.115 * saturate(r * 1.5 - 0.42 + 0.5 * fresh);
    float width = (high - low) * spacing, x = (place - low) * spacing;
    // A steep side, a long side, and a flat bottom that tips a little.
    float turn = fract(r * 17);
    float left = x * mix(0.8, 2.6, turn), right = (width - x) * mix(2.6, 0.8, turn);
    float bottom = depth * (1 + (x / width - 0.5) * (turn - 0.5) * 0.9);
    return min(min(left, right), bottom) - into;
}

/// The broken lip of a cut edge: positive inside it.
static inline float brokenLip(float2 q, constant PrintUniforms &u, texture2d<uint> map) {
    float2 tile = floor(q), f = q - tile;
    float best = -1;
    for (int i = 0; i < 4; i++) {
        float2 step = i == 0 ? float2(-1, 0) : i == 1 ? float2(1, 0) : i == 2 ? float2(0, -1) : float2(0, 1);
        float into = i == 0 ? f.x : i == 1 ? 1 - f.x : i == 2 ? f.y : 1 - f.y;
        if (into > 0.2) continue;
        uint4 beside = tileAt(map, u.mapSize, tile + step);
        if (beside.x > 0) continue;
        float along = i < 2 ? q.y : q.x;
        float row = i < 2 ? tile.x * 2 + float(i) : 900 + tile.y * 2 + float(i);
        best = max(best, flakes(along, into, row, float(beside.w) / 255));
    }
    return best;
}

/// Cracks that spread through a tile as it is hit.
static inline float cracks(float2 q, float damage) {
    if (damage <= 0) return 0;
    float2 g = q * 4.5, cell = floor(g);
    float nearest = 9, second = 9;
    for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
        float2 c = cell + float2(x, y);
        float d = length(c + 0.5 + (float2(hash(c), hash(c + 31.7)) - 0.5) * 0.9 - g);
        if (d < nearest) { second = nearest; nearest = d; } else second = min(second, d);
    }
    float reach = 1 - length(fract(q) - 0.5) * 1.2;
    return saturate((0.03 + 0.10 * damage - (second - nearest)) * 22) * saturate((damage + reach - 0.75) * 5);
}

/// `height` is 0 at the top of the picture and 1 at the ground.
static inline float3 skyColour(float height, constant SkyInks &sky) {
    float3 colour = sky.stops[0].xyz;
    for (int i = 1; i < 8; i++) {
        float low = sky.stops[i - 1].w;
        colour = mix(colour, sky.stops[i].xyz, saturate((height - low) / max(sky.stops[i].w - low, 0.0001)));
    }
    return colour;
}

/// 1 under the open sky and 0 a little way below the ground.
static inline float outdoors(float y) { return 1 - smoothstep(-0.2, 0.8, y); }

/// What the light of the sky does to something at this place. Her lantern takes some of it away.
static inline float3 skyTint(float3 light, float y, float lamplight, float amount) {
    return mix(float3(1, 1, 1), light, amount * outdoors(y) * (1 - 0.6 * cuts(lamplight).y));
}

/// The distance in the openings of a wall. It is graded like the sky of a print, in a few steps that drift into each other,
/// and it stays with the screen, because it is so far away.
static inline float3 farther(float2 p, constant MaterialInks &wall, constant PrintUniforms &u, texture2d<float> noise) {
    float2 place = p - u.camera * 0.94;
    float drift = noise.sample(wrapping, float2(place.x / 26, place.y / 2.6 + 0.37)).y - 0.5;
    float height = saturate((p.y - u.camera.y) / 9 + 0.5 + drift * 0.42) * 6;
    height = (floor(height) + smoothstep(0.30, 0.70, fract(height))) / 6;
    return mix(wall.far[0].xyz, wall.far[1].xyz, height);
}

/// Sky above the village, and the rock and caves below it. `light` is the small light picture at this point.
static inline float3 mountain(float2 p, float4 light, constant PrintUniforms &u, constant SkyInks &sky, constant MaterialInks *materials,
                              texture2d<uint> map, texture2d_array<float> textures, texture2d<float> noise) {
    float3 slow = noise.sample(wrapping, p / 5.0).xyz;
    if (p.y < 0) return skyColour(saturate(1 + p.y / u.skyHeight + (slow.x - 0.5) * 0.05), sky);

    float2 q = handCut(noise, p);
    float edge = (solidity(map, u.mapSize, q) - 0.5) * rounding;     // positive inside the rock
    float under = saturate(edge / u.pixel + 0.5);
    float swell = noise.sample(wrapping, p / 3.1 + 0.6).z;
    float2 quick = noise.sample(wrapping, p / 1.7).xy - 0.5;
    float wobble = (slow.z - 0.5) * 0.09 + quick.x * 0.03;

    float3 rock = float3(0, 0, 0), cave = float3(0, 0, 0);
    if (under > 0) {
        float level = light.y; level += wobble * smoothstep(0.0, 0.2, level);
        float2 wander = (noise.sample(wrapping, p / 4.3 + 0.21).xy - 0.5) * 1.3 + quick * 0.16;
        float2 from = floor(q + wander);
        uint found = tileAt(map, u.mapSize, from).x;
        int material = materialAt(q, found, u, map);
        // A bright rim where the rock has been cut.
        float rim = saturate((0.085 + 0.03 * swell - edge) * 40);
        rock = printed(p, material, level, u, materials, textures);
        rock = mix(rock, pick(materials[material].first, level * 1.7 + 0.01), rim * cuts(level).x);

        float width = u.point * (0.6 + 0.7 * swell);
        float border = 0;
        for (int i = 0; i < 2; i++) {
            float2 step = (i == 0 ? float2(1, 0) : float2(0, 1)) * width;
            float2 there = floor(q + step + wander);
            // Mostly it is the same tile again.
            if (there.x == from.x && there.y == from.y && found != 0 && found != 255) continue;
            if (materialAt(q + step, tileAt(map, u.mapSize, there).x, u, map) != material) border = 1;
        }
        rock = mix(rock, lineColour(level), border * lineStrength(level) * (1 - rim));
        uint4 tile = tileAt(map, u.mapSize, floor(q));
        if (tile.x > 0) rock = mix(rock, lineLit, cracks(q, float(tile.z) / 255) * 0.92);

        float seen = cuts(level).y;
        if (seen > 0) {
            float lip = brokenLip(q, u, map);
            // Freshly broken rock: its own lightest ink, with some of the paper showing through.
            float3 broken = mix(pick(materials[material].first, 1), paper, 0.18 + 0.30 * cuts(level).z);
            rock = mix(rock, broken, saturate(lip / u.pixel + 0.5) * seen);
            rock = mix(rock, lineLit, saturate((u.point * 0.6 - abs(lip)) / u.pixel + 0.5) * seen * 0.80);
        }
        rock = mix(rock, rock * float3(0.98, 0.84, 1.12), light.z * cuts(level).x);
    }
    if (under < 1) {
        float level = light.x; level += wobble * smoothstep(0.0, 0.2, level);
        int wall = int(tileAt(map, u.mapSize, floor(clamp(p + (slow.xy - 0.5) * 3.0 + wobble * 6, float2(0, 0), u.mapSize - 1))).y);
        // Walls sit behind the rock, so they slide a little slower than it does.
        float2 behind = p - (u.camera - u.mapSize * 0.5) * 0.10;
        float beside = saturate((edge + 0.10 + 0.05 * swell) * 60);
        float beyond = (light.w - 0.5) * 2;                                // in tiles
        float open = saturate(beyond / u.pixel + 0.5);
        if (open < 1) {
            cave = printed(behind, wall, level * mix(1.0, 0.45, beside), u, materials, textures);
            cave = mix(cave, cave * float3(0.98, 0.84, 1.12), light.z * cuts(level).x);
            // The wall is thick, so a band of it along the edge lies in shade, a deeper one of its own ink.
            cave *= mix(float3(1, 1, 1), cave * 0.45 + 0.44, saturate((beyond + 0.16 + 0.30 * swell) / u.pixel + 0.5));
        }
        // Openings show pale distance. The farther caves are drawn over it as parts.
        if (open > 0) cave = mix(cave, farther(p, materials[wall], u, noise) * spriteTint(light.x, 1), open);
        float brush = u.point * (0.6 + 0.8 * swell);
        cave = mix(cave, lineColour(level), saturate((brush - abs(beyond + brush)) / u.pixel + 0.5) * 0.90);
    }
    float3 colour = mix(cave, rock, under);

    // Dusk reaches a little way below the ground line.
    float lit = cuts(max(light.x, light.y)).y;
    colour = mix(colour, mix(float3(.290, .424, .533), float3(.416, .416, .408), under) * sky.light.xyz, exp(-1.5 * p.y) * 0.55 * (1 - lit));
    float outline = u.point * (0.55 + 0.55 * swell);
    return mix(colour, lineLit, saturate((outline - abs(edge)) / u.pixel + 0.5) * 0.95);
}

// MARK: Water, drawn over everything that stands in it

/// Depth of the water in a tile, from 0 to 1, or -1 in rock.
static inline float depthAt(texture2d<uint> map, float2 size, float2 tile) {
    uint4 t = tileAt(map, size, tile);
    return t.x > 0 ? -1.0 : float(t.z) / 255;
}

static inline float wander3(texture2d<float> noise, float2 p, float time) {
    return (noise.sample(wrapping, float2(p.x / 4, p.y / 2 - time * 1.2)).y - 0.5) * 0.12;
}

/// Premultiplied ink of the water at a point. Clear where there is none.
static inline float4 water(float2 p, float4 light, constant PrintUniforms &u, texture2d<uint> map, texture2d<float> noise) {
    if (p.y < 0) return float4(0, 0, 0, 0);
    float2 q = handCut(noise, p);
    float open = 0.5 - (solidity(map, u.mapSize, q) - 0.5) * rounding / u.pixel;
    if (open <= 0) return float4(0, 0, 0, 0);
    // The bent edge of the rock may reach into a tile that is solid. The water there belongs to the tile beside it.
    float2 tile = floor(q), f = q - tile;
    float own = depthAt(map, u.mapSize, tile);
    if (own < 0) {
        float2 side = float2(f.x < 0.5 ? -1.0 : 1.0, 0), end = float2(0, f.y < 0.5 ? -1.0 : 1.0);
        bool sideFirst = abs(f.x - 0.5) > abs(f.y - 0.5);
        float2 first = sideFirst ? side : end, other = sideFirst ? end : side;
        float2 move = depthAt(map, u.mapSize, tile + first) >= 0 ? first : other;
        tile += move; f -= move;
        own = depthAt(map, u.mapSize, tile);
    }
    if (own <= 0) return float4(0, 0, 0, 0);

    float above = depthAt(map, u.mapSize, tile + float2(0, -1)), below = depthAt(map, u.mapSize, tile + float2(0, 1));
    float into = 1;     // tiles below the surface
    if (above <= 0) {
        // Slope gently from the middle of one tile to the next.
        float2 way = float2(f.x < 0.5 ? -1.0 : 1.0, 0);
        float beside = depthAt(map, u.mapSize, tile + way);
        float depth = beside > 0 ? mix(own, beside, abs(f.x - 0.5)) : own;
        float wave = sin(p.x * 3.1 + u.time * 1.7) * 0.030 + sin(p.x * 7.3 - u.time * 2.3) * 0.012;
        into = f.y - (1 - depth) + wave * saturate(depth * 4);
    }
    if (above < 0 && own > 0.99) into = 1;      // full to the ceiling, with no surface to see
    bool falls = below >= 0 && below < 0.9 && own < 0.95;
    if (falls) {
        float wander = (noise.sample(wrapping, float2(p.x / 5, p.y / 3 - u.time * 0.9)).x - 0.5) * 0.16;
        into = 0.13 + own * 0.32 - abs(f.x - 0.5 + wander);
    }
    float inside = saturate(into / u.pixel + 0.5) * saturate(open);
    if (inside <= 0) return float4(0, 0, 0, 0);

    float level = max(light.x, light.y * 0.6);
    float3 lit = cuts(level);
    float3 ink = mix(mix(float3(.043, .118, .235), float3(.094, .255, .420), lit.x), float3(.176, .427, .533), lit.y);
    float cover = mix(0.62, 0.40, lit.y);
    // Long bands that drift, as the sea is cut in the old prints.
    float bend = (noise.sample(wrapping, p / float2(9, 5) + float2(u.time * 0.010, 0)).x - 0.5) * 1.5;
    float band = falls ? sin((f.x + wander3(noise, p, u.time)) * 34) : sin((p.y + bend + sin(p.x * 1.1 + u.time * 0.6) * 0.06) * 15);
    float mark = saturate((band - 0.80) * 9) * (falls ? 0.9 : 0.55);
    ink = mix(ink, mix(float3(.145, .322, .478), foamDim, lit.y), mark);
    cover = mix(cover, 0.70, mark);
    // The surface is a line of foam with an inked edge.
    float crest = saturate((0.050 - into) / u.pixel + 0.5), edge = saturate((u.point * 0.8 - into) / u.pixel + 0.5);
    if (above > 0 && !falls) { crest = 0; edge = 0; }
    ink = mix(ink, mix(foamDim * 0.55, paper, lit.y), crest);
    ink = mix(ink, lineLit, edge);
    cover = max(cover, crest * 0.95);
    return float4(ink, 1) * cover * inside;
}

// MARK: Wear. Fixed to the mountain or the screen, so nothing flickers.

/// What belongs to the sheet of paper, which is the screen: its fibres, brown spots, and how far a point is from the yellowed border.
static inline float3 sheet(float2 at, float2 screen, texture2d<float> noise) {
    float2 border = min(at, screen - at) / 56;
    return float3(noise.sample(wrapping, at / float2(260, 130)).w, smoothstep(0.84, 1.0, noise.sample(wrapping, at / 420 + 0.7).z),
                  smoothstep(0.0, 0.7, min(border.x, border.y) + (noise.sample(wrapping, at / 300).z - 0.5) * 0.5));
}

/// `clean` is 1 where people and lanterns are printed without wear. `sheet` is what the function above says.
static inline float3 wear(float3 colour, float clean, float2 p, float3 sheet, texture2d<float> noise) {
    float worn = smoothstep(0.35, 0.85, noise.sample(wrapping, p / 6.1 + 0.13).z);
    float grain = sin((p.y + (noise.sample(wrapping, p / float2(24, 9)).x - 0.5) * 1.1) * 30);
    float speck = noise.sample(wrapping, p / 1.9).w;
    float rub = noise.sample(wrapping, p / float2(9.0, 1.1) + 0.4).w;
    float thin = smoothstep(0.62, 0.95, speck + 0.12 * grain + 0.22 * worn) * (0.10 + 0.26 * worn);
    thin += smoothstep(0.72, 0.92, rub + 0.16 * worn) * 0.30;
    float bright = dot(colour, float3(0.333, 0.333, 0.333));
    float keep = 1 - clean * 0.75;
    colour = mix(colour, paper * 0.92, 0.8 * saturate(thin) * keep * (0.22 + 0.78 * pow(bright, 0.6)));
    colour *= 1 + 0.030 * grain * keep + 0.06 * (sheet.x - 0.5);
    colour = mix(colour, colour * float3(.780, .604, .384), sheet.y * 0.30 * keep);
    return mix(colour, colour * float3(.902, .800, .612), mix(0.72, 0.30, sheet.z) * (1 - 0.3 * clean));
}

/// The same all at once. `at` is the position in points.
static inline float3 wear(float3 colour, float clean, float2 p, float2 at, float2 screen, constant PrintUniforms &u, texture2d<float> noise) {
    return wear(colour, clean, p, sheet(at, screen, noise), noise);
}
