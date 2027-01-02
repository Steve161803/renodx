cbuffer cb3 : register(b3) {
  float3 PerInstance_000 : packoffset(c000.x);
  float PerInstance_012 : packoffset(c000.w);
};

cbuffer cb1 : register(b1) {
  float cb1_018y : packoffset(c018.y);
};

float4 main(
  linear float3 TEXCOORD : TEXCOORD
) : SV_Target {
  float4 SV_Target;
  float _11 = (-0.0f - TEXCOORD.z) / cb1_018y;
  SV_Target.x = _11;
  SV_Target.y = _11;
  SV_Target.z = _11;
  SV_Target.w = min(max(PerInstance_012, 0.0f), 1.0f);
  return max(0, SV_Target);
}
