Texture2D<float4> t7 : register(t7);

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

cbuffer cb1 : register(b1) {
  float cb1_008w : packoffset(c008.w);
  float cb1_009w : packoffset(c009.w);
  float cb1_010w : packoffset(c010.w);
  float cb1_018y : packoffset(c018.y);
};

cbuffer cb3 : register(b3) {
  float4 PerInstance_000[4] : packoffset(c000.x);
  float PerInstance_064 : packoffset(c004.x);
  float PerInstance_068 : packoffset(c004.y);
  float PerInstance_072 : packoffset(c004.z);
};

SamplerState s7 : register(s7);

float4 main(
  linear float3 TEXCOORD : TEXCOORD,
  linear float2 TEXCOORD_1 : TEXCOORD1,
  linear float3 TEXCOORD_2 : TEXCOORD2,
  linear float3 TEXCOORD_3 : TEXCOORD3,
  linear float4 TEXCOORD_4 : TEXCOORD4,
  linear float4 TEXCOORD_5 : TEXCOORD5,
  noperspective float4 SV_Position : SV_Position
) : SV_Target {
  float4 SV_Target;
  float4 _19 = t7.Sample(s7, float2((((TEXCOORD_4.x / TEXCOORD_4.w) * 0.5f) + 0.5f), (0.5f - ((TEXCOORD_4.y / TEXCOORD_4.w) * 0.5f))));
  float _22 = rsqrt(dot(float3(TEXCOORD.x, TEXCOORD.y, TEXCOORD.z), float3(TEXCOORD.x, TEXCOORD.y, TEXCOORD.z)));
  float _23 = -0.0f - TEXCOORD_3.z;
  float _173;
  float _174;
  float _175;
  if (!(((-0.10000000149011612f - TEXCOORD_3.z) / cb1_018y) > _19.x)) {
    float _49 = (floor(PerMaterial_024 * TEXCOORD_1.x) / PerMaterial_024) * 4.0f;
    float _50 = (floor(PerMaterial_024 * TEXCOORD_1.y) / PerMaterial_024) * 4.0f;
    float _55 = frac(abs(_49)) * 0.25f;
    float _56 = frac(abs(_50)) * 0.25f;
    float _63 = select((_49 >= 0.0f), _55, (-0.0f - _55)) + 3.0f;
    float _64 = select((_50 >= 0.0f), _56, (-0.0f - _56)) + 3.0f;
    float _67 = exp2(_63 * 4.263078689575195f);
    float _70 = frac(exp2(_64 * 0.4453665316104889f) * _67);
    float _76 = frac(exp2(_64 * 4.263078689575195f) * exp2(_63 * 1.4911707639694214f));
    float _80 = exp2(_64 * 1.4911707639694214f);
    float _82 = frac(_80 * exp2(_63 * 0.4453665316104889f));
    float _88 = (_70 * 2.0f) + -1.0f;
    float _89 = (_76 * 2.0f) + -1.0f;
    float _90 = (_82 * 2.0f) + -1.0f;
    float _105 = mad(_90, (PerInstance_000[2].x), mad(_89, (PerInstance_000[1].x), ((PerInstance_000[0].x) * _88)));
    float _108 = mad(_90, (PerInstance_000[2].y), mad(_89, (PerInstance_000[1].y), ((PerInstance_000[0].y) * _88)));
    float _111 = mad(_90, (PerInstance_000[2].z), mad(_89, (PerInstance_000[1].z), ((PerInstance_000[0].z) * _88)));
    float _113 = rsqrt(dot(float3(_105, _108, _111), float3(_105, _108, _111)));
    float _117 = (_113 * _105) + (_22 * TEXCOORD.x);
    float _118 = (_113 * _108) + (_22 * TEXCOORD.y);
    float _119 = (_113 * _111) + (_22 * TEXCOORD.z);
    float _121 = rsqrt(dot(float3(_117, _118, _119), float3(_117, _118, _119)));
    float _122 = _117 * _121;
    float _123 = _118 * _121;
    float _124 = _119 * _121;
    float _131 = TEXCOORD_5.x - cb1_008w;
    float _132 = TEXCOORD_5.y - cb1_009w;
    float _133 = TEXCOORD_5.z - cb1_010w;
    float _135 = rsqrt(dot(float3(_131, _132, _133), float3(_131, _132, _133)));
    float _140 = dot(float3((_135 * _131), (_135 * _132), (_133 * _135)), float3(_122, _123, _124)) * 2.0f;
    float _168 = (PerMaterial_036 * exp2(log2((((((_135 * ((_131 + _133) + _132)) - (_140 * _124)) - (_140 * _122)) - (_140 * _123)) * 0.5770000219345093f) * float((bool)(bool)(frac(_80 * _67) > PerMaterial_028))) * PerMaterial_032)) * (1.0f - min(max(((_23 - PerMaterial_040) / (PerMaterial_044 - PerMaterial_040)), 0.0f), 1.0f));
    _173 = (_168 * _70);
    _174 = (_168 * _76);
    _175 = (_168 * _82);
  } else {
    _173 = 0.0f;
    _174 = 0.0f;
    _175 = 0.0f;
  }
  SV_Target.x = _173;
  SV_Target.y = _174;
  SV_Target.z = _175;
  SV_Target.w = (_23 / PerMaterial_044);
  return max(0, SV_Target);
}
