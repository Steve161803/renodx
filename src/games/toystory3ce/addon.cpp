/*
 * Copyright (C) 2024 Carlos Lopez
 * SPDX-License-Identifier: MIT
 */

#define ImTextureID ImU64

#include <atomic>
#include <cstdint>
#include <mutex>
#include <optional>
#include <shared_mutex>
#include <span>
#include <vector>

#include <deps/imgui/imgui.h>
#include <include/reshade.hpp>

#include <embed/shaders.h>

#include "../../mods/shader.hpp"
#include "../../mods/swapchain.hpp"
#include "../../utils/data.hpp"
#include "../../utils/hash.hpp"
#include "../../utils/mutex.hpp"
#include "../../utils/pipeline.hpp"
#include "../../utils/random.hpp"
#include "../../utils/settings.hpp"
#include "../../utils/shader.hpp"
#include "./shared.h"

namespace {

constexpr uint32_t TONEMAP_CONSTANT_REGISTER = 13;
constexpr uint32_t TONEMAP_CONSTANT_SPACE = 50;
constexpr uint32_t TONEMAP_SHADER = 0x18C4B762;
constexpr uint32_t TONEMAP_DWORDS = sizeof(ShaderInjectData) / sizeof(uint32_t);
static_assert(sizeof(ShaderInjectData) == 16 * sizeof(uint32_t));
constexpr reshade::api::constant_range TONEMAP_CONSTANTS = {
    .dx_register_index = TONEMAP_CONSTANT_REGISTER,
    .dx_register_space = TONEMAP_CONSTANT_SPACE,
    .count = TONEMAP_DWORDS,
    .visibility = reshade::api::shader_stage::pixel,
};

ShaderInjectData shader_injection;

float current_settings_mode = 0;

renodx::utils::data::ParallelFlatHashMap<uint64_t, uint32_t, std::shared_mutex> tonemap_layouts;
thread_local std::vector<reshade::api::pipeline_layout_param> tonemap_layout_params;
thread_local std::optional<uint32_t> pending_tonemap_root_parameter;
std::shared_mutex tonemap_constants_mutex;
ShaderInjectData tonemap_constants;
std::atomic_bool logged_tonemap_bind = false;

bool OnCreateTonemapLayout(
    reshade::api::device* device,
    uint32_t& param_count,
    reshade::api::pipeline_layout_param*& params) {
  using namespace reshade::api;
  pending_tonemap_root_parameter.reset();
  constexpr uint32_t ROOT_DWORD_LIMIT = 64u;
  if (device->get_api() != device_api::d3d12 || params == nullptr || param_count == 0 || param_count > ROOT_DWORD_LIMIT) {
    return false;
  }

  constexpr uint32_t TONEMAP_TEXTURE_REGISTER = 13u;
  bool has_tonemap_texture = false;
  bool has_constant_conflict = false;
  uint64_t root_dwords = 0;
  uint32_t insert_index = param_count;
  const auto inspect_ranges = [&](auto ranges) {
    for (const auto& range : ranges) {
      if ((range.visibility & shader_stage::pixel) != shader_stage::pixel) continue;
      if (range.type == descriptor_type::texture_shader_resource_view
          && range.dx_register_space == 0u && range.dx_register_index <= TONEMAP_TEXTURE_REGISTER
          && TONEMAP_TEXTURE_REGISTER - range.dx_register_index < range.count) {
        has_tonemap_texture = true;
      }
      if (range.type == descriptor_type::constant_buffer
          && range.dx_register_space == TONEMAP_CONSTANT_SPACE
          && range.dx_register_index <= TONEMAP_CONSTANT_REGISTER
          && TONEMAP_CONSTANT_REGISTER - range.dx_register_index < range.count) {
        has_constant_conflict = true;
      }
    }
  };
  for (uint32_t index = 0; index < param_count; ++index) {
    const auto& param = params[index];
    switch (param.type) {
      case pipeline_layout_param_type::descriptor_table:
        ++root_dwords;
        inspect_ranges(std::span(param.descriptor_table.ranges, param.descriptor_table.count));
        break;
      case pipeline_layout_param_type::push_constants:
        root_dwords += param.push_constants.count;
        if (param.push_constants.dx_register_space == TONEMAP_CONSTANT_SPACE
            && param.push_constants.dx_register_index == TONEMAP_CONSTANT_REGISTER
            && (param.push_constants.visibility & shader_stage::pixel) == shader_stage::pixel) return false;
        break;
      case pipeline_layout_param_type::push_descriptors:
        root_dwords += 2u;
        inspect_ranges(std::span(&param.push_descriptors, 1));
        break;
#if RESHADE_API_VERSION >= 20
      case pipeline_layout_param_type::descriptor_table_with_flags:
        ++root_dwords;
        inspect_ranges(std::span(param.descriptor_table_with_flags.ranges, param.descriptor_table_with_flags.count));
        break;
#else
      case pipeline_layout_param_type::push_descriptors_with_static_samplers:
        if (index + 1 != param_count) return false;
        insert_index = index;
        break;
#endif
      default:
        return false;
    }
  }
  if (!has_tonemap_texture || has_constant_conflict || root_dwords + TONEMAP_DWORDS > ROOT_DWORD_LIMIT) return false;

  tonemap_layout_params.assign(params, params + param_count);
  tonemap_layout_params.insert(tonemap_layout_params.begin() + insert_index, TONEMAP_CONSTANTS);
  pending_tonemap_root_parameter = insert_index;
  params = tonemap_layout_params.data();
  ++param_count;
  return true;
}

void OnInitTonemapLayout(
    reshade::api::device* device,
    uint32_t param_count,
    const reshade::api::pipeline_layout_param* params,
    reshade::api::pipeline_layout layout) {
  if (!pending_tonemap_root_parameter.has_value() || device->get_api() != reshade::api::device_api::d3d12
      || layout.handle == 0 || params == nullptr || params != tonemap_layout_params.data()
      || param_count != tonemap_layout_params.size()) return;
  tonemap_layouts.insert_or_assign(layout.handle, *pending_tonemap_root_parameter);
  pending_tonemap_root_parameter.reset();
  reshade::log::message(reshade::log::level::info, "Toy Story 3 added tonemap root constants to a DX12 layout.");
}

void OnDestroyTonemapLayout(reshade::api::device*, reshade::api::pipeline_layout layout) {
  tonemap_layouts.erase(layout.handle);
}

void SnapshotTonemapConstants() {
  ShaderInjectData settings_snapshot;
  {
    const std::shared_lock lock(renodx::utils::mutex::global_mutex);
    settings_snapshot = shader_injection;
  }
  const std::unique_lock lock(tonemap_constants_mutex);
  tonemap_constants = settings_snapshot;
}

bool OnCreateTonemapPipeline(
    reshade::api::device* device,
    reshade::api::pipeline_layout layout,
    uint32_t subobject_count,
    const reshade::api::pipeline_subobject* subobjects) {
  using namespace reshade::api;
  if (device->get_api() != device_api::d3d12 || !tonemap_layouts.contains(layout.handle)) return false;

  for (const auto& subobject : std::span(subobjects, subobject_count)) {
    if (subobject.type != pipeline_subobject_type::pixel_shader) continue;
    auto* shader = static_cast<shader_desc*>(subobject.data);
    if (shader == nullptr || shader->code == nullptr || shader->code_size == 0) continue;
    if (renodx::utils::hash::ComputeCRC32(static_cast<const uint8_t*>(shader->code), shader->code_size) != TONEMAP_SHADER) {
      continue;
    }
    shader->code = __0x18C4B762.data();
    shader->code_size = __0x18C4B762.size();
    shader->entry_point = nullptr;
    reshade::log::message(reshade::log::level::info, "Toy Story 3 replaced tonemap 0x18C4B762 on a compatible DX12 layout.");
    return true;
  }
  return false;
}

void OnBindTonemapLayout(
    reshade::api::command_list* cmd_list,
    reshade::api::shader_stage stages,
    reshade::api::pipeline_layout layout,
    uint32_t first, uint32_t count, const reshade::api::descriptor_table* tables
#if RESHADE_API_VERSION >= 20
    , uint32_t, const uint32_t*
#endif
) {
  using namespace reshade::api;
  if (count != 0 || tables != nullptr || first != 0 || stages != shader_stage::all_graphics || layout.handle == 0) return;
  uint32_t root_parameter;
  if (!tonemap_layouts.if_contains(layout.handle, [&](const auto& entry) {
        const auto& [handle, index] = entry;
        root_parameter = index;
      })) return;

  ShaderInjectData constants;
  {
    const std::shared_lock lock(tonemap_constants_mutex);
    constants = tonemap_constants;
  }
  cmd_list->push_constants(stages, layout, root_parameter, 0, TONEMAP_DWORDS, &constants);
  if (!logged_tonemap_bind.load(std::memory_order_relaxed) && !logged_tonemap_bind.exchange(true, std::memory_order_relaxed)) {
    reshade::log::message(reshade::log::level::info, "Toy Story 3 recorded tonemap constants at root-signature bind.");
  }
}

void OnPresentTonemapConstants(
    reshade::api::command_queue*, reshade::api::swapchain* swapchain,
    const reshade::api::rect*, const reshade::api::rect*, uint32_t, const reshade::api::rect*) {
  if (swapchain->get_device()->get_api() == reshade::api::device_api::d3d12) {
    SnapshotTonemapConstants();
  }
}

renodx::utils::settings::Settings settings = {
    new renodx::utils::settings::Setting{
        .key = "SettingsMode",
        .binding = &current_settings_mode,
        .value_type = renodx::utils::settings::SettingValueType::INTEGER,
        .default_value = 0.f,
        .can_reset = false,
        .label = "Settings Mode",
        .labels = {"Simple", "Advanced"},
        .is_global = true,
    },
    new renodx::utils::settings::Setting{
        .key = "ToneMapType",
        .binding = &shader_injection.tone_map_type,
        .value_type = renodx::utils::settings::SettingValueType::INTEGER,
        .default_value = 1.f,
        .can_reset = true,
        .label = "Tone Mapper",
        .section = "Tone Mapping",
        .tooltip = "Sets the tone mapper type",
        .labels = {"Vanilla", "PsychoV"},
    },
    new renodx::utils::settings::Setting{
        .key = "ToneMapPeakNits",
        .binding = &shader_injection.peak_white_nits,
        .default_value = 1000.f,
        .label = "Peak Brightness",
        .section = "Tone Mapping",
        .tooltip = "Sets the value of peak white in nits",
        .min = 48.f,
        .max = 4000.f,
    },
    new renodx::utils::settings::Setting{
        .key = "ToneMapGameNits",
        .binding = &shader_injection.diffuse_white_nits,
        .default_value = 203.f,
        .label = "Game Brightness",
        .section = "Tone Mapping",
        .tooltip = "Sets the value of 100% white in nits",
        .min = 48.f,
        .max = 500.f,
    },
    new renodx::utils::settings::Setting{
        .key = "ToneMapUINits",
        .binding = &shader_injection.graphics_white_nits,
        .default_value = 203.f,
        .label = "UI Brightness",
        .section = "Tone Mapping",
        .tooltip = "Sets the brightness of UI and HUD elements in nits",
        .min = 48.f,
        .max = 500.f,
    },
    new renodx::utils::settings::Setting{
        .key = "ColorGradeExposure",
        .binding = &shader_injection.tone_map_exposure,
        .default_value = 1.f,
        .label = "Exposure",
        .section = "Color Grading",
        .max = 2.f,
        .format = "%.2f",
        .is_visible = []() { return current_settings_mode == 1; },
    },
    new renodx::utils::settings::Setting{
        .key = "ColorGradeHighlights",
        .binding = &shader_injection.tone_map_highlights,
        .default_value = 50.f,
        .label = "Highlights",
        .section = "Color Grading",
        .max = 100.f,
        .parse = [](float value) { return value * 0.02f; },
        .is_visible = []() { return current_settings_mode == 1; },
    },
    new renodx::utils::settings::Setting{
        .key = "ColorGradeShadows",
        .binding = &shader_injection.tone_map_shadows,
        .default_value = 50.f,
        .label = "Shadows",
        .section = "Color Grading",
        .max = 100.f,
        .parse = [](float value) { return value * 0.02f; },
        .is_visible = []() { return current_settings_mode == 1; },
    },
    new renodx::utils::settings::Setting{
        .key = "ColorGradeContrast",
        .binding = &shader_injection.tone_map_contrast,
        .default_value = 50.f,
        .label = "Contrast",
        .section = "Color Grading",
        .max = 100.f,
        .parse = [](float value) { return value * 0.02f; },
    },
    new renodx::utils::settings::Setting{
        .key = "ColorGradeSaturation",
        .binding = &shader_injection.tone_map_saturation,
        .default_value = 50.f,
        .label = "Saturation",
        .section = "Color Grading",
        .max = 100.f,
        .parse = [](float value) { return value * 0.02f; },
    },
    new renodx::utils::settings::Setting{
        .key = "ColorGradeConeResponse",
        .binding = &shader_injection.tone_map_cone_response,
        .default_value = 50.f,
        .label = "Cone Response",
        .section = "Color Grading",
        .max = 100.f,
        .is_enabled = []() { return shader_injection.tone_map_type > 0; },
        .parse = [](float value) { return value * 0.02f; },
        .is_visible = []() { return current_settings_mode == 1; },
    },
    new renodx::utils::settings::Setting{
      .key = "FxBloom",
      .binding = &shader_injection.custom_bloom,
      .default_value = 50.f,
      .label = "Bloom",
      .section = "Effects",
      .max = 100.f,
      .parse = [](float value) { return value * 0.02f; },
    },
    new renodx::utils::settings::Setting{
        .key = "FxFilmGrain",
        .binding = &shader_injection.custom_film_grain,
        .default_value = 0.f,
        .label = "Perceptual Film Grain",
        .section = "Effects",
        .max = 100.f,
        .parse = [](float value) { return value * 0.01f; },
    },
    new renodx::utils::settings::Setting{
        .key = "GammaCorrection",
        .binding = &shader_injection.gamma_correction,
        .value_type = renodx::utils::settings::SettingValueType::INTEGER,
        .default_value = 1.f,
        .label = "SDR EOTF Emulation",
        .section = "Display Output",
        .tooltip = "Emulates output decoding used on SDR displays.",
        .labels = {"Off", "2.2", "BT.1886"},
        .is_visible = []() { return current_settings_mode == 1; },
    },
    new renodx::utils::settings::Setting{
        .key = "SwapChainCustomColorSpace",
        .binding = &shader_injection.swap_chain_custom_color_space,
        .value_type = renodx::utils::settings::SettingValueType::INTEGER,
        .default_value = 0.f,
        .label = "Custom Color Space",
        .section = "Display Output",
        .tooltip = "Selects output color space"
                   "\nUS Modern for BT.709 D65."
                   "\nJPN Modern for BT.709 D93."
                   "\nUS CRT for BT.601 (NTSC-U)."
                   "\nJPN CRT for BT.601 ARIB-TR-B9 D93 (NTSC-J).",
        .labels = {
            "US Modern",
            "JPN Modern",
            "US CRT",
            "JPN CRT",
        },
        .is_visible = []() { return current_settings_mode == 1; },
    },
    new renodx::utils::settings::Setting{
        .value_type = renodx::utils::settings::SettingValueType::BUTTON,
        .label = "Reset",
        .section = "About",
        .group = "button-line-1",
        .on_change = []() {
          for (auto* setting : settings) {
            if (setting->key.empty()) continue;
            if (!setting->can_reset) continue;
            renodx::utils::settings::UpdateSetting(setting->key, setting->default_value);
          }
        },
    },
    new renodx::utils::settings::Setting{
        .value_type = renodx::utils::settings::SettingValueType::BUTTON,
        .label = "Discord",
        .section = "About",
        .group = "button-line-1",
        .tint = 0x5865F2,
        .on_change = []() {
          renodx::utils::platform::LaunchURL("https://discord.gg/", "F6AUTeWJHM");
        },
    },
    new renodx::utils::settings::Setting{
        .value_type = renodx::utils::settings::SettingValueType::BUTTON,
        .label = "GitHub",
        .section = "About",
        .group = "button-line-1",
        .on_change = []() {
          renodx::utils::platform::LaunchURL("https://github.com/clshortfuse/renodx");
        },
    },
};

void OnPresetOff() {
   renodx::utils::settings::UpdateSetting("ToneMapType", 0.f);
   renodx::utils::settings::UpdateSetting("ToneMapPeakNits", 203.f);
   renodx::utils::settings::UpdateSetting("ToneMapGameNits", 203.f);
   renodx::utils::settings::UpdateSetting("ToneMapUINits", 203.f);
   renodx::utils::settings::UpdateSetting("ColorGradeExposure", 1.f);
   renodx::utils::settings::UpdateSetting("ColorGradeHighlights", 50.f);
   renodx::utils::settings::UpdateSetting("ColorGradeShadows", 50.f);
   renodx::utils::settings::UpdateSetting("ColorGradeContrast", 50.f);
   renodx::utils::settings::UpdateSetting("ColorGradeSaturation", 50.f);
   renodx::utils::settings::UpdateSetting("SwapChainCustomColorSpace", 0.f);
   renodx::utils::settings::UpdateSetting("FxBloom", 50.f);
   renodx::utils::settings::UpdateSetting("FxFilmGrain", 0.f);
}

bool fired_on_init_swapchain = false;

void OnInitSwapchain(reshade::api::swapchain* swapchain, bool resize) {
  if (fired_on_init_swapchain) return;

  auto peak = renodx::utils::swapchain::GetPeakNits(swapchain);
  if (peak.has_value()) {
    settings[2]->default_value = roundf(peak.value());
  } else {
    settings[2]->default_value = 1000.f;
  }

  fired_on_init_swapchain = true;
}

}  // namespace

extern "C" __declspec(dllexport) constexpr const char* NAME = "RenoDX";
extern "C" __declspec(dllexport) constexpr const char* DESCRIPTION = "RenoDX Toy Story 3 Complete Edition";

BOOL APIENTRY DllMain(HMODULE h_module, DWORD fdw_reason, LPVOID lpv_reserved) {
  switch (fdw_reason) {
    case DLL_PROCESS_ATTACH:
      if (!reshade::register_addon(h_module)) return FALSE;
      renodx::mods::swapchain::SetUseHDR10();
      for (const auto& [hash, shader] : renodx::mods::shader::CustomShaders{__ALL_CUSTOM_SHADERS}) {
        if (hash == TONEMAP_SHADER) continue;
        renodx::utils::shader::QueueCompileTimeReplacement(hash, shader.code);
        renodx::utils::shader::QueueRuntimeReplacement(hash, shader.code);
      }

      renodx::mods::swapchain::expected_constant_buffer_index = TONEMAP_CONSTANT_REGISTER;
      renodx::mods::swapchain::expected_constant_buffer_space = TONEMAP_CONSTANT_SPACE;
      renodx::mods::swapchain::force_borderless = false;
      renodx::mods::swapchain::prevent_full_screen = false;
      renodx::mods::swapchain::use_resource_cloning = true;
      renodx::mods::swapchain::use_resource_cloning_dx12_only = true;
      renodx::utils::random::binds.push_back(&shader_injection.custom_random);
      renodx::mods::swapchain::swap_chain_proxy_vertex_shader = __swap_chain_proxy_vertex_shader_dx12;
      renodx::mods::swapchain::swap_chain_proxy_pixel_shader = __swap_chain_proxy_pixel_shader_dx12;

      renodx::mods::swapchain::resource_upgrade_infos.push_back({
          .old_format = reshade::api::format::b8g8r8a8_unorm,
          .new_format = reshade::api::format::r16g16b16a16_float,
          .use_resource_view_cloning = true,
          .aspect_ratio = renodx::mods::swapchain::SwapChainUpgradeTarget::BACK_BUFFER,
      });

      reshade::register_event<reshade::addon_event::create_pipeline_layout>(OnCreateTonemapLayout);
      reshade::register_event<reshade::addon_event::init_pipeline_layout>(OnInitTonemapLayout);
      reshade::register_event<reshade::addon_event::destroy_pipeline_layout>(OnDestroyTonemapLayout);
      reshade::register_event<reshade::addon_event::bind_descriptor_tables>(OnBindTonemapLayout);
      reshade::register_event<reshade::addon_event::init_swapchain>(OnInitSwapchain);
      break;
    case DLL_PROCESS_DETACH:
      reshade::unregister_event<reshade::addon_event::present>(OnPresentTonemapConstants);
      reshade::unregister_event<reshade::addon_event::bind_descriptor_tables>(OnBindTonemapLayout);
      renodx::utils::pipeline::UnregisterOnCreateCallback(OnCreateTonemapPipeline);
      reshade::unregister_event<reshade::addon_event::destroy_pipeline_layout>(OnDestroyTonemapLayout);
      reshade::unregister_event<reshade::addon_event::init_pipeline_layout>(OnInitTonemapLayout);
      reshade::unregister_event<reshade::addon_event::create_pipeline_layout>(OnCreateTonemapLayout);
      reshade::unregister_event<reshade::addon_event::init_swapchain>(OnInitSwapchain);
      break;
  }
  renodx::utils::random::Use(fdw_reason);
  renodx::utils::settings::Use(fdw_reason, &settings, &OnPresetOff);
  renodx::mods::swapchain::Use(fdw_reason, &shader_injection);
  renodx::utils::shader::Use(fdw_reason);
  if (fdw_reason == DLL_PROCESS_ATTACH) {
    SnapshotTonemapConstants();
    renodx::utils::pipeline::RegisterOnCreateCallback(OnCreateTonemapPipeline);
    reshade::register_event<reshade::addon_event::present>(OnPresentTonemapConstants);
  } else if (fdw_reason == DLL_PROCESS_DETACH) {
    reshade::unregister_addon(h_module);
  }

  return TRUE;
}
