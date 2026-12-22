cbuffer cb2 : register(b2) {
  float cb2_003y : packoffset(c003.y);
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
  SV_Target.w = ((-0.0f - TEXCOORD.z) / cb2_003y);
  return max(0, SV_Target);
}
