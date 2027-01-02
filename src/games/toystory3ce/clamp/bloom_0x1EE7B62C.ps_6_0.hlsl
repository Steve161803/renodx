Texture2D<float4> t3 : register(t3);

SamplerState s3 : register(s3);

float4 main(
  linear float4 TEXCOORD : TEXCOORD,
  linear float4 TEXCOORD_1 : TEXCOORD1
) : SV_Target {
  float4 SV_Target;
  float4 _11 = t3.Sample(s3, float2(TEXCOORD_1.x, TEXCOORD_1.y));
  float4 _16 = t3.Sample(s3, float2(TEXCOORD_1.z, TEXCOORD_1.w));
  float4 _25 = t3.Sample(s3, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _34 = t3.Sample(s3, float2(TEXCOORD.z, TEXCOORD.w));
  SV_Target.x = ((((_16.x + _11.x) + _25.x) + _34.x) * 0.25f);
  SV_Target.y = ((((_16.y + _11.y) + _25.y) + _34.y) * 0.25f);
  SV_Target.z = ((((_16.z + _11.z) + _25.z) + _34.z) * 0.25f);
  SV_Target.w = ((((_16.w + _11.w) + _25.w) + _34.w) * 0.25f);
  return saturate(SV_Target);
}
