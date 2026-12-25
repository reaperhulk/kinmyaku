// Draws one still of the game's print look. preview.py prepares its input and builds it.
#include "metal_shim.h"
#include "../../App/Kinmyaku/Print.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>
#include <atomic>

template <class T> void get(FILE *f, T *into, size_t count = 1) { if (fread((void *)into, sizeof(T), count, f) != count) { fputs("short input\n", stderr); exit(1); } }

int main(int argc, char **argv) {
    if (argc != 5) { fputs("usage: preview INPUT OUTPUT.ppm WIDTH HEIGHT\n", stderr); return 2; }
    int W = atoi(argv[3]), H = atoi(argv[4]);
    FILE *f = fopen(argv[1], "rb"); if (!f) return 1;
    int mw, mh, materialCount, lampCount; float origin[2], tilePixels, scale, time;
    get(f, &mw); get(f, &mh); get(f, &materialCount); get(f, &lampCount); get(f, origin, 2); get(f, &tilePixels); get(f, &scale); get(f, &time);
    texture2d<uint> map; map.w = mw; map.h = mh; map.pixels->resize(mw * mh);
    vector<unsigned char> bytes(mw * mh * 4); get(f, bytes.data(), bytes.size());
    for (int i = 0; i < mw * mh; i++) map.pixels[i] = uint4(bytes[i * 4], bytes[i * 4 + 1], bytes[i * 4 + 2], bytes[i * 4 + 3]);
    vector<Lamp> lamps(maxLamps); for (int i = 0; i < lampCount; i++) get(f, (float *)&lamps[i], 6);
    vector<MaterialInks> inks(materialCount); for (auto &m : inks) get(f, (float *)&m, 36);
    auto load = [&](texture2d<float> &t) { get(f, &t.w); get(f, &t.h); t.pixels->resize(size_t(t.w) * t.h * 4); get(f, t.pixels->data(), t.pixels->size()); };
    texture2d<float> noise; load(noise);
    texture2d_array<float> textures; textures.layers->resize(materialCount); for (auto &t : *textures.layers) load(t);

    PrintUniforms u{}; u.origin = float2(origin[0], origin[1]); u.camera = u.origin + float2(W, H) * .5f / tilePixels;
    u.mapSize = float2(mw, mh); u.pixel = 1 / tilePixels; u.point = scale / tilePixels; u.time = time; u.skyHeight = 8; u.lampCount = lampCount;
    const int small = 4; int lw = W / small + 1, lh = H / small + 1; vector<float4> light(size_t(lw) * lh);
    vector<unsigned char> out(size_t(W) * H * 3);
    auto rows = [&](int n, auto body) {
        std::atomic<int> next{0}; vector<std::thread> pool;
        for (unsigned i = 0; i < std::thread::hardware_concurrency(); i++) pool.emplace_back([&] { for (int y; (y = next++) < n;) body(y); });
        for (auto &t : pool) t.join();
    };
    rows(lh, [&](int y) { for (int x = 0; x < lw; x++) light[size_t(y) * lw + x] = lightLevels(u.origin + float2((x + .5f) * small, (y + .5f) * small) * u.pixel, u, lamps.data(), map); });
    rows(H, [&](int y) { for (int x = 0; x < W; x++) {
        float2 pixel(x + .5f, y + .5f), p = u.origin + pixel * u.pixel;
        float lx = std::clamp(pixel.x / small - .5f, 0.f, lw - 1.001f), ly = std::clamp(pixel.y / small - .5f, 0.f, lh - 1.001f); int ix = int(lx), iy = int(ly);
        auto at = [&](int a, int b) { return light[size_t(iy + b) * lw + ix + a]; };
        float4 l = mix(mix(at(0, 0), at(1, 0), lx - ix), mix(at(0, 1), at(1, 1), lx - ix), ly - iy);
        float3 c = mountain(p, l, u, inks.data(), map, textures, noise);
        c = wear(c, 0, p, pixel / scale, float2(W, H) / scale, u, noise);
        for (int k = 0; k < 3; k++) out[(size_t(y) * W + x) * 3 + k] = (unsigned char)(std::clamp(c[k], 0.f, 1.f) * 255 + .5f);
    } });
    FILE *o = fopen(argv[2], "wb"); fprintf(o, "P6 %d %d 255\n", W, H); fwrite(out.data(), 1, out.size(), o); fclose(o);
}
