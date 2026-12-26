// Draws the frames of a story scene to standard output as plain RGB. film.py prepares the artwork and builds this.
// Each processor core draws whole frames. The artwork is loaded at several sizes, as the app's textures are.
#include "../preview/metal_shim.h"
#include "../../App/Kinmyaku/Parts.h"
#include <condition_variable>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>
#include <mutex>
#include <string>
#include <thread>

struct Reader { const unsigned char *at; template <class T> void get(T *into, size_t n = 1) { memcpy((void *)into, at, sizeof(T) * n); at += sizeof(T) * n; } };
static vector<unsigned char> whole(const char *name) {
    FILE *f = fopen(name, "rb"); if (!f) { fprintf(stderr, "no %s\n", name); exit(1); }
    fseek(f, 0, SEEK_END); vector<unsigned char> data(ftell(f)); rewind(f); if (fread(data.data(), 1, data.size(), f) != data.size()) exit(1); fclose(f); return data;
}

const int levels = 4;
struct PartSet { texture2d<float> pages[levels], glows[levels]; vector<FlowInks> inks; vector<PartPiece> pieces; texture2d<float> flow; };
struct Figure { vector<FigureVertex> corners; vector<uint> order; float opacity; };

static texture2d<float> half(const texture2d<float> &t) {
    texture2d<float> s; s.w = t.w / 2; s.h = t.h / 2; s.pixels->resize(size_t(s.w) * s.h * 4);
    for (int y = 0; y < s.h; y++) for (int x = 0; x < s.w; x++) for (int k = 0; k < 4; k++) {
        const unsigned char *p = &t.pixels[(size_t(y) * 2 * t.w + x * 2) * 4 + k];
        s.pixels[(size_t(y) * s.w + x) * 4 + k] = (p[0] + p[4] + p[t.w * 4] + p[t.w * 4 + 4] + 2) / 4;
    }
    return s;
}

int main(int argc, char **argv) {
    if (argc < 6) { fputs("usage: film FRAMES.bin GROUND.art WIDTH POINTS_WIDE POINTS_HIGH SET_NUMBER:SET.art...\n", stderr); return 2; }
    const int W = atoi(argv[3]); const float points = atof(argv[4]), high = atof(argv[5]); const int H = int(W * high / points / 2 + .5f) * 2; const float scale = W / points;
    auto load = [](Reader &r, texture2d<float> &t) { r.get(&t.w); r.get(&t.h); t.pixels->resize(size_t(t.w) * t.h * 4); r.get(t.pixels->data(), t.pixels->size()); };

    vector<MaterialInks> inks; texture2d<float> noise; texture2d_array<float> textures[levels];
    std::map<int, PartSet> sets; vector<std::thread> loading;
    for (int i = 6; i < argc; i++) sets[atoi(argv[i])];
    loading.emplace_back([&] {
        auto data = whole(argv[2]); Reader r{data.data()}; int n; r.get(&n); inks.resize(n); for (auto &m : inks) r.get((float *)&m, 44);
        load(r, noise); for (auto &t : textures) t.layers->resize(n);
        for (int i = 0; i < n; i++) { load(r, textures[0].layers[i]); for (int l = 1; l < levels; l++) textures[l].layers[i] = half(textures[l - 1].layers[i]); }
    });
    for (int i = 6; i < argc; i++) loading.emplace_back([&, i] {
        PartSet &set = sets[atoi(argv[i])]; auto data = whole(strchr(argv[i], ':') + 1); Reader r{data.data()}; int flows, w, h; load(r, set.pages[0]); load(r, set.glows[0]); r.get(&flows); set.pieces.resize(flows); r.get(set.pieces.data(), flows);
        for (int l = 1; l < levels; l++) { set.pages[l] = half(set.pages[l - 1]); set.glows[l] = half(set.glows[l - 1]); }
        r.get(&flows); r.get(&w); r.get(&h); set.inks.resize(flows); for (auto &i : set.inks) r.get((float *)&i, 24);
        if (!flows) return;
        vector<unsigned short> raw(size_t(w) * h * 2); r.get(raw.data(), raw.size()); set.flow.w = w; set.flow.h = h; set.flow.wide->resize(size_t(w) * h);
        for (size_t i = 0; i < size_t(w) * h; i++) set.flow.wide[i] = float4(raw[i * 2], raw[i * 2 + 1], 0, 0) / 65535.f;
    });
    for (auto &t : loading) t.join();

    auto film = whole(argv[1]); Reader head{film.data()}; int setCount; head.get(&setCount); head.at += 4 * setCount;
    vector<float4> figureInks(128); head.get(figureInks.data(), 128);
    std::mutex reading, writing; std::condition_variable turn; int next = 0, written = 0; const unsigned char *end = film.data() + film.size();

    auto work = [&] {
        const int small = 4; int lw = W / small + 2, lh = H / small + 2;
        vector<float4> light(size_t(lw) * lh); vector<float3> image(size_t(W) * H); vector<float> clean(size_t(W) * H); vector<unsigned char> out(size_t(W) * H * 3);
        while (true) {
            int mw, mh, lampCount, partCount, batchCount, figureCount, mine; float camera[2], tile, time, veil; SkyInks sky;
            texture2d<uint> map; vector<Lamp> lamps(maxLamps); vector<PartInstance> parts; vector<int> batches; vector<Figure> figures;
            {
                std::lock_guard<std::mutex> lock(reading); if (head.at >= end) return; mine = next++; Reader &f = head;
                for (int *v : {&mw, &mh, &lampCount, &partCount, &batchCount, &figureCount}) f.get(v);
                f.get(camera, 2); f.get(&tile); f.get(&time); f.get(&veil); f.get(&sky);
                map.w = mw; map.h = mh; map.pixels->resize(mw * mh); for (int i = 0; i < mw * mh; i++) { unsigned char b[4]; f.get(b, 4); map.pixels[i] = uint4(b[0], b[1], b[2], b[3]); }
                for (int i = 0; i < lampCount; i++) f.get((float *)&lamps[i], 6);
                parts.resize(partCount); f.get(parts.data(), partCount); batches.resize(batchCount * 4); f.get(batches.data(), batches.size()); figures.resize(figureCount);
                for (auto &g : figures) { int v, i; f.get(&v); f.get(&i); f.get(&g.opacity); g.corners.resize(v); g.order.resize(i); f.get(g.corners.data(), v); f.get(g.order.data(), i); }
            }
            float tilePixels = tile * scale;
            PrintUniforms u{}; u.camera = float2(camera[0], camera[1]); u.origin = u.camera - float2(W, H) * .5f / tilePixels;
            u.mapSize = float2(mw, mh); u.pixel = 1 / tilePixels; u.point = 1 / tile; u.time = time; u.skyHeight = 9; u.lampCount = lampCount;
            for (int y = 0; y < lh; y++) for (int x = 0; x < lw; x++) light[size_t(y) * lw + x] = lightLevels(u.origin + float2((x + .5f) * small, (y + .5f) * small) * u.pixel, u, lamps.data(), map, noise);
            auto lightAt = [&](float2 pixel) {
                float lx = std::clamp(pixel.x / small - .5f, 0.f, lw - 1.001f), ly = std::clamp(pixel.y / small - .5f, 0.f, lh - 1.001f); int ix = int(lx), iy = int(ly);
                auto at = [&](int a, int b) { return light[size_t(iy + b) * lw + ix + a]; };
                return mix(mix(at(0, 0), at(1, 0), lx - ix), mix(at(0, 1), at(1, 1), lx - ix), ly - iy);
            };
            auto level = [](float ratio) { return std::clamp(int(std::floor(std::log2(std::max(ratio, 1.f)) + .35f)), 0, levels - 1); };
            const auto &ground = textures[level(168 / tilePixels)];
            for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { float2 pixel(x + .5f, y + .5f); image[size_t(y) * W + x] = mountain(u.origin + pixel * u.pixel, lightAt(pixel), u, sky, inks.data(), map, ground, noise); }
            std::fill(clean.begin(), clean.end(), 0.f);
            struct Box { int x0, x1, y0, y1; };
            auto box = [&](const float2 *p) { return Box{std::max(0, int(std::min({p[0].x, p[1].x, p[2].x}))), std::min(W - 1, int(std::max({p[0].x, p[1].x, p[2].x}))), std::max(0, int(std::min({p[0].y, p[1].y, p[2].y}))), std::min(H - 1, int(std::max({p[0].y, p[1].y, p[2].y})))}; };
            auto drawFigures = [&] {
                for (auto &g : figures) for (bool rim : {true, false}) for (size_t i = 0; i + 2 < g.order.size(); i += 3) {
                    float2 p[3]; for (int k = 0; k < 3; k++) p[k] = (figurePlace(g.corners[g.order[i + k]], rim) - u.origin) * tilePixels;
                    uint ink = g.corners[g.order[i]].ink; float2 e = p[1] - p[0], h = p[2] - p[0]; float area = e.x * h.y - e.y * h.x; if (abs(area) < 1e-5f) continue;
                    Box b = box(p);
                    for (int y = b.y0; y <= b.y1; y++) for (int x = b.x0; x <= b.x1; x++) {
                        int inside = 0; for (int n = 0; n < 16; n++) { float2 d = float2(x + (n % 4 + .5f) / 4, y + (n / 4 + .5f) / 4) - p[0]; float s = (d.x * h.y - d.y * h.x) / area, t = (e.x * d.y - e.y * d.x) / area; inside += s >= 0 && t >= 0 && s + t <= 1; }
                        if (!inside) continue;
                        float2 pixel(x + .5f, y + .5f); size_t at = size_t(y) * W + x; float a = g.opacity * inside / 16;
                        image[at] = mix(image[at], figureColour(ink, figureInks.data(), u.origin + pixel * u.pixel, lightAt(pixel), rim, sky), a); clean[at] = mix(clean[at], .75f, a);
                    }
                }
            };
            bool drawn = false;
            for (int b = 0; b < batchCount; b++) {
                if (batches[b * 4 + 3] && !drawn) { drawFigures(); drawn = true; }
                auto found = sets.find(batches[b * 4]); if (found == sets.end()) continue; PartSet &set = found->second;
                for (int i = batches[b * 4 + 1], stop = i + batches[b * 4 + 2]; i < stop; i++) {
                    const PartInstance &part = parts[i]; if (part.opacity <= 0) continue;
                    float size = glm::length(float2(part.axes.x, part.axes.y)) * part.box.z * tilePixels, tall = glm::length(float2(part.axes.z, part.axes.w)) * part.box.w * tilePixels;
                    const auto &whole = set.pages[0]; const PartPiece &piece = set.pieces[part.pieces >> pieceCountBits];
                    int l = level(std::min(piece.page.z / piece.corner.z * whole.w / std::max(size, .01f), piece.page.w / piece.corner.w * whole.h / std::max(tall, .01f)));
                    for (uint v = 0; v + 2 < partVertices; v++) {
                        float2 c[3], q[3], p[3]; for (int k = 0; k < 3; k++) { auto corner = partCorner(v + k, part, set.pieces.data()); c[k] = corner.onPart; q[k] = corner.onPage; p[k] = (partPlace(c[k], part) - u.origin) * tilePixels; }
                        float2 e = p[1] - p[0], g = p[2] - p[0]; float area = e.x * g.y - e.y * g.x; if (abs(area) < 1e-5f) continue;
                        float2 ce = c[1] - c[0], cg = c[2] - c[0], across = (ce * g.y - cg * e.y) / area, down = (cg * e.x - ce * g.x) / area; Box b = box(p);
                        for (int y = b.y0; y <= b.y1; y++) for (int x = b.x0; x <= b.x1; x++) {
                            float2 pixel(x + .5f, y + .5f), d = pixel - p[0]; float s = (d.x * g.y - d.y * g.x) / area, t = (e.x * d.y - e.y * d.x) / area;
                            if (s < 0 || t <= 0 || s + t > 1) continue;
                            float4 ink = printedPart(c[0] + ce * s + cg * t, q[0] + (q[1] - q[0]) * s + (q[2] - q[0]) * t, across, down, u.origin + pixel * u.pixel, lightAt(pixel), part, set.inks.data(), sky, time, set.pages[l], set.glows[l], set.flow);
                            float3 &under = image[size_t(y) * W + x]; under = under * (1 - ink.w) + float3(ink.x, ink.y, ink.z);
                        }
                    }
                }
            }
            if (!drawn) drawFigures();
            for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) {
                float2 pixel(x + .5f, y + .5f), p = u.origin + pixel * u.pixel; float4 w = water(p, lightAt(pixel), u, map, noise); float3 c = image[size_t(y) * W + x]; c = c * (1 - w.w) + float3(w.x, w.y, w.z);
                c = mix(wear(c, clean[size_t(y) * W + x], p, pixel / scale, float2(W, H) / scale, u, noise), paper, veil);
                for (int k = 0; k < 3; k++) out[(size_t(y) * W + x) * 3 + k] = (unsigned char)(std::clamp(c[k], 0.f, 1.f) * 255 + .5f);
            }
            std::unique_lock<std::mutex> lock(writing); turn.wait(lock, [&] { return written == mine; });
            fwrite(out.data(), 1, out.size(), stdout); written++; if (written % 60 == 0) fprintf(stderr, "%d frames\n", written); turn.notify_all();
        }
    };
    vector<std::thread> pool; for (unsigned i = 0; i < std::thread::hardware_concurrency(); i++) pool.emplace_back(work);
    for (auto &t : pool) t.join();
}
