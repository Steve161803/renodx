Texture2D<float4> t4 : register(t4);

Texture2D<float4> t3 : register(t3);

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
  float4 _16 = t4.Sample(s4, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _18 = t4.Sample(s4, float2(TEXCOORD_2.x, TEXCOORD.y));
  float4 _21 = t4.Sample(s4, float2(TEXCOORD_2.y, TEXCOORD.y));
  float4 _24 = t4.Sample(s4, float2(TEXCOORD_2.z, TEXCOORD.y));
  float4 _27 = t4.Sample(s4, float2(TEXCOORD_2.w, TEXCOORD.y));
  float _42 = select((abs(_24.x - _16.x) > 0.0010000000474974513f), 0.0f, 1.0f) + select((abs(_18.x - _16.x) > 0.0010000000474974513f), 0.0f, 1.0f);
  float _43 = select((abs(_27.x - _16.x) > 0.0010000000474974513f), 0.0f, 1.0f) + select((abs(_21.x - _16.x) > 0.0010000000474974513f), 0.0f, 1.0f);
  float _46 = cb2_001x * 0.5f;
  float _47 = _46 * _42;
  float _48 = _46 * _43;
  float _53 = (_46 * (_43 + _42)) + cb2_000x;
  float4 _54 = t3.Sample(s3, float2(TEXCOORD_1.z, TEXCOORD_1.w));
  float4 _63 = t3.Sample(s3, float2(TEXCOORD.x, TEXCOORD.y));
  float4 _78 = t3.Sample(s3, float2(TEXCOORD_1.x, TEXCOORD_1.y));
  SV_Target.x = ((((cb2_000x * _63.x) + (_54.x * _48)) + (_78.x * _47)) / _53);
  SV_Target.y = ((((cb2_000x * _63.y) + (_54.y * _48)) + (_78.y * _47)) / _53);
  SV_Target.z = ((((cb2_000x * _63.z) + (_54.z * _48)) + (_78.z * _47)) / _53);
  SV_Target.w = ((((cb2_000x * _63.w) + (_54.w * _48)) + (_78.w * _47)) / _53);
  return max(0, SV_Target);
}
