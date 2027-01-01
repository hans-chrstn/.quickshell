#include "FramePacket.h"
#include <algorithm>
#include <cerrno>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <mutex>
#include <sys/socket.h>
#include <sys/un.h>
#include <time.h>
#include <unistd.h>
#include <unordered_map>
#include <vulkan/vk_layer.h>
#include <vulkan/vulkan.h>

namespace {
struct InstanceDispatch {
    VkInstance instance;
    PFN_vkGetInstanceProcAddr getInstanceProcAddr;
    PFN_vkDestroyInstance destroyInstance;
};

struct DeviceDispatch {
    PFN_vkGetDeviceProcAddr getDeviceProcAddr;
    PFN_vkDestroyDevice destroyDevice;
    PFN_vkQueuePresentKHR queuePresent;
};

struct SampleWindow {
    std::uint64_t startedNs = 0;
    std::uint64_t previousNs = 0;
    std::uint32_t count = 0;
    std::uint32_t longestIntervalUs = 0;
};

std::mutex dispatchMutex;
std::unordered_map<void *, InstanceDispatch> instances;
std::unordered_map<void *, DeviceDispatch> devices;
std::mutex sampleMutex;
SampleWindow samples;

template <typename T> void *dispatchKey(T handle) {
    return handle ? *reinterpret_cast<void **>(handle) : nullptr;
}

std::uint64_t monotonicNs() {
    timespec now{};
    clock_gettime(CLOCK_MONOTONIC, &now);
    return static_cast<std::uint64_t>(now.tv_sec) * 1000000000ULL + now.tv_nsec;
}

void sendPacket(const FrameMetrics::Packet &packet) {
    const char *path = std::getenv("QS_FRAME_METRICS_SOCKET");
    char fallback[sizeof(sockaddr_un::sun_path)]{};
    if (!path || !*path) {
        const char *runtime = std::getenv("XDG_RUNTIME_DIR");
        if (!runtime || !*runtime)
            return;
        const int length = std::snprintf(fallback, sizeof(fallback), "%s/inspire-frame-metrics.sock", runtime);
        if (length < 0 || length >= static_cast<int>(sizeof(fallback)))
            return;
        path = fallback;
    }
    const std::size_t length = std::strlen(path);
    if (length == 0 || length >= sizeof(sockaddr_un::sun_path))
        return;
    const int fd = socket(AF_UNIX, SOCK_DGRAM | SOCK_NONBLOCK | SOCK_CLOEXEC, 0);
    if (fd < 0)
        return;
    sockaddr_un address{};
    address.sun_family = AF_UNIX;
    std::memcpy(address.sun_path, path, length + 1);
    sendto(fd, &packet, sizeof(packet), MSG_DONTWAIT | MSG_NOSIGNAL, reinterpret_cast<const sockaddr *>(&address),
           sizeof(address));
    close(fd);
}

void recordPresent() {
    const std::uint64_t now = monotonicNs();
    FrameMetrics::Packet packet{};
    bool publish = false;
    {
        std::lock_guard lock(sampleMutex);
        if (samples.startedNs == 0 || now - samples.previousNs > 1000000000ULL) {
            samples = {now, now, 0, 0};
            return;
        }
        const std::uint64_t delta = now - samples.previousNs;
        samples.previousNs = now;
        samples.count += 1;
        samples.longestIntervalUs = std::max(
            samples.longestIntervalUs, static_cast<std::uint32_t>(std::min<std::uint64_t>(delta / 1000, 1000000)));
        if (now - samples.startedNs >= 500000000ULL) {
            packet = {FrameMetrics::magic,
                      FrameMetrics::version,
                      sizeof(FrameMetrics::Packet),
                      static_cast<std::uint32_t>(getpid()),
                      0,
                      now,
                      now - samples.startedNs,
                      samples.count,
                      samples.longestIntervalUs};
            samples = {now, now, 0, 0};
            publish = true;
        }
    }
    if (publish)
        sendPacket(packet);
}

template <typename Chain> Chain *linkInfo(const void *next, VkStructureType type) {
    auto *node = const_cast<Chain *>(reinterpret_cast<const Chain *>(next));
    while (node) {
        if (node->sType == type && node->function == VK_LAYER_LINK_INFO)
            return node;
        node = const_cast<Chain *>(reinterpret_cast<const Chain *>(node->pNext));
    }
    return nullptr;
}
}

extern "C" {
VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vkGetInstanceProcAddr(VkInstance instance, const char *name);
VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vkGetDeviceProcAddr(VkDevice device, const char *name);

VKAPI_ATTR VkResult VKAPI_CALL vkCreateInstance(const VkInstanceCreateInfo *createInfo,
                                                const VkAllocationCallbacks *allocator, VkInstance *instance) {
    auto *link = linkInfo<VkLayerInstanceCreateInfo>(createInfo->pNext, VK_STRUCTURE_TYPE_LOADER_INSTANCE_CREATE_INFO);
    if (!link || !link->u.pLayerInfo)
        return VK_ERROR_INITIALIZATION_FAILED;
    const auto nextGet = link->u.pLayerInfo->pfnNextGetInstanceProcAddr;
    const auto nextCreate = reinterpret_cast<PFN_vkCreateInstance>(nextGet(VK_NULL_HANDLE, "vkCreateInstance"));
    if (!nextCreate)
        return VK_ERROR_INITIALIZATION_FAILED;
    link->u.pLayerInfo = link->u.pLayerInfo->pNext;
    const VkResult result = nextCreate(createInfo, allocator, instance);
    if (result == VK_SUCCESS) {
        const auto nextDestroy = reinterpret_cast<PFN_vkDestroyInstance>(nextGet(*instance, "vkDestroyInstance"));
        std::lock_guard lock(dispatchMutex);
        instances[dispatchKey(*instance)] = {*instance, nextGet, nextDestroy};
    }
    return result;
}

VKAPI_ATTR void VKAPI_CALL vkDestroyInstance(VkInstance instance, const VkAllocationCallbacks *allocator) {
    PFN_vkDestroyInstance next = nullptr;
    {
        std::lock_guard lock(dispatchMutex);
        const auto found = instances.find(dispatchKey(instance));
        if (found != instances.end()) {
            next = found->second.destroyInstance;
            instances.erase(found);
        }
    }
    if (next)
        next(instance, allocator);
}

VKAPI_ATTR VkResult VKAPI_CALL vkCreateDevice(VkPhysicalDevice physicalDevice, const VkDeviceCreateInfo *createInfo,
                                              const VkAllocationCallbacks *allocator, VkDevice *device) {
    auto *link = linkInfo<VkLayerDeviceCreateInfo>(createInfo->pNext, VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO);
    if (!link || !link->u.pLayerInfo)
        return VK_ERROR_INITIALIZATION_FAILED;
    VkInstance instance = VK_NULL_HANDLE;
    {
        std::lock_guard lock(dispatchMutex);
        const auto found = instances.find(dispatchKey(physicalDevice));
        if (found != instances.end())
            instance = found->second.instance;
    }
    if (!instance)
        return VK_ERROR_INITIALIZATION_FAILED;
    const auto nextGetInstance = link->u.pLayerInfo->pfnNextGetInstanceProcAddr;
    const auto nextGetDevice = link->u.pLayerInfo->pfnNextGetDeviceProcAddr;
    const auto nextCreate = reinterpret_cast<PFN_vkCreateDevice>(nextGetInstance(instance, "vkCreateDevice"));
    if (!nextCreate)
        return VK_ERROR_INITIALIZATION_FAILED;
    link->u.pLayerInfo = link->u.pLayerInfo->pNext;
    const VkResult result = nextCreate(physicalDevice, createInfo, allocator, device);
    if (result == VK_SUCCESS) {
        const auto nextDestroy = reinterpret_cast<PFN_vkDestroyDevice>(nextGetDevice(*device, "vkDestroyDevice"));
        const auto nextPresent = reinterpret_cast<PFN_vkQueuePresentKHR>(nextGetDevice(*device, "vkQueuePresentKHR"));
        std::lock_guard lock(dispatchMutex);
        devices[dispatchKey(*device)] = {nextGetDevice, nextDestroy, nextPresent};
    }
    return result;
}

VKAPI_ATTR void VKAPI_CALL vkDestroyDevice(VkDevice device, const VkAllocationCallbacks *allocator) {
    PFN_vkDestroyDevice next = nullptr;
    {
        std::lock_guard lock(dispatchMutex);
        const auto found = devices.find(dispatchKey(device));
        if (found != devices.end()) {
            next = found->second.destroyDevice;
            devices.erase(found);
        }
    }
    if (next)
        next(device, allocator);
}

VKAPI_ATTR VkResult VKAPI_CALL vkQueuePresentKHR(VkQueue queue, const VkPresentInfoKHR *presentInfo) {
    PFN_vkQueuePresentKHR next = nullptr;
    {
        std::lock_guard lock(dispatchMutex);
        const auto found = devices.find(dispatchKey(queue));
        if (found != devices.end())
            next = found->second.queuePresent;
    }
    if (!next)
        return VK_ERROR_INITIALIZATION_FAILED;
    const VkResult result = next(queue, presentInfo);
    if (result == VK_SUCCESS || result == VK_SUBOPTIMAL_KHR)
        recordPresent();
    return result;
}

VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vkGetInstanceProcAddr(VkInstance instance, const char *name) {
    if (!name)
        return nullptr;
    if (std::strcmp(name, "vkGetInstanceProcAddr") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkGetInstanceProcAddr);
    if (std::strcmp(name, "vkGetDeviceProcAddr") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkGetDeviceProcAddr);
    if (std::strcmp(name, "vkCreateInstance") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkCreateInstance);
    if (std::strcmp(name, "vkDestroyInstance") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkDestroyInstance);
    if (std::strcmp(name, "vkCreateDevice") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkCreateDevice);
    if (std::strcmp(name, "vkDestroyDevice") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkDestroyDevice);
    if (std::strcmp(name, "vkQueuePresentKHR") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkQueuePresentKHR);
    if (!instance)
        return nullptr;
    std::lock_guard lock(dispatchMutex);
    const auto found = instances.find(dispatchKey(instance));
    return found == instances.end() ? nullptr : found->second.getInstanceProcAddr(instance, name);
}

VKAPI_ATTR PFN_vkVoidFunction VKAPI_CALL vkGetDeviceProcAddr(VkDevice device, const char *name) {
    if (!name)
        return nullptr;
    if (std::strcmp(name, "vkGetDeviceProcAddr") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkGetDeviceProcAddr);
    if (std::strcmp(name, "vkDestroyDevice") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkDestroyDevice);
    if (std::strcmp(name, "vkQueuePresentKHR") == 0)
        return reinterpret_cast<PFN_vkVoidFunction>(vkQueuePresentKHR);
    if (!device)
        return nullptr;
    std::lock_guard lock(dispatchMutex);
    const auto found = devices.find(dispatchKey(device));
    return found == devices.end() ? nullptr : found->second.getDeviceProcAddr(device, name);
}

VKAPI_ATTR VkResult VKAPI_CALL vkNegotiateLoaderLayerInterfaceVersion(VkNegotiateLayerInterface *interface) {
    if (!interface || interface->sType != LAYER_NEGOTIATE_INTERFACE_STRUCT)
        return VK_ERROR_INITIALIZATION_FAILED;
    interface->loaderLayerInterfaceVersion = std::min(interface->loaderLayerInterfaceVersion, 2U);
    interface->pfnGetInstanceProcAddr = vkGetInstanceProcAddr;
    interface->pfnGetDeviceProcAddr = vkGetDeviceProcAddr;
    interface->pfnGetPhysicalDeviceProcAddr = nullptr;
    return VK_SUCCESS;
}
}
