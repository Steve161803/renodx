Texture2D<float4> t3 : register(t3);

Texture2D<float4> t4 : register(t4);

cbuffer cb2 : register(b2) {
  float PerMaterial_000 : packoffset(c000.x);
  float PerMaterial_004 : packoffset(c000.y);
};

cbuffer cb4 : register(b4) {
  float cb4_008x : packoffset(c008.x);
  float cb4_008y : packoffset(c008.y);
  float cb4_008z : packoffset(c008.z);
  float cb4_008w : packoffset(c008.w);
  float cb4_009x : packoffset(c009.x);
  float cb4_009y : packoffset(c009.y);
  float cb4_009z : packoffset(c009.z);
  float cb4_009w : packoffset(c009.w);
  float cb4_010x : packoffset(c010.x);
  float cb4_010y : packoffset(c010.y);
  float cb4_010z : packoffset(c010.z);
  float cb4_010w : packoffset(c010.w);
  float cb4_011x : packoffset(c011.x);
  float cb4_011y : packoffset(c011.y);
  float cb4_011z : packoffset(c011.z);
  float cb4_011w : packoffset(c011.w);
  float cb4_012x : packoffset(c012.x);
  float cb4_012y : packoffset(c012.y);
  float cb4_012z : packoffset(c012.z);
  float cb4_012w : packoffset(c012.w);
  float cb4_013x : packoffset(c013.x);
  float cb4_013y : packoffset(c013.y);
  float cb4_013z : packoffset(c013.z);
  float cb4_013w : packoffset(c013.w);
  float cb4_014x : packoffset(c014.x);
  float cb4_014y : packoffset(c014.y);
  float cb4_014z : packoffset(c014.z);
};

cbuffer cb0 : register(b0) {
  float cb0_001x : packoffset(c001.x);
  float cb0_001y : packoffset(c001.y);
  float cb0_001z : packoffset(c001.z);
  float cb0_002x : packoffset(c002.x);
  float cb0_002y : packoffset(c002.y);
  float cb0_002z : packoffset(c002.z);
  float cb0_002w : packoffset(c002.w);
  float cb0_003x : packoffset(c003.x);
  float cb0_003y : packoffset(c003.y);
  float cb0_004x : packoffset(c004.x);
  float cb0_004y : packoffset(c004.y);
  float cb0_004z : packoffset(c004.z);
};

cbuffer cb3 : register(b3) {
  float PerInstance_000 : packoffset(c000.x);
};

SamplerState s3 : register(s3);

SamplerState s4 : register(s4);

float4 main(
  linear float4 COLOR : COLOR,
  linear float2 TEXCOORD : TEXCOORD,
  linear float3 TEXCOORD_1 : TEXCOORD1,
  linear float3 TEXCOORD_2 : TEXCOORD2,
  linear float3 TEXCOORD_3 : TEXCOORD3,
  linear float3 TEXCOORD_4 : TEXCOORD4,
  linear float4 TEXCOORD_5 : TEXCOORD5,
  noperspective float4 SV_Position : SV_Position
) : SV_Target {
  float4 SV_Target;
  float4 _24 = t3.Sample(s3, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _33 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD.y));
  float _38 = (_33.x * 2.0f) + -1.0f;
  float _39 = (_33.y * 2.0f) + -1.0f;
  float _42 = sqrt(1.0f - dot(float2(_38, _39), float2(_38, _39)));
  float _45 = PerMaterial_000 * _38;
  float _46 = PerMaterial_000 * _39;
  float _49 = mad(TEXCOORD_1.x, _42, mad(TEXCOORD_3.x, _46, (_45 * TEXCOORD_2.x)));
  float _52 = mad(TEXCOORD_1.y, _42, mad(TEXCOORD_3.y, _46, (_45 * TEXCOORD_2.y)));
  float _55 = mad(TEXCOORD_1.z, _42, mad(TEXCOORD_3.z, _46, (_45 * TEXCOORD_2.z)));
  float _57 = rsqrt(dot(float3(_49, _52, _55), float3(_49, _52, _55)));
  float _58 = _57 * _49;
  float _59 = _57 * _52;
  float _60 = _57 * _55;
  float _79 = _58 * _59;
  float _80 = _59 * _60;
  float _81 = _60 * _60;
  float _82 = _60 * _58;
  float _103 = (_58 * _58) - (_59 * _59);
  float _122 = min(max((((1.0f - cb0_003y) * dot(float3(_58, _59, _60), float3(cb0_004x, cb0_004y, cb0_004z))) + cb0_003y), 0.0f), 1.0f);
  float _128 = min(max((cb0_002w * (1.0f - _122)), 0.0f), 1.0f);
  float _146 = cb0_003x * _122;
  SV_Target.x = ((_24.x * COLOR.x) * (((dot(float4(cb4_011x, cb4_011y, cb4_011z, cb4_011w), float4(_79, _80, _81, _82)) + dot(float4(cb4_008x, cb4_008y, cb4_008z, cb4_008w), float4(_58, _59, _60, 1.0f))) + (cb4_014x * _103)) + (_146 * (lerp(cb0_001x, cb0_002x, _128)))));
  SV_Target.y = ((_24.y * COLOR.y) * (((dot(float4(cb4_012x, cb4_012y, cb4_012z, cb4_012w), float4(_79, _80, _81, _82)) + dot(float4(cb4_009x, cb4_009y, cb4_009z, cb4_009w), float4(_58, _59, _60, 1.0f))) + (cb4_014y * _103)) + (_146 * (lerp(cb0_001y, cb0_002y, _128)))));
  SV_Target.z = ((_24.z * COLOR.z) * (((dot(float4(cb4_013x, cb4_013y, cb4_013z, cb4_013w), float4(_79, _80, _81, _82)) + dot(float4(cb4_010x, cb4_010y, cb4_010z, cb4_010w), float4(_58, _59, _60, 1.0f))) + (cb4_014z * _103)) + (_146 * (lerp(cb0_001z, cb0_002z, _128)))));
  SV_Target.w = min(max(((_24.w * COLOR.w) * PerInstance_000), 0.0f), 1.0f);
  return max(0, SV_Target);
}
