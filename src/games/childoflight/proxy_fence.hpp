/* SPDX-License-Identifier: MIT */

#pragma once

#include "./dxvk_sync.hpp"

namespace renodx::utils::childoflight_proxy_fence {

namespace dxvk_sync = games::childoflight::dxvk_sync;
using gpu_fence::NO_SIGNAL;
using gpu_fence::Use;

struct Fence {
  explicit Fence(reshade::api::device* device) : device(device) {
    if (device->get_api() == reshade::api::device_api::d3d9) {
      auto* candidate = reinterpret_cast<IDirect3DDevice9*>(static_cast<uintptr_t>(device->get_native()));
      if (candidate != nullptr && SUCCEEDED(candidate->QueryInterface(IID_PPV_ARGS(&dxvk_host)))) {
        d3d9_host = candidate;
        return;
      }
    }
    native = std::make_unique<gpu_fence::Fence>(device);
  }

  bool IsComplete(uint64_t value) const {
    if (handoff == nullptr) return native != nullptr && native->IsComplete(value);
    if (dxvk_host != nullptr) return handoff->IsHostComplete(value);
    return handoff->IsProxyComplete(value);
  }

  bool WaitForCompletion(uint64_t value) const {
    // The proxy waits on the CPU only for its native recording fences here.
    return handoff == nullptr && native != nullptr && native->WaitForCompletion(value);
  }

  reshade::api::device* device;
  std::unique_ptr<gpu_fence::Fence> native;
  Microsoft::WRL::ComPtr<dxvk_sync::InteropDevice> dxvk_host;
  IDirect3DDevice9* d3d9_host = nullptr;
  std::shared_ptr<dxvk_sync::OutputSync> handoff;
};

struct PendingPair {
  reshade::api::device* host = nullptr;
  reshade::api::device* proxy = nullptr;
  std::weak_ptr<dxvk_sync::OutputSync> handoff;
};

// The proxy opens both fence directions in sequence on the presenting thread.
// Match those initial waits by device so recording fences stay native.
static thread_local PendingPair pending_pair;

inline bool QueueWait(reshade::api::command_queue* destination, Fence* fence, uint64_t value) {
  auto* device = destination->get_device();
  if (fence->dxvk_host != nullptr) {
    if (value == NO_SIGNAL) {
      fence->handoff = dxvk_sync::CreateOutputSync(fence->dxvk_host.Get(), fence->d3d9_host, device);
      pending_pair = {.host = fence->device, .proxy = device, .handoff = fence->handoff};
      return true;
    }
    return fence->handoff->WaitForHost(destination, value);
  }
  if (value == NO_SIGNAL && pending_pair.host == device && pending_pair.proxy == fence->device) {
    fence->handoff = pending_pair.handoff.lock();
    pending_pair = {};
    return fence->handoff != nullptr;
  }
  if (fence->handoff != nullptr) return fence->handoff->WaitForProxy(value);
  return gpu_fence::QueueWait(destination, fence->native.get(), value);
}

inline uint64_t QueueSignal(reshade::api::command_queue* source, Fence* fence) {
  if (fence->handoff != nullptr) {
    if (fence->dxvk_host != nullptr) return fence->handoff->SignalHost();
    return fence->handoff->SignalProxy(source);
  }
  return gpu_fence::QueueSignal(source, fence->native.get());
}

inline bool QueueWait(ID3D12CommandQueue* destination, Fence* fence, uint64_t value) {
  return fence->handoff == nullptr && fence->native != nullptr
         && gpu_fence::QueueWait(destination, fence->native.get(), value);
}

inline uint64_t QueueSignal(ID3D12CommandQueue* source, Fence* fence) {
  if (fence->handoff != nullptr || fence->native == nullptr) return NO_SIGNAL;
  return gpu_fence::QueueSignal(source, fence->native.get());
}

}  // namespace renodx::utils::childoflight_proxy_fence

// Only this add-on's copy of the proxy uses the local fence adapter.
#define gpu_fence childoflight_proxy_fence
#include "../../utils/device_proxy.hpp"
#undef gpu_fence
