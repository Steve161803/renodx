Texture2D<float4> t4 : register(t4);

Texture2D<float4> t3 : register(t3);

cbuffer cb1 : register(b1) {
  float cb1_018y : packoffset(c018.y);
};

cbuffer cb0 : register(b0) {
  float cb0_014w : packoffset(c014.w);
};

cbuffer cb2 : register(b2) {
  float cb2_000x : packoffset(c000.x);
  float cb2_001x : packoffset(c001.x);
};

SamplerState s4 : register(s4);

SamplerState s3 : register(s3);

float4 main(
  linear float2 TEXCOORD : TEXCOORD,
  linear float4 TEXCOORD_1 : TEXCOORD1,
  linear float4 TEXCOORD_2 : TEXCOORD2
) : SV_Target {
  float4 SV_Target;
  float4 _18 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _20 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD_2.x));
  float4 _23 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD_2.y));
  float4 _26 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD_2.z));
  float4 _29 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD_2.w));
  float _52 = select((cb0_014w < abs(cb1_018y * (_26.x - _18.x))), 0.0f, 1.0f) + select((cb0_014w < abs(cb1_018y * (_20.x - _18.x))), 0.0f, 1.0f);
  float _53 = select((cb0_014w < abs(cb1_018y * (_29.x - _18.x))), 0.0f, 1.0f) + select((cb0_014w < abs(cb1_018y * (_23.x - _18.x))), 0.0f, 1.0f);
  float _56 = cb2_001x * 0.5f;
  float _57 = _56 * _52;
  float _58 = _56 * _53;
  float _63 = (_56 * (_53 + _52)) + cb2_000x;
  float4 _64 = t3.Sample(s3, float2(TEXCOORD_1.z, TEXCOORD_1.w));
  float4 _73 = t3.Sample(s3, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _88 = t3.Sample(s3, float2(TEXCOORD_1.x, TEXCOORD_1.y));
  SV_Target.x = ((((cb2_000x * _73.x) + (_64.x * _58)) + (_88.x * _57)) / _63);
  SV_Target.y = ((((cb2_000x * _73.y) + (_64.y * _58)) + (_88.y * _57)) / _63);
  SV_Target.z = ((((cb2_000x * _73.z) + (_64.z * _58)) + (_88.z * _57)) / _63);
  SV_Target.w = ((((cb2_000x * _73.w) + (_64.w * _58)) + (_88.w * _57)) / _63);
  return max(0, SV_Target);
}
