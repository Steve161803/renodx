#pragma once

#include <algorithm>
#include <array>
#include <cstdint>
#include <iterator>
#include <memory>
#include <mutex>
#include <set>
#include <string>
#include <tuple>
#include <vector>

#include <embed/shaders.h>
#include <include/reshade.hpp>

#include "../../../utils/pipeline.hpp"
#include "../../../utils/resource_upgrade.hpp"
#include "../../../utils/state.hpp"

namespace ray_blur {

using namespace reshade::api;

static constexpr uint32_t MIP_COUNT = 3;
static constexpr resource_usage READ = resource_usage::shader_resource_pixel;
static constexpr resource_usage TARGET = resource_usage::render_target;

struct MipChain {
  resource texture = {};
  std::array<resource_view, MIP_COUNT> rtvs = {};
  std::array<resource_view, MIP_COUNT> srvs = {};
  std::array<descriptor_table, MIP_COUNT> tables = {};
};

struct Pyramid {
  device* dev;
  resource ray_target;
  uint32_t width;
  uint32_t height;
  format pixel_format;
  pipeline_layout layout = {};
  pipeline pso = {};
  sampler linear_clamp = {};
  descriptor_table sampler_table = {};
  resource_view combined_srv = {};
  descriptor_table combined_table = {};
  MipChain downsample;
  MipChain horizontal;
  MipChain vertical;

  const char* Initialize() {
    const descriptor_range texture_range = {.count = 1, .type = descriptor_type::texture_shader_resource_view};
    const descriptor_range sampler_range = {.count = 1, .type = descriptor_type::sampler};
    const pipeline_layout_param params[] = {
        {1, &texture_range},
        {1, &sampler_range},
        {constant_range{.count = 3}},
    };
    if (!dev->create_pipeline_layout(3, params, &layout)) return "pipeline layout";

    renodx::utils::pipeline::PipelineSubobjects shaders = {
        .vertex_shader = __ray_blur_vertex,
        .pixel_shader = __ray_blur,
        .render_target_formats = {pixel_format},
    };
    pso = renodx::utils::pipeline::CreateRenderPipeline(dev, layout, shaders);
    if (pso.handle == 0) return "graphics pipeline";
    if (!dev->create_sampler(sampler_desc{}, &linear_clamp)
        || !dev->allocate_descriptor_table(layout, 1, &sampler_table)) return "sampler";
    const descriptor_table_update sampler_binding = {
        .table = sampler_table, .count = 1, .type = descriptor_type::sampler, .descriptors = &linear_clamp};
    dev->update_descriptor_tables(1, &sampler_binding);

    const auto create_srv = [&](resource texture, uint32_t level, uint32_t levels, resource_view* view, descriptor_table* table) {
      if (!dev->create_resource_view(texture, resource_usage::shader_resource,
                                     {pixel_format, level, levels, 0, 1}, view)
          || !dev->allocate_descriptor_table(layout, 0, table)) return false;
      const descriptor_table_update binding = {
          .table = *table, .count = 1, .type = descriptor_type::texture_shader_resource_view, .descriptors = view};
      dev->update_descriptor_tables(1, &binding);
      return true;
    };

    const resource_desc desc(width, height, 1, MIP_COUNT, pixel_format, 1, memory_heap::gpu_only,
                             TARGET | resource_usage::shader_resource | resource_usage::copy_source | resource_usage::copy_dest);
    for (auto* chain : {&downsample, &horizontal, &vertical}) {
      if (!dev->create_resource(desc, nullptr, READ, &chain->texture)) return "mip texture";
      for (uint32_t level = 0; level < MIP_COUNT; ++level) {
        if (!dev->create_resource_view(chain->texture, TARGET,
                                       {pixel_format, level, 1, 0, 1}, &chain->rtvs[level])
            || !create_srv(chain->texture, level, 1, &chain->srvs[level], &chain->tables[level])) return "mip view";
      }
    }
    if (!create_srv(vertical.texture, 0, MIP_COUNT, &combined_srv, &combined_table)) return "mip-chain view";
    return nullptr;
  }

  ~Pyramid() {
    if (combined_table.handle != 0) dev->free_descriptor_table(combined_table);
    if (combined_srv.handle != 0) dev->destroy_resource_view(combined_srv);
    for (auto* chain : {&downsample, &horizontal, &vertical}) {
      for (uint32_t level = 0; level < MIP_COUNT; ++level) {
        if (chain->tables[level].handle != 0) dev->free_descriptor_table(chain->tables[level]);
        if (chain->srvs[level].handle != 0) dev->destroy_resource_view(chain->srvs[level]);
        if (chain->rtvs[level].handle != 0) dev->destroy_resource_view(chain->rtvs[level]);
      }
      if (chain->texture.handle != 0) dev->destroy_resource(chain->texture);
    }
    if (sampler_table.handle != 0) dev->free_descriptor_table(sampler_table);
    if (linear_clamp.handle != 0) dev->destroy_sampler(linear_clamp);
    if (pso.handle != 0) dev->destroy_pipeline(pso);
    if (layout.handle != 0) dev->destroy_pipeline_layout(layout);
  }

  void Render(command_list* cmd) const {
    cmd->barrier(ray_target, TARGET, resource_usage::copy_source);
    cmd->barrier(downsample.texture, READ, resource_usage::copy_dest);
    cmd->copy_texture_region(ray_target, 0, nullptr, downsample.texture, 0, nullptr);
    cmd->barrier(downsample.texture, resource_usage::copy_dest, READ);

    cmd->bind_pipeline(pipeline_stage::all_graphics, pso);
    const auto topology = dynamic_state::primitive_topology;
    const auto triangle_list = static_cast<uint32_t>(primitive_topology::triangle_list);
    cmd->bind_pipeline_states(1, &topology, &triangle_list);
    const auto draw = [&](const MipChain& output, uint32_t level, descriptor_table input, const std::array<float, 3>& constants) {
      const auto mip_width = width >> level;
      const auto mip_height = height >> level;
      const viewport vp = {0, 0, static_cast<float>(mip_width), static_cast<float>(mip_height), 0, 1};
      const rect scissor = {0, 0, static_cast<int32_t>(mip_width), static_cast<int32_t>(mip_height)};
      cmd->barrier(output.texture, READ, TARGET);
      cmd->bind_render_targets_and_depth_stencil(1, &output.rtvs[level]);
      cmd->bind_viewports(0, 1, &vp);
      cmd->bind_scissor_rects(0, 1, &scissor);
      const descriptor_table tables[] = {input, sampler_table};
      cmd->bind_descriptor_tables(shader_stage::all_graphics, layout, 0, 2, tables);
      cmd->push_constants(shader_stage::all_graphics, layout, 2, 0, 3, constants.data());
      cmd->draw(3, 1, 0, 0);
      cmd->barrier(output.texture, TARGET, READ);
    };

    for (uint32_t level = 0; level < MIP_COUNT; ++level) {
      const float dx = 1.0f / static_cast<float>(width >> level);
      const float dy = 1.0f / static_cast<float>(height >> level);
      if (level != 0) {
        draw(downsample, level, vertical.tables[level - 1],
             {0.5f / static_cast<float>(width >> (level - 1)), 0.5f / static_cast<float>(height >> (level - 1)), 1.0f});
      }
      draw(horizontal, level, downsample.tables[level], {dx, 0, 0});
      draw(vertical, level, horizontal.tables[level], {0, dy, 0});
    }
    draw(downsample, 0, combined_table, {0, 0, 2});

    cmd->barrier(downsample.texture, READ, resource_usage::copy_source);
    cmd->barrier(ray_target, resource_usage::copy_source, resource_usage::copy_dest);
    cmd->copy_texture_region(downsample.texture, 0, nullptr, ray_target, 0, nullptr);
    cmd->barrier(downsample.texture, resource_usage::copy_source, READ);
    cmd->barrier(ray_target, resource_usage::copy_dest, TARGET);
  }
};

struct __declspec(uuid("0a68e12f-e0fe-42ea-a059-09961a05ba77")) DeviceData {
  std::mutex mutex;
  // Separate ray targets can be used by different command lists at the same time.
  // Keep their recorded descriptors and resources alive across resolution changes.
  std::vector<std::unique_ptr<Pyramid>> pyramids;
  std::set<std::tuple<uint32_t, uint32_t, format>> failed_configurations;
};

static void OnInitDevice(device* dev) {
  if (dev->get_api() == device_api::d3d12) dev->create_private_data<DeviceData>();
}

static void OnDestroyDevice(device* dev) {
  if (dev->get_api() == device_api::d3d12) dev->destroy_private_data<DeviceData>();
}

static void OnRayDrawn(command_list* cmd) {
  auto* dev = cmd->get_device();
  auto* data = dev->get_private_data<DeviceData>();
  if (data == nullptr) return;

  // DX12 copies and barriers must run outside a native render pass.
  const auto* tracked = renodx::utils::state::internal::GetTrackedSnapshotData(cmd);
  if (tracked == nullptr || tracked->render_pass_depth != 0) return;
  const auto snapshot = renodx::utils::state::GetSnapshot(cmd);
  if (!snapshot.has_value()) return;

  auto view = snapshot->GetRenderTarget(0);
  const auto clone = renodx::utils::resource::upgrade::GetResourceViewClone(view, {.allow_create = false});
  if (clone.handle != 0) view = clone;
  if (view.handle == 0) return;
  // The resource tracker maps clone views back to the original texture.
  // Read the resource backing the actual RTV so the compositor sees the blur.
  const auto target = dev->get_resource_from_view(view);
  if (target.handle == 0) return;
  const auto desc = dev->get_resource_desc(target);
  if (desc.type != resource_type::texture_2d || desc.texture.levels != 1
      || desc.texture.depth_or_layers != 1 || desc.texture.samples != 1
      || desc.texture.width < 4 || desc.texture.height < 4) return;
  const auto pixel_format = desc.texture.format;
  if (pixel_format != format::r16g16b16a16_float && pixel_format != format::b8g8r8a8_unorm) return;

  const std::unique_lock lock(data->mutex);
  auto entry = std::ranges::find_if(data->pyramids, [&](const auto& pyramid) {
    return pyramid->ray_target.handle == target.handle && pyramid->width == desc.texture.width
           && pyramid->height == desc.texture.height && pyramid->pixel_format == pixel_format;
  });
  if (entry == data->pyramids.end()) {
    const auto configuration = std::tuple{desc.texture.width, desc.texture.height, pixel_format};
    if (data->failed_configurations.contains(configuration)) return;
    auto pyramid = std::make_unique<Pyramid>(dev, target, desc.texture.width, desc.texture.height, pixel_format);
    if (const auto* failed_stage = pyramid->Initialize(); failed_stage != nullptr) {
      data->failed_configurations.insert(configuration);
      auto message = std::string("[Toy Story 3] Ray blur unavailable for ")
                     + std::to_string(desc.texture.width) + "x" + std::to_string(desc.texture.height)
                     + " (format " + std::to_string(static_cast<uint32_t>(pixel_format))
                     + "): could not initialize the " + failed_stage + ".";
      reshade::log::message(reshade::log::level::warning, message.c_str());
      return;
    }
    data->pyramids.push_back(std::move(pyramid));
    entry = std::prev(data->pyramids.end());
  }
  (*entry)->Render(cmd);
  snapshot->Apply();
}

}  // namespace ray_blur
