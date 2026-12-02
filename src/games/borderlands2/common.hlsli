#include "./shared.h"
#include "../../shaders/tonemap/psychov/test35.hlsl"

float3 ApplyHueClip(
    float3 source,
    float clip_point,
    float strength = 1.f,
    float3 lift = float3(0.f, 0.f, 0.f),
    float3 gain = float3(1.f, 1.f, 1.f),
    float output_scale = 1.f) {
  const float3 magnitude = abs(source);
  const float3 reference = renodx::tonemap::neutwo::PerChannel(magnitude / clip_point);
  const float reference_min = renodx::math::Min(reference);
  const float reference_range = renodx::math::Max(reference) - reference_min;
  const bool reference_is_neutral = reference_range == 0.f;

  const float safe_reference_range = renodx::math::Select(reference_is_neutral, 1.f, reference_range);
  float3 transferred = renodx::math::Rescale(
      reference - reference_min,
      0.f,
      safe_reference_range,
      renodx::math::Min(magnitude),
      renodx::math::Max(magnitude));

  transferred = renodx::math::CopySign(transferred, source);
  transferred = renodx::math::Select(reference_is_neutral, source, transferred);
  const float3 bent = lerp(source, transferred, saturate(strength));
  const float3 original_grade = lerp(lift, gain, source) * output_scale;
  const float3 bent_grade = lerp(lift, gain, bent) * output_scale;

  const float original_y = renodx::color::y::from::BT709(original_grade);
  const float bent_y = renodx::color::y::from::BT709(bent_grade);
  if (original_y > 0.f && bent_y > 0.f) {
    return bent_grade * (original_y / bent_y);
  }
  return original_grade;
}

float3 ApplyDisplayMap(float3 untonemapped) {
  const float peak_ratio = RENODX_PEAK_WHITE_NITS / RENODX_DIFFUSE_WHITE_NITS;

  float3 tonemapped_bt709 = renodx::tonemap::psychov::psychotm_test35(
    untonemapped,                                          // bt709_linear_input
    peak_ratio,                                            // peak_value
    RENODX_TONE_MAP_EXPOSURE,                              // exposure
    RENODX_TONE_MAP_HIGHLIGHTS,                            // highlights
    RENODX_TONE_MAP_SHADOWS,                               // shadows
    max(RENODX_TONE_MAP_CONTRAST, 0.0001f),                // contrast (positive response domain)
    RENODX_TONE_MAP_SATURATION,                            // purity_scale
    1.f,                                                   // bleaching_intensity
    100.f,                                                 // clip_point
    1.f,                                                   // hue_restore
    1.f,                                                   // adaptation_contrast
    0,                                                     // white_curve_mode
    RENODX_TONE_MAP_CONE_RESPONSE,                         // cone_response_exponent
    0.18f.xxx,                                             // current_adaptive_state_bt709
    0.18f.xxx,                                             // current_background_state_bt709
    1.f,                                                   // gamut_compression
    1,                                                     // gamut_compression_mode
    1.f,                                                   // adaptive_normalization
    0.f,                                                   // compression
    renodx::tonemap::psychov::PSYCHO35_SOURCE_BOUNDARY_BT709, // source_boundary
    false,                                                 // human_gamut_conditioning
    false,                                                 // gamut_fill
    2,                                                     // fit_mode
    0.f);                                                  // fit_power

  return tonemapped_bt709;
}

float3 DisplayMap(float3 hdr_color, float3 hdr_color_tm, float3 sdr_color, float2 texcoord) {
  float3 output_color;

  if (RENODX_TONE_MAP_TYPE == 0.f) {
    output_color = saturate(sdr_color);
  } else {
	  float3 inverse_color = (sdr_color / hdr_color_tm);
	  float3 lerp_color = lerp(hdr_color, inverse_color, saturate(RENODX_COLOR_GRADE_STRENGTH));
    lerp_color = ApplyHueClip(lerp_color, 1.f, 0.5f);
	  output_color = ApplyDisplayMap(lerp_color);
  }
  if (CUSTOM_FILM_GRAIN_STRENGTH != 0) {
    output_color = renodx::effects::ApplyFilmGrain(
        output_color,
        texcoord,
        CUSTOM_RANDOM,
        CUSTOM_FILM_GRAIN_STRENGTH * 0.03f,
        1.f);
  }
  return output_color;
}

float3 FilmGrain(float3 output_color, float2 texcoord) {
  if (CUSTOM_FILM_GRAIN_STRENGTH != 0) {
    output_color = renodx::effects::ApplyFilmGrain(
        output_color,
        texcoord,
        CUSTOM_RANDOM,
        CUSTOM_FILM_GRAIN_STRENGTH * 0.03f,
        1.f);
  }
  return output_color;
}

float3 LutWhiteClip(float3 output_color, float3 lut_output, sampler2D lut_texture) {
  if (RENODX_TONE_MAP_TYPE == 0.f) {
    return output_color;
  } else {
    float min_uv = 0.0078125f;
    float max_uv = 0.9921875f;
    float3 a = tex2D(lut_texture, float2(min_uv, min_uv)).rgb;
    float3 b = tex2D(lut_texture, float2(max_uv, max_uv)).rgb;
    float3 c = tex2D(lut_texture, float2(0.5f, 0.5f)).rgb;

    float3 d = abs(a - b);
    float max_delta = max(d.r, max(d.g, d.b));
    float uniform_fade = 1.0f - smoothstep(0.0f, 0.01f, max_delta);

    float3 min_v = min(a, min(b, c));
    float min_white = min(min_v.r, min(min_v.g, min_v.b));
    float white_fade = smoothstep(0.98f, 1.0f, min_white);

    float fade_amount = uniform_fade * white_fade;
    float3 original_output = saturate(lut_output);

    return lerp(output_color, original_output, fade_amount);
  }
}

float ComputeBloomBlend(float3 scene_color, float screen_blend_threshold) {
  // HDR bloom is additive; vanilla suppresses it over bright scene pixels.
  if (RENODX_TONE_MAP_TYPE > 0.f && RENODX_PEAK_WHITE_NITS > 0.f) {
    return saturate(screen_blend_threshold);
  }
  return saturate(exp2(-3.f * dot(scene_color, float3(0.3f, 0.59f, 0.11f))) * screen_blend_threshold);
}
