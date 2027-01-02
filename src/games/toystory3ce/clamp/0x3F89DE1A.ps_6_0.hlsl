Texture2D<float4> t4 : register(t4);

Texture2D<float4> t3 : register(t3);

cbuffer cb1 : register(b1) {
  float cb1_008w : packoffset(c008.w);
  float cb1_009w : packoffset(c009.w);
  float cb1_010w : packoffset(c010.w);
  float cb1_018y : packoffset(c018.y);
};

cbuffer cb2 : register(b2) {
  float3 PerMaterial_000 : packoffset(c000.x);
  float PerMaterial_012 : packoffset(c000.w);
  float PerMaterial_016 : packoffset(c001.x);
  float PerMaterial_020 : packoffset(c001.y);
  float PerMaterial_024 : packoffset(c001.z);
};

cbuffer cb3 : register(b3) {
  float PerInstance_000 : packoffset(c000.x);
};

SamplerState s4 : register(s4);

SamplerState s3 : register(s3);

float4 main(
  linear float4 COLOR : COLOR,
  linear float3 TEXCOORD : TEXCOORD,
  linear float2 TEXCOORD_1 : TEXCOORD1,
  linear float3 TEXCOORD_2 : TEXCOORD2,
  linear float4 TEXCOORD_3 : TEXCOORD3,
  linear float4 TEXCOORD_4 : TEXCOORD4,
  noperspective float4 SV_Position : SV_Position
) : SV_Target {
  float4 SV_Target;
  float4 _30 = t4.Sample(s4, float2((((TEXCOORD_3.x / TEXCOORD_3.w) * 0.5f) + 0.5f), (0.5f - ((TEXCOORD_3.y / TEXCOORD_3.w) * 0.5f))));
  float4 _32 = t3.Sample(s3, float2(TEXCOORD_1.x, TEXCOORD_1.y));
  float _38 = rsqrt(dot(float3(TEXCOORD.x, TEXCOORD.y, TEXCOORD.z), float3(TEXCOORD.x, TEXCOORD.y, TEXCOORD.z)));
  float _48 = TEXCOORD_4.x - cb1_008w;
  float _49 = TEXCOORD_4.y - cb1_009w;
  float _50 = TEXCOORD_4.z - cb1_010w;
  float _56 = sqrt(((_49 * _49) + (_48 * _48)) + (_50 * _50));
  float _68 = ((abs(-0.0f - dot(float3((_48 / _56), (_49 / _56), (_50 / _56)), float3((_38 * TEXCOORD.x), (_38 * TEXCOORD.y), (_38 * TEXCOORD.z)))) + -1.0f) + PerMaterial_020) * (1.0f / PerMaterial_020);
  float _84 = min(max((((cb1_018y * _30.x) + TEXCOORD_2.z) * PerMaterial_024), 0.0f), 1.0f);
  float _86 = 1.0f - (_84 * _84);
  float _101 = PerMaterial_000.x * _32.x;
  float _102 = PerMaterial_000.y * _32.y;
  float _103 = PerMaterial_000.z * _32.z;
  SV_Target.x = ((lerp(_101, _32.x, _68)) * COLOR.x);
  SV_Target.y = ((lerp(_102, _32.y, _68)) * COLOR.y);
  SV_Target.z = ((lerp(_103, _32.z, _68)) * COLOR.z);
  SV_Target.w = min(max((((((_32.w * COLOR.w) * _68) * min(max(((_56 - PerMaterial_016) / (PerMaterial_016 - PerMaterial_012)), 0.0f), 1.0f)) * PerInstance_000) * (1.0f - (_86 * _86))), 0.0f), 1.0f);
  return max(0, SV_Target);
}
