#pragma once

#include <cstdint>

namespace FrameMetrics {
constexpr std::uint32_t magic = 0x46534e49;
constexpr std::uint16_t version = 1;

struct Packet {
    std::uint32_t magic;
    std::uint16_t version;
    std::uint16_t size;
    std::uint32_t pid;
    std::uint32_t reserved;
    std::uint64_t timestampNs;
    std::uint64_t intervalNs;
    std::uint32_t presentCount;
    std::uint32_t longestIntervalUs;
};

static_assert(sizeof(Packet) == 40);
}
