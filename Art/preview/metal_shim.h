// Just enough of Metal's shading language, on top of GLM, to run Print.h on the processor.
#pragma once
#define GLM_FORCE_SWIZZLE
#include <glm/glm.hpp>
#include <algorithm>
#include <cmath>
#include <memory>
#include <vector>
#define xy xy()
#define xyz xyz()
#define zw zw()
using std::vector;
/// Pixels are shared, because shaders pass textures by value.
template <class T> struct Shared : std::shared_ptr<vector<T>> { Shared() : std::shared_ptr<vector<T>>(std::make_shared<vector<T>>()) {} T &operator[](size_t i) const { return (**this)[i]; } };
using uint = unsigned;
using float2 = glm::vec2; using float3 = glm::vec3; using float4 = glm::vec4;
using uint2 = glm::uvec2; using uint4 = glm::uvec4;
#define constant const

#define EACH(T) \
    inline T mix(T a, T b, float t) { return a + (b - a) * t; } \
    inline T saturate(T v) { return glm::clamp(v, 0.f, 1.f); } \
    inline T fract(T v) { return glm::fract(v); } \
    inline T floor(T v) { return glm::floor(v); } \
    inline T sign(T v) { return glm::sign(v); } \
    inline T min(T a, T b) { return glm::min(a, b); } \
    inline T max(T a, T b) { return glm::max(a, b); } \
    inline T clamp(T v, T a, T b) { return glm::clamp(v, a, b); }
EACH(float2) EACH(float3) EACH(float4)
inline float mix(float a, float b, float t) { return a + (b - a) * t; }
inline float saturate(float v) { return std::clamp(v, 0.f, 1.f); }
inline float fract(float v) { return v - std::floor(v); }
inline float abs(float v) { return std::fabs(v); }
inline float abs(double v) { return float(std::fabs(v)); }
inline float min(float a, float b) { return std::min(a, b); }
inline float max(float a, float b) { return std::max(a, b); }
inline float dot(float2 a, float2 b) { return glm::dot(a, b); }
inline float dot(float3 a, float3 b) { return glm::dot(a, b); }
inline float length(float2 v) { return glm::length(v); }
inline float smoothstep(float a, float b, float v) { return glm::smoothstep(a, b, v); }
inline float2 operator-(float2 a, double b) { return a - float(b); }
inline float2 operator+(float2 a, double b) { return a + float(b); }
inline float2 operator*(float2 a, double b) { return a * float(b); }
inline float2 operator/(float2 a, double b) { return a / float(b); }
inline float2 operator+(float2 a, int b) { return a + float(b); }
inline float2 operator-(float2 a, int b) { return a - float(b); }
inline float2 operator/(float2 a, int b) { return a / float(b); }
inline float3 operator-(float3 a, double b) { return a - float(b); }
inline float3 operator+(float3 a, double b) { return a + float(b); }
inline float3 operator*(float3 a, double b) { return a * float(b); }
inline float3 operator/(float3 a, double b) { return a / float(b); }
inline float3 operator-(float a, float3 b) { return float3(a) - b; }

enum class address { repeat, clamp_to_edge };
enum class filter { linear };
enum class mip_filter { linear };
struct sampler {
    address a;
    constexpr sampler(address a, filter, mip_filter = mip_filter::linear) : a(a) {}
};

/// Linear filtering of 8-bit pixels. There are no smaller copies, so previews are drawn at full size.
template <class T> struct texture2d;
template <> struct texture2d<float> {
    int w = 0, h = 0; Shared<unsigned char> pixels; Shared<float4> wide;   // one or the other
    float4 at(int x, int y) const { if (!wide->empty()) return wide[size_t(y) * w + x]; const unsigned char *p = &pixels[(size_t(y) * w + x) * 4]; return float4(p[0], p[1], p[2], p[3]) / 255.f; }
    float4 sample(sampler s, float2 uv) const {
        float x = uv.x * w - .5f, y = uv.y * h - .5f; int ix = int(std::floor(x)), iy = int(std::floor(y)); float fx = x - ix, fy = y - iy;
        auto fix = [&](int v, int n) { return s.a == address::repeat ? ((v % n) + n) % n : std::clamp(v, 0, n - 1); };
        int x0 = fix(ix, w), x1 = fix(ix + 1, w), y0 = fix(iy, h), y1 = fix(iy + 1, h);
        return mix(mix(at(x0, y0), at(x1, y0), fx), mix(at(x0, y1), at(x1, y1), fx), fy);
    }
};
template <class T> struct texture2d_array;
template <> struct texture2d_array<float> {
    Shared<texture2d<float>> layers;
    float4 sample(sampler s, float2 uv, uint layer) const { return layers[layer].sample(s, uv); }
};
template <> struct texture2d<uint> {
    int w = 0, h = 0; Shared<uint4> pixels;
    uint4 read(uint2 p) const { return pixels[p.y * w + p.x]; }
};
