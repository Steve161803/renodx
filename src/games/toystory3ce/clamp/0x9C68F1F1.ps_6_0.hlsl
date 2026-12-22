cbuffer cb2 : register(b2) {
  float PerMaterial_000 : packoffset(c000.x);
  float PerMaterial_004 : packoffset(c000.y);
  float PerMaterial_008 : packoffset(c000.z);
  float PerMaterial_012 : packoffset(c000.w);
  float PerMaterial_016 : packoffset(c001.x);
  float PerMaterial_020 : packoffset(c001.y);
  float PerMaterial_024 : packoffset(c001.z);
  float PerMaterial_028 : packoffset(c001.w);
  float PerMaterial_032 : packoffset(c002.x);
  float PerMaterial_036 : packoffset(c002.y);
  float PerMaterial_040 : packoffset(c002.z);
  float PerMaterial_044 : packoffset(c002.w);
};

float4 main(
  linear float3 TEXCOORD : TEXCOORD,
  linear float4 TEXCOORD_1 : TEXCOORD1,
  linear float4 TEXCOORD_2 : TEXCOORD2
) : SV_Target {
  float4 SV_Target;
  SV_Target.x = 0.0f;
  SV_Target.y = 0.0f;
  SV_Target.z = 0.0f;
  SV_Target.w = ((-0.0f - TEXCOORD.z) / PerMaterial_044);
  return max(0, SV_Target);
}
