// Draws one still of the game. preview.py prepares the artwork and builds this.
#include "metal_shim.h"
#include "../../App/Kinmyaku/Parts.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <thread>
#include <atomic>

template <class T> void get(FILE *f, T *into, size_t count = 1) { if (fread((void *)into, sizeof(T), count, f) != count) { fputs("short input\n", stderr); exit(1); } }

struct PartSet { texture2d<float> pages, glows, flow; vector<FlowInks> inks; vector<PartPiece> pieces; };

int main(int argc, char **argv) {
    if (argc < 4) { fputs("usage: preview ART WIDTH SCENE.ppm...      each SCENE.bin is read from beside its picture\n", stderr); return 2; }
    FILE *f = fopen(argv[1], "rb"); if (!f) return 1;
    auto load = [&](texture2d<float> &t) { get(f, &t.w); get(f, &t.h); t.pixels->resize(size_t(t.w) * t.h * 4); get(f, t.pixels->data(), t.pixels->size()); };
    int materialCount; get(f, &materialCount);
    vector<MaterialInks> inks(materialCount); for (auto &m : inks) get(f, (float *)&m, 36);
    texture2d<float> noise; load(noise);
    texture2d_array<float> textures; textures.layers->resize(materialCount); for (auto &t : *textures.layers) load(t);
    int setCount; get(f, &setCount); vector<PartSet> sets(setCount);
    for (auto &set : sets) {
        int flows, w, h; load(set.pages); load(set.glows); get(f, &flows); set.pieces.resize(flows); get(f, set.pieces.data(), flows);
        get(f, &flows); get(f, &w); get(f, &h); set.inks.resize(flows); for (auto &i : set.inks) get(f, (float *)&i, 24);
        if (!flows) continue;
        vector<unsigned short> raw(size_t(w) * h * 2); get(f, raw.data(), raw.size()); set.flow.w = w; set.flow.h = h; set.flow.wide->resize(size_t(w) * h);
        for (size_t i = 0; i < size_t(w) * h; i++) set.flow.wide[i] = float4(raw[i * 2], raw[i * 2 + 1], 0, 0) / 65535.f;
    }
    fclose(f);

    for (int n = 3; n < argc; n++) {
    std::string name = argv[n]; f = fopen((name.substr(0, name.size() - 3) + "bin").c_str(), "rb"); if (!f) return 1;
    int mw, mh, lampCount, partCount, batchCount; float camera[2], feet[2], time, across;
    get(f, &mw); get(f, &mh); get(f, &lampCount); get(f, &partCount); get(f, &batchCount); get(f, camera, 2); get(f, feet, 2); get(f, &time); get(f, &across);
    texture2d<uint> map; map.w = mw; map.h = mh; map.pixels->resize(mw * mh);
    vector<unsigned char> bytes(mw * mh * 4); get(f, bytes.data(), bytes.size());
    for (int i = 0; i < mw * mh; i++) map.pixels[i] = uint4(bytes[i * 4], bytes[i * 4 + 1], bytes[i * 4 + 2], bytes[i * 4 + 3]);
    vector<Lamp> lamps(maxLamps); for (int i = 0; i < lampCount; i++) get(f, (float *)&lamps[i], 6);
    vector<PartInstance> parts(partCount); get(f, parts.data(), partCount);
    vector<int> batches(batchCount * 4); get(f, batches.data(), batches.size());

    vector<float4> figureInks(128); get(f, figureInks.data(), 128);
    struct Figure { vector<FigureVertex> corners; vector<uint> order; float opacity; }; int figureCount; get(f, &figureCount); vector<Figure> figures(figureCount);
    for (auto &g : figures) { int v, i; get(f, &v); get(f, &i); get(f, &g.opacity); g.corners.resize(v); g.order.resize(i); get(f, g.corners.data(), v); get(f, g.order.data(), i); }
    // Scenes from before there were skies end here.
    SkyInks sky = eveningSky; if (fread((void *)&sky, sizeof sky, 1, f) != 1) sky = eveningSky;
    fclose(f);
    int W = atoi(argv[2]), H = W * 2868 / 1320; float scale = 3.f * W / 1320, tilePixels = W / across;
    if (const char *height = getenv("HEIGHT")) H = atoi(height), scale = tilePixels / 56;   // a screen of another shape
    PrintUniforms u{}; u.camera = float2(camera[0], camera[1]); u.origin = u.camera - float2(W, H) * .5f / tilePixels;
    u.mapSize = float2(mw, mh); u.pixel = 1 / tilePixels; u.point = scale / tilePixels; u.time = time; u.skyHeight = 9; u.lampCount = lampCount;
    const int small = 4; int lw = W / small + 1, lh = H / small + 1; vector<float4> light(size_t(lw) * lh);
    vector<unsigned char> out(size_t(W) * H * 3);
    auto rows = [&](int n, auto body) {
        std::atomic<int> next{0}; vector<std::thread> pool;
        for (unsigned i = 0; i < std::thread::hardware_concurrency(); i++) pool.emplace_back([&] { for (int y; (y = next++) < n;) body(y); });
        for (auto &t : pool) t.join();
    };
    rows(lh, [&](int y) { for (int x = 0; x < lw; x++) light[size_t(y) * lw + x] = lightLevels(u.origin + float2((x + .5f) * small, (y + .5f) * small) * u.pixel, u, lamps.data(), map, noise); });
    auto lightAt = [&](float2 pixel) {
        float lx = std::clamp(pixel.x / small - .5f, 0.f, lw - 1.001f), ly = std::clamp(pixel.y / small - .5f, 0.f, lh - 1.001f); int ix = int(lx), iy = int(ly);
        auto at = [&](int a, int b) { return light[size_t(iy + b) * lw + ix + a]; };
        return mix(mix(at(0, 0), at(1, 0), lx - ix), mix(at(0, 1), at(1, 1), lx - ix), ly - iy);
    };
    vector<float3> image(size_t(W) * H);
    rows(H, [&](int y) { for (int x = 0; x < W; x++) {
        float2 pixel(x + .5f, y + .5f); image[size_t(y) * W + x] = mountain(u.origin + pixel * u.pixel, lightAt(pixel), u, sky, inks.data(), map, textures, noise);
    } });
    // Each strip of a part is two triangles, filled where a pixel's middle is inside.
    vector<float> clean(size_t(W) * H);
    auto drawFigures = [&] {
        for (auto &g : figures) for (bool rim : {true, false}) for (size_t i = 0; i + 2 < g.order.size(); i += 3) {
            float2 p[3]; for (int k = 0; k < 3; k++) p[k] = (figurePlace(g.corners[g.order[i + k]], rim) - u.origin) * tilePixels;
            uint ink = g.corners[g.order[i]].ink; float2 e = p[1] - p[0], h = p[2] - p[0]; float area = e.x * h.y - e.y * h.x; if (abs(area) < 1e-5f) continue;
            int x0 = std::max(0, int(std::min({p[0].x, p[1].x, p[2].x}))), x1 = std::min(W - 1, int(std::max({p[0].x, p[1].x, p[2].x})));
            int y0 = std::max(0, int(std::min({p[0].y, p[1].y, p[2].y}))), y1 = std::min(H - 1, int(std::max({p[0].y, p[1].y, p[2].y})));
            for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
                int inside = 0;         // of 16 samples, where the app has 4
                for (int n = 0; n < 16; n++) { float2 d = float2(x + (n % 4 + .5f) / 4, y + (n / 4 + .5f) / 4) - p[0]; float s = (d.x * h.y - d.y * h.x) / area, t = (e.x * d.y - e.y * d.x) / area; inside += s >= 0 && t >= 0 && s + t <= 1; }
                if (!inside) continue;
                float2 pixel(x + .5f, y + .5f); size_t at = size_t(y) * W + x; float a = g.opacity * inside / 16;
                image[at] = mix(image[at], figureColour(ink, figureInks.data(), u.origin + pixel * u.pixel, lightAt(pixel), rim, sky), a); clean[at] = mix(clean[at], .75f, a);
            }
        }
    };
    bool drawn = false;
    for (int b = 0; b < batchCount; b++) {
        if (batches[b * 4 + 3] && !drawn) { drawFigures(); drawn = true; }
        PartSet &set = sets[batches[b * 4]];
        for (int i = batches[b * 4 + 1], end = i + batches[b * 4 + 2]; i < end; i++) for (uint v = 0; v + 2 < partVertices; v++) {
            const PartInstance &part = parts[i]; float2 c[3], q[3], p[3];
            for (int k = 0; k < 3; k++) { auto corner = partCorner(v + k, part, set.pieces.data()); c[k] = corner.onPart; q[k] = corner.onPage; p[k] = (partPlace(c[k], part) - u.origin) * tilePixels; }
            float2 e = p[1] - p[0], g = p[2] - p[0]; float area = e.x * g.y - e.y * g.x; if (abs(area) < 1e-5f) continue;
            float2 ce = c[1] - c[0], cg = c[2] - c[0], across = (ce * g.y - cg * e.y) / area, down = (cg * e.x - ce * g.x) / area;
            int x0 = std::max(0, int(std::min({p[0].x, p[1].x, p[2].x}))), x1 = std::min(W - 1, int(std::max({p[0].x, p[1].x, p[2].x})));
            int y0 = std::max(0, int(std::min({p[0].y, p[1].y, p[2].y}))), y1 = std::min(H - 1, int(std::max({p[0].y, p[1].y, p[2].y})));
            auto line = [&](int y) { for (int x = x0; x <= x1; x++) {
                float2 pixel(x + .5f, y + .5f), d = pixel - p[0]; float s = (d.x * g.y - d.y * g.x) / area, t = (e.x * d.y - e.y * d.x) / area;
                if (s < 0 || t <= 0 || s + t > 1) continue;
                float4 ink = printedPart(c[0] + ce * s + cg * t, q[0] + (q[1] - q[0]) * s + (q[2] - q[0]) * t, across, down, u.origin + pixel * u.pixel, lightAt(pixel), part, set.inks.data(), sky, time, set.pages, set.glows, set.flow);
                float3 &under = image[size_t(y) * W + x]; under = under * (1 - ink.w) + float3(ink.x, ink.y, ink.z);
            } };
            if (y1 - y0 > 60) rows(y1 - y0 + 1, [&](int y) { line(y0 + y); }); else for (int y = y0; y <= y1; y++) line(y);
        }
    }
    if (!drawn) drawFigures();
    rows(H, [&](int y) { for (int x = 0; x < W; x++) {
        float2 pixel(x + .5f, y + .5f); float4 w = water(u.origin + pixel * u.pixel, lightAt(pixel), u, map, noise); float3 &c = image[size_t(y) * W + x]; c = c * (1 - w.w) + float3(w.x, w.y, w.z);
    } });
    rows(H, [&](int y) { for (int x = 0; x < W; x++) {
        float2 pixel(x + .5f, y + .5f); float3 c = wear(image[size_t(y) * W + x], clean[size_t(y) * W + x], u.origin + pixel * u.pixel, pixel / scale, float2(W, H) / scale, u, noise);
        for (int k = 0; k < 3; k++) out[(size_t(y) * W + x) * 3 + k] = (unsigned char)(std::clamp(c[k], 0.f, 1.f) * 255 + .5f);
    } });
    FILE *o = fopen(argv[n], "wb"); fprintf(o, "P6 %d %d 255\n", W, H); fwrite(out.data(), 1, out.size(), o); fclose(o);
    }
}
