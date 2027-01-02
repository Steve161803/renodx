/* SPDX-License-Identifier: MIT */

#pragma once

#include <d3d9.h>
#include <d3d11.h>
#include <windows.h>
#include <wrl/client.h>

#include <algorithm>
#include <cassert>
#include <cstdint>
#include <exception>
#include <memory>
#include <stdexcept>
#include <utility>
#include <include/reshade.hpp>

#include "../../utils/gpu_fence.hpp"

namespace renodx::games::childoflight::dxvk_sync {

// ID3D9VkInteropDevice prefix used by DXVK's D3D9 runtime.
struct __declspec(uuid("2eaa4b89-0107-4bdb-87f7-0f541c493ce0")) InteropDevice : IUnknown {
  virtual void STDMETHODCALLTYPE GetVulkanHandles(void**, void**, void**) = 0;
  virtual void STDMETHODCALLTYPE GetSubmissionQueue(void**, uint32_t*, uint32_t*) = 0;
  virtual void STDMETHODCALLTYPE TransitionTextureLayout(IUnknown*, const void*, uint32_t, uint32_t) = 0;
  virtual void STDMETHODCALLTYPE FlushRenderingCommands() = 0;
  virtual void STDMETHODCALLTYPE LockSubmissionQueue() = 0;
  virtual void STDMETHODCALLTYPE ReleaseSubmissionQueue() = 0;
};

namespace internal {

// Vulkan Win32 ABI subset. Load functions from the device DXVK created so the
// add-on can use timeline semaphores without linking Vulkan or requiring its SDK.
constexpr uint32_t SEMAPHORE_CREATE_INFO = 9;
constexpr uint32_t SUBMIT_INFO = 4;
constexpr uint32_t TIMELINE_SEMAPHORE_TYPE = 1;
constexpr uint32_t SEMAPHORE_TYPE_CREATE_INFO = 1000207002;
constexpr uint32_t TIMELINE_SEMAPHORE_SUBMIT_INFO = 1000207003;
constexpr uint32_t IMPORT_SEMAPHORE_WIN32_HANDLE_INFO = 1000078000;
constexpr uint32_t DIRECT3D_FENCE_HANDLE_TYPE = 8;
constexpr uint32_t ALL_COMMANDS_STAGE = 0x10000;

struct SemaphoreTypeCreateInfo {
  uint32_t type;
  const void* next;
  uint32_t semaphore_type;
  uint64_t initial_value;
};
struct SemaphoreCreateInfo {
  uint32_t type;
  const void* next;
  uint32_t flags;
};
struct SemaphoreImportInfo {
  uint32_t type;
  const void* next;
  uint64_t semaphore;
  uint32_t flags;
  uint32_t handle_type;
  HANDLE handle;
  LPCWSTR name;
};
struct TimelineSubmitInfo {
  uint32_t type;
  const void* next;
  uint32_t wait_count;
  const uint64_t* wait_values;
  uint32_t signal_count;
  const uint64_t* signal_values;
};
struct SubmitInfo {
  uint32_t type;
  const void* next;
  uint32_t wait_count;
  const uint64_t* wait_semaphores;
  const uint32_t* wait_stages;
  uint32_t command_buffer_count;
  const void* command_buffers;
  uint32_t signal_count;
  const uint64_t* signal_semaphores;
};

}  // namespace internal

class Timeline {
 public:
  Timeline(InteropDevice* host_device, reshade::api::device* proxy_device)
      : host(host_device), proxy(proxy_device) {}
  Timeline(const Timeline&) = delete;
  Timeline& operator=(const Timeline&) = delete;

  ~Timeline() {
    if (last_signal != 0 && !proxy->wait(fence, last_signal)) {
      reshade::log::message(reshade::log::level::error, "DXVK proxy: could not retire timeline signal");
      std::terminate();
    }
    if (wait_pending) {
      host->LockSubmissionQueue();
      const auto result = wait_idle(queue);
      host->ReleaseSubmissionQueue();
      // VK_ERROR_DEVICE_LOST also permits destruction of the semaphore.
      if (result != 0 && result != -4) {
        reshade::log::message(reshade::log::level::error, "DXVK proxy: could not retire Vulkan submissions");
        std::terminate();
      }
    }
    if (semaphore != 0) destroy(device, semaphore, nullptr);
    if (fence.handle != 0) proxy->destroy_fence(fence);
  }

  bool Initialize() {
    using namespace internal;
    const auto module = GetModuleHandleW(L"vulkan-1.dll");
    if (module == nullptr) return false;
    const auto get_proc = reinterpret_cast<FARPROC(WINAPI*)(void*, const char*)>(GetProcAddress(module, "vkGetDeviceProcAddr"));
    host->GetVulkanHandles(nullptr, nullptr, &device);
    host->GetSubmissionQueue(&queue, nullptr, nullptr);
    if (get_proc == nullptr || device == nullptr || queue == nullptr) return false;
    const auto create = reinterpret_cast<int(WINAPI*)(void*, const SemaphoreCreateInfo*, const void*, uint64_t*)>(get_proc(device, "vkCreateSemaphore"));
    const auto import = reinterpret_cast<int(WINAPI*)(void*, const SemaphoreImportInfo*)>(get_proc(device, "vkImportSemaphoreWin32HandleKHR"));
    destroy = reinterpret_cast<decltype(destroy)>(get_proc(device, "vkDestroySemaphore"));
    submit = reinterpret_cast<decltype(submit)>(get_proc(device, "vkQueueSubmit"));
    wait_idle = reinterpret_cast<decltype(wait_idle)>(get_proc(device, "vkQueueWaitIdle"));
    if (create == nullptr || import == nullptr || destroy == nullptr || submit == nullptr || wait_idle == nullptr) return false;

    void* handle = nullptr;
    constexpr auto flags = static_cast<reshade::api::fence_flags>(
        static_cast<uint32_t>(reshade::api::fence_flags::shared) | static_cast<uint32_t>(reshade::api::fence_flags::shared_nt_handle));
    if (!proxy->create_fence(0, flags, &fence, &handle) || handle == nullptr) return false;
    const SemaphoreTypeCreateInfo timeline{SEMAPHORE_TYPE_CREATE_INFO, nullptr, TIMELINE_SEMAPHORE_TYPE, 0};
    const SemaphoreCreateInfo create_info{SEMAPHORE_CREATE_INFO, &timeline, 0};
    uint64_t created = 0;
    bool imported = false;
    if (create(device, &create_info, nullptr, &created) == 0) {
      semaphore = created;
      const SemaphoreImportInfo import_info{IMPORT_SEMAPHORE_WIN32_HANDLE_INFO, nullptr, semaphore, 0, DIRECT3D_FENCE_HANDLE_TYPE, handle, nullptr};
      imported = import(device, &import_info) == 0;
    }
    CloseHandle(handle);
    return imported;
  }

  bool Enqueue(uint64_t value, bool wait) {
    using namespace internal;
    const TimelineSubmitInfo values{TIMELINE_SEMAPHORE_SUBMIT_INFO, nullptr,
                                   wait ? 1u : 0u, wait ? &value : nullptr,
                                   wait ? 0u : 1u, wait ? nullptr : &value};
    const SubmitInfo info{SUBMIT_INFO, &values, wait ? 1u : 0u, wait ? &semaphore : nullptr,
                          wait ? &ALL_COMMANDS_STAGE : nullptr, 0, nullptr,
                          wait ? 0u : 1u, wait ? nullptr : &semaphore};
    host->FlushRenderingCommands();
    host->LockSubmissionQueue();
    const auto result = submit(queue, 1, &info, 0);
    host->ReleaseSubmissionQueue();
    // A failed submit can follow a successful flush of the D3D9 copy.
    wait_pending = wait || result != 0;
    if (result == 0 && !wait) last_signal = value;
    return result == 0;
  }

  bool IsComplete(uint64_t value) const { return proxy->get_completed_fence_value(fence) >= value; }

  bool SignalProxy(reshade::api::command_queue* proxy_queue, uint64_t value) {
    if (!proxy_queue->signal(fence, value)) return false;
    last_signal = value;
    return true;
  }

  reshade::api::fence fence = {0u};

 private:
  Microsoft::WRL::ComPtr<InteropDevice> host;
  reshade::api::device* proxy;
  void* device = nullptr;
  void* queue = nullptr;
  uint64_t semaphore = 0;
  uint64_t last_signal = 0;
  bool wait_pending = false;
  int(WINAPI* submit)(void*, uint32_t, const internal::SubmitInfo*, uint64_t) = nullptr;
  int(WINAPI* wait_idle)(void*) = nullptr;
  void(WINAPI* destroy)(void*, uint64_t, const void*) = nullptr;
};

class OutputSync final {
 public:
  explicit OutputSync(std::unique_ptr<Timeline> timeline)
      : timeline(std::move(timeline)) {}

  OutputSync(Microsoft::WRL::ComPtr<IDirect3DQuery9> host_query, reshade::api::device* proxy_device)
      : host_query(std::move(host_query)), proxy(std::make_unique<utils::gpu_fence::Fence>(proxy_device)) {}

  bool IsHostComplete(uint64_t value) const {
    if (timeline != nullptr) return timeline->IsComplete(value);
    return !host_query_pending || host_query->GetData(nullptr, 0, D3DGETDATA_FLUSH) == S_OK;
  }

  bool IsProxyComplete(uint64_t value) const {
    if (timeline != nullptr) return timeline->IsComplete(value);
    return proxy->IsComplete(value);
  }

  bool WaitForProxy(uint64_t value) const {
    if (value == utils::gpu_fence::NO_SIGNAL) return true;
    if (timeline == nullptr) return proxy->WaitForCompletion(value);
    if (timeline->Enqueue(value, true)) return true;
    reshade::log::message(reshade::log::level::error, "utils::device_proxy: DXVK Vulkan queue wait failed");
    return false;
  }

  uint64_t SignalHost() {
    if (timeline != nullptr) {
      const auto value = proxy_value + 1u;
      if (timeline->Enqueue(value, false)) {
        host_value = value;
        return value;
      }
      reshade::log::message(reshade::log::level::error, "utils::device_proxy: DXVK GPU write signal failed");
      return utils::gpu_fence::NO_SIGNAL;
    }

    if (FAILED(host_query->Issue(D3DISSUE_END))) {
      reshade::log::message(reshade::log::level::error, "utils::device_proxy: failed to issue DXVK event query");
      return utils::gpu_fence::NO_SIGNAL;
    }
    host_query_pending = true;
    const auto start = GetTickCount64();
    HRESULT status;
    while ((status = host_query->GetData(nullptr, 0, D3DGETDATA_FLUSH)) == S_FALSE
           && GetTickCount64() - start < 2000u) {
      Sleep(1);
    }
    if (status == S_OK) {
      host_query_pending = false;
      return ++host_value;
    }
    reshade::log::message(reshade::log::level::error, "utils::device_proxy: DXVK event query did not complete");
    return utils::gpu_fence::NO_SIGNAL;
  }

  bool WaitForHost(reshade::api::command_queue* proxy_queue, uint64_t value) const {
    if (timeline == nullptr || proxy_queue->wait(timeline->fence, value)) return true;
    reshade::log::message(reshade::log::level::error, "utils::device_proxy: DXVK GPU write wait failed");
    return false;
  }

  uint64_t SignalProxy(reshade::api::command_queue* proxy_queue) {
    if (timeline != nullptr) {
      const auto value = (std::max)(host_value, proxy_value) + 1u;
      if (!timeline->SignalProxy(proxy_queue, value)) {
        reshade::log::message(reshade::log::level::error, "utils::device_proxy: DXVK GPU read handoff failed");
        return utils::gpu_fence::NO_SIGNAL;
      }
      proxy_value = value;
    } else {
      const auto completion = utils::gpu_fence::QueueSignal(proxy_queue, proxy.get());
      if (completion == utils::gpu_fence::NO_SIGNAL) {
        reshade::log::message(reshade::log::level::error, "utils::device_proxy::ProxyGPUFencePair proxy GPU signal failed");
        assert(false && "Proxy GPU signal failed");
        return utils::gpu_fence::NO_SIGNAL;
      }
      proxy_value = completion;
    }
    if (proxy_queue->get_device()->get_api() == reshade::api::device_api::d3d11) {
      // Submit the signal before the next DXVK frame waits for it.
      reinterpret_cast<ID3D11DeviceContext*>(proxy_queue->get_native())->Flush();
    }
    return proxy_value;
  }

 private:
  std::unique_ptr<Timeline> timeline;
  Microsoft::WRL::ComPtr<IDirect3DQuery9> host_query;
  std::unique_ptr<utils::gpu_fence::Fence> proxy;
  bool host_query_pending = false;
  uint64_t host_value = utils::gpu_fence::NO_SIGNAL;
  uint64_t proxy_value = utils::gpu_fence::NO_SIGNAL;
};

inline std::shared_ptr<OutputSync> CreateOutputSync(
    InteropDevice* interop, IDirect3DDevice9* host_device, reshade::api::device* proxy_device) {
  auto timeline = std::make_unique<Timeline>(interop, proxy_device);
  if (timeline->Initialize()) {
    auto sync = std::make_shared<OutputSync>(std::move(timeline));
    reshade::log::message(reshade::log::level::info, "utils::device_proxy: using DXVK GPU timeline synchronization");
    return sync;
  }

  Microsoft::WRL::ComPtr<IDirect3DQuery9> host_query;
  if (FAILED(host_device->CreateQuery(D3DQUERYTYPE_EVENT, &host_query)) || host_query == nullptr) {
    throw std::runtime_error("DXVK proxy synchronization requires a D3D9 event query");
  }
  auto sync = std::make_shared<OutputSync>(std::move(host_query), proxy_device);
  reshade::log::message(reshade::log::level::info, "utils::device_proxy: using DXVK event-query synchronization");
  return sync;
}

}  // namespace renodx::games::childoflight::dxvk_sync
