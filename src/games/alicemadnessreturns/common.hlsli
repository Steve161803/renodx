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

float3 DisplayMap(float3 hdr_color, float2 texcoord) {
  float3 output_color;

  if (RENODX_TONE_MAP_TYPE == 0.f) {
    output_color = saturate(hdr_color);
  } else {
    hdr_color = ApplyHueClip(hdr_color, 1.f, 0.5f);
    output_color = ApplyDisplayMap(hdr_color);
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
