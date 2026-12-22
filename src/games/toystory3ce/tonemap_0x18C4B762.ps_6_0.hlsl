#include "./common.hlsli"

Texture2D<float4> t5 : register(t5);

Texture2D<float4> t3 : register(t3);

Texture2D<float4> t10 : register(t10);

Texture2D<float4> t11 : register(t11);

Texture2D<float4> t12 : register(t12);

Texture2D<float4> t7 : register(t7);

Texture2D<float4> t8 : register(t8);

Texture2D<float4> t6 : register(t6);

Texture2D<float4> t9 : register(t9);

Texture2D<float4> t13 : register(t13);

cbuffer cb0 : register(b0) {
  float cb0_010x : packoffset(c010.x);
  float cb0_011x : packoffset(c011.x);
  float cb0_011y : packoffset(c011.y);
  float cb0_011z : packoffset(c011.z);
  float cb0_012z : packoffset(c012.z);
};

cbuffer cb1 : register(b1) {
  float cb1_018y : packoffset(c018.y);
};

cbuffer cb2 : register(b2) {
  float PerMaterial_000 : packoffset(c000.x);
  float PerMaterial_004 : packoffset(c000.y);
  float PerMaterial_008 : packoffset(c000.z);
  float PerMaterial_012 : packoffset(c000.w);
  float PerMaterial_016 : packoffset(c001.x);
  float PerMaterial_020 : packoffset(c001.y);
};

SamplerState s5 : register(s5);

SamplerState s3 : register(s3);

SamplerState s10 : register(s10);

SamplerState s11 : register(s11);

SamplerState s12 : register(s12);

SamplerState s7 : register(s7);

SamplerState s8 : register(s8);

SamplerState s6 : register(s6);

SamplerState s9 : register(s9);

SamplerState s13 : register(s13);

float4 main(
  linear float2 TEXCOORD : TEXCOORD
) : SV_Target {
  float4 SV_Target;
  float4 _26 = t3.Sample(s3, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _30 = t10.Sample(s10, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _34 = t11.Sample(s11, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _38 = t12.Sample(s12, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _42 = t5.Sample(s5, float2(TEXCOORD.x, TEXCOORD.y));
  float _46 = cb1_018y * _42.x;
  float _62 = min(min(max((_46 / PerMaterial_004), 0.0f), 1.0f), max(min(max(((PerMaterial_012 - _46) / (PerMaterial_012 - PerMaterial_008)), 0.0f), 1.0f), float((bool)(bool)(_46 >= cb1_018y))));
  float _66 = _62 * (_26.x - _30.x);
  float _67 = _62 * (_26.y - _30.y);
  float _68 = _62 * (_26.z - _30.z);
  float _77 = (_66 + _30.x) - (PerMaterial_016 * _66);
  float _78 = (_67 + _30.y) - (PerMaterial_016 * _67);
  float _79 = (_68 + _30.z) - (PerMaterial_016 * _68);
  float _110 = dot(float3(_77, _78, _79), float3(0.30000001192092896f, 0.5899999737739563f, 0.10999999940395355f));
  // float _114 = min(max(((cb0_010x * min(max(((((_34.x + _30.x) + _38.x) * 0.33329999446868896f) - cb0_011x), 0.0f), 1.0f)) + _77), 0.0f), 1.0f);
  // float _115 = min(max(((cb0_010x * min(max(((((_34.y + _30.y) + _38.y) * 0.33329999446868896f) - cb0_011y), 0.0f), 1.0f)) + _78), 0.0f), 1.0f);
  // float _116 = min(max(((cb0_010x * min(max(((((_34.z + _30.z) + _38.z) * 0.33329999446868896f) - cb0_011z), 0.0f), 1.0f)) + _79), 0.0f), 1.0f);
  float3 blend_input = max(((_34.rgb + _30.rgb) + _38.rgb) * 0.33329999446868896f - float3(cb0_011x, cb0_011y, cb0_011z), 0.0f);
  float3 base_color = float3(_77, _78, _79);
  float bloom_strength = cb0_010x * CUSTOM_BLOOM;
  float3 blend_color;
  if (RENODX_TONE_MAP_TYPE > 0) {
    blend_color = max(bloom_strength * blend_input + base_color, 0.0f);
    _110 = min(_110, 1.0f);
  } else {
    blend_color = min(max(bloom_strength * min(blend_input, 1.0f) + base_color, 0.0f), 1.0f);
  }

  float4 _126 = t7.Sample(s7, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _137 = t8.Sample(s8, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _148 = t6.Sample(s6, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _160 = t9.Sample(s9, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _171 = t13.Sample(s13, float2(TEXCOORD.x, TEXCOORD.y));
  float _175 = ((((_137.w * ((_126.w * (lerp(blend_color.x, _77, _110))) + _126.x)) + _137.x) + (cb0_012z * _148.x)) + (PerMaterial_000 * _160.x)) + _171.x;
  float _176 = ((((_137.w * ((_126.w * (lerp(blend_color.y, _78, _110))) + _126.y)) + _137.y) + (cb0_012z * _148.y)) + (PerMaterial_000 * _160.y)) + _171.y;
  float _177 = ((((_137.w * ((_126.w * (lerp(blend_color.z, _79, _110))) + _126.z)) + _137.z) + (cb0_012z * _148.z)) + (PerMaterial_000 * _160.z)) + _171.z;
  float _179 = dot(float3(_175, _176, _177), float3(0.30000001192092896f, 0.5899999737739563f, 0.10999999940395355f));
  SV_Target.x = (lerp(_175, _179, PerMaterial_020));
  SV_Target.y = (lerp(_176, _179, PerMaterial_020));
  SV_Target.z = (lerp(_177, _179, PerMaterial_020));

  float3 hdr_color = renodx::color::srgb::DecodeSafe(SV_Target.rgb);
  float3 output_color = DisplayMap(hdr_color, TEXCOORD.xy);
  SV_Target.rgb = renodx::draw::RenderIntermediatePass(output_color);

  SV_Target.w = 1.0f;
  return SV_Target;
}
