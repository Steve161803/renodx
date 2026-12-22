Texture2D<float4> t3 : register(t3);

cbuffer cb0 : register(b0) {
  float cb0_004x : packoffset(c004.x);
  float cb0_004y : packoffset(c004.y);
  float cb0_004z : packoffset(c004.z);
  float cb0_015x : packoffset(c015.x);
  float cb0_015y : packoffset(c015.y);
  float cb0_015z : packoffset(c015.z);
  float cb0_015w : packoffset(c015.w);
  float cb0_016x : packoffset(c016.x);
  float cb0_016y : packoffset(c016.y);
};

cbuffer cb2 : register(b2) {
  float cb2_000x : packoffset(c000.x);
  float cb2_000y : packoffset(c000.y);
  float cb2_001x : packoffset(c001.x);
  float cb2_001y : packoffset(c001.y);
  float cb2_001z : packoffset(c001.z);
};

SamplerState s3 : register(s3);

float4 main(
  linear float2 TEXCOORD : TEXCOORD
) : SV_Target {
  // float4 SV_Target;
  // float _28 = saturate(((-0.0f - dot(float3(cb0_004x, cb0_004y, cb0_004z), float3((-0.0f - cb2_001x), (-0.0f - cb2_001y), (-0.0f - cb2_001z)))) - cb0_016x) / (cb0_016y - cb0_016x));
  // float _38 = cb0_015x * 0.03125f;
  // float4 _41 = t3.Sample(s3, float2(TEXCOORD.x, TEXCOORD.y));
  // float _46;
  // float _47;
  // float _48;
  // float _49;
  // float _50;
  // float _51;
  // int _52;
  // _46 = TEXCOORD.x;
  // _47 = TEXCOORD.y;
  // _48 = _41.x;
  // _49 = _41.y;
  // _50 = _41.z;
  // _51 = 1.0f;
  // _52 = 0;
  // while(true) {
  //   float _53 = _46 - (_38 * (TEXCOORD.x - cb2_000x));
  //   float _54 = _47 - (_38 * (TEXCOORD.y - cb2_000y));
  //   float4 _55 = t3.Sample(s3, float2(_53, _54));
  //   float _61 = cb0_015y * _51;
  //   float _65 = (_61 * _55.x) + _48;
  //   float _66 = (_61 * _55.y) + _49;
  //   float _67 = (_61 * _55.z) + _50;
  //   int _70 = _52 + 1;
  //   if (!(_70 == 32)) {
  //     _46 = _53;
  //     _47 = _54;
  //     _48 = _65;
  //     _49 = _66;
  //     _50 = _67;
  //     _51 = (cb0_015z * _51);
  //     _52 = _70;
  //     continue;
  //   }
  //   float _74 = ((_28 * _28) * cb0_015w) * (3.0f - (_28 * 2.0f));
  //   SV_Target.x = (_65 * _74);
  //   SV_Target.y = (_66 * _74);
  //   SV_Target.z = (_67 * _74);
  //   SV_Target.w = 1.0f;
  //   break;
  // }
  // return SV_Target;

  float lightFacing = dot(float3(cb0_004x, cb0_004y, cb0_004z), float3(cb2_001x, cb2_001y, cb2_001z));
  float fadeWidth = cb0_016y - cb0_016x;
  float visibility = fadeWidth != 0.0f
      ? saturate((lightFacing - cb0_016x) / fadeWidth)
      : step(cb0_016x, lightFacing);
  float exposure = cb0_015w * (visibility * visibility * (3.0f - 2.0f * visibility));
  if (exposure == 0.0f) return float4(0.0f, 0.0f, 0.0f, 1.0f);

  uint width, height;
  t3.GetDimensions(width, height);
  float2 textureSize = float2(width, height);
  float2 halfTexel = 0.5f / textureSize;

  static const int kSegmentCount = 32;
  static const int kTapsPerSegment = 4;
  float2 rayStep = (float2(cb2_000x, cb2_000y) - TEXCOORD) * (cb0_015x / kSegmentCount);
  float3 source = t3.Sample(s3, TEXCOORD).rgb;
  float3 rays = 0.0f;
  float sampleWeight = cb0_015y / kTapsPerSegment;
  [loop]
  for (int segment = 0; segment < kSegmentCount; ++segment) {
    [unroll]
    for (int tap = 0; tap < kTapsPerSegment; ++tap) {
      float segmentPosition = (float(tap) + 0.5f) / kTapsPerSegment;
      float2 uv = TEXCOORD + (float(segment) + segmentPosition) * rayStep;
      float2 edgeDistance = min(uv, 1.0f - uv) * textureSize;
      float coverage = saturate(min(edgeDistance.x, edgeDistance.y) + 0.5f);
      float3 sampleColor = t3.Sample(s3, clamp(uv, halfTexel, 1.0f - halfTexel)).rgb;
      rays += sampleColor * (sampleWeight * coverage);
    }
    sampleWeight *= cb0_015z;
  }

  return float4((source + rays) * exposure, 1.0f);
}
