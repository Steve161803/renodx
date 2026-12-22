Texture2D<float4> t4 : register(t4);

Texture2D<float4> t3 : register(t3);

cbuffer cb1 : register(b1) {
  float cb1_018y : packoffset(c018.y);
};

cbuffer cb3 : register(b3) {
  float PerInstance_000 : packoffset(c000.x);
  float PerInstance_004 : packoffset(c000.y);
  float PerInstance_008 : packoffset(c000.z);
};

SamplerState s4 : register(s4);

SamplerState s3 : register(s3);

float4 main(
  linear float4 TEXCOORD : TEXCOORD,
  linear float3 TEXCOORD_1 : TEXCOORD1,
  linear float2 TEXCOORD_2 : TEXCOORD2
) : SV_Target {
  float4 SV_Target;
  float4 _19 = t4.Sample(s4, float2((((TEXCOORD.x / TEXCOORD.w) * 0.5f) + 0.5f), (0.5f - ((TEXCOORD.y / TEXCOORD.w) * 0.5f))));
  float _44;
  float _45;
  float _46;
  float _47;
  if (!(((-0.0f - TEXCOORD_1.z) / cb1_018y) > (_19.x + 9.999999747378752e-06f))) {
    float4 _28 = t3.Sample(s3, float2(TEXCOORD_2.x, TEXCOORD_2.y));
    _44 = ((PerInstance_004 * _28.x) * PerInstance_008);
    _45 = ((PerInstance_004 * _28.y) * PerInstance_008);
    _46 = ((PerInstance_004 * _28.z) * PerInstance_008);
    _47 = (PerInstance_008 * _28.w);
  } else {
    _44 = 0.0f;
    _45 = 0.0f;
    _46 = 0.0f;
    _47 = 1.0f;
  }
  SV_Target.x = _44;
  SV_Target.y = _45;
  SV_Target.z = _46;
  SV_Target.w = _47;
  return saturate(SV_Target);
}
