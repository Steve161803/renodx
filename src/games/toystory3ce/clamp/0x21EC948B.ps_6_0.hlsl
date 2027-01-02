Texture2D<float4> t7 : register(t7);

Texture2D<float4> t4 : register(t4);

cbuffer cb2 : register(b2) {
  float cb2_000w : packoffset(c000.w);
  float cb2_005x : packoffset(c005.x);
  float cb2_005y : packoffset(c005.y);
  float cb2_005z : packoffset(c005.z);
  float cb2_005w : packoffset(c005.w);
  float cb2_006x : packoffset(c006.x);
  float cb2_006y : packoffset(c006.y);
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
};

SamplerState s7 : register(s7);

SamplerState s4 : register(s4);

float4 main(
  linear float3 TEXCOORD : TEXCOORD,
  linear float3 TEXCOORD_1 : TEXCOORD1,
  linear float3 TEXCOORD_2 : TEXCOORD2,
  linear float2 TEXCOORD_3 : TEXCOORD3,
  linear float3 TEXCOORD_4 : TEXCOORD4,
  linear float3 TEXCOORD_5 : TEXCOORD5,
  linear float4 TEXCOORD_6 : TEXCOORD6,
  linear float4 TEXCOORD_7 : TEXCOORD7,
  noperspective float4 SV_Position : SV_Position
) : SV_Target {
  float4 SV_Target;
  float4 _29 = t7.Sample(s7, float2((((TEXCOORD_6.x / TEXCOORD_6.w) * 0.5f) + 0.5f), (0.5f - ((TEXCOORD_6.y / TEXCOORD_6.w) * 0.5f))));
  float4 _33 = t4.Sample(s4, float2(TEXCOORD_3.x, TEXCOORD_3.y));
  float _38 = (_33.x * 2.0f) + -1.0f;
  float _39 = (_33.y * 2.0f) + -1.0f;
  float _42 = sqrt(1.0f - dot(float2(_38, _39), float2(_38, _39)));
  float _43 = _38 * cb2_000w;
  float _45 = -0.0f - (cb2_000w * _39);
  float _48 = mad(_42, TEXCOORD.x, mad(_45, TEXCOORD_2.x, (_43 * TEXCOORD_1.x)));
  float _51 = mad(_42, TEXCOORD.y, mad(_45, TEXCOORD_2.y, (_43 * TEXCOORD_1.y)));
  float _54 = mad(_42, TEXCOORD.z, mad(_45, TEXCOORD_2.z, (_43 * TEXCOORD_1.z)));
  float _56 = rsqrt(dot(float3(_48, _51, _54), float3(_48, _51, _54)));
  float _57 = -0.0f - TEXCOORD_5.z;
  float _205;
  float _206;
  float _207;
  if (!(((-0.10000000149011612f - TEXCOORD_5.z) / cb1_018y) > _29.x)) {
    float _81 = (floor(cb2_005x * TEXCOORD_3.x) / cb2_005x) * 4.0f;
    float _82 = (floor(cb2_005x * TEXCOORD_3.y) / cb2_005x) * 4.0f;
    float _87 = frac(abs(_81)) * 0.25f;
    float _88 = frac(abs(_82)) * 0.25f;
    float _95 = select((_81 >= 0.0f), _87, (-0.0f - _87)) + 3.0f;
    float _96 = select((_82 >= 0.0f), _88, (-0.0f - _88)) + 3.0f;
    float _99 = exp2(_95 * 4.263078689575195f);
    float _102 = frac(exp2(_96 * 0.4453665316104889f) * _99);
    float _108 = frac(exp2(_96 * 4.263078689575195f) * exp2(_95 * 1.4911707639694214f));
    float _112 = exp2(_96 * 1.4911707639694214f);
    float _114 = frac(_112 * exp2(_95 * 0.4453665316104889f));
    float _120 = (_102 * 2.0f) + -1.0f;
    float _121 = (_108 * 2.0f) + -1.0f;
    float _122 = (_114 * 2.0f) + -1.0f;
    float _137 = mad(_122, (PerInstance_000[2].x), mad(_121, (PerInstance_000[1].x), ((PerInstance_000[0].x) * _120)));
    float _140 = mad(_122, (PerInstance_000[2].y), mad(_121, (PerInstance_000[1].y), ((PerInstance_000[0].y) * _120)));
    float _143 = mad(_122, (PerInstance_000[2].z), mad(_121, (PerInstance_000[1].z), ((PerInstance_000[0].z) * _120)));
    float _145 = rsqrt(dot(float3(_137, _140, _143), float3(_137, _140, _143)));
    float _149 = (_145 * _137) + (_56 * _48);
    float _150 = (_145 * _140) + (_56 * _51);
    float _151 = (_145 * _143) + (_56 * _54);
    float _153 = rsqrt(dot(float3(_149, _150, _151), float3(_149, _150, _151)));
    float _154 = _149 * _153;
    float _155 = _150 * _153;
    float _156 = _151 * _153;
    float _163 = TEXCOORD_7.x - cb1_008w;
    float _164 = TEXCOORD_7.y - cb1_009w;
    float _165 = TEXCOORD_7.z - cb1_010w;
    float _167 = rsqrt(dot(float3(_163, _164, _165), float3(_163, _164, _165)));
    float _172 = dot(float3((_167 * _163), (_167 * _164), (_165 * _167)), float3(_154, _155, _156)) * 2.0f;
    float _200 = (cb2_005w * exp2(log2((((((_167 * ((_163 + _165) + _164)) - (_172 * _156)) - (_172 * _154)) - (_172 * _155)) * 0.5770000219345093f) * float((bool)(bool)(frac(_112 * _99) > cb2_005y))) * cb2_005z)) * (1.0f - min(max(((_57 - cb2_006x) / (cb2_006y - cb2_006x)), 0.0f), 1.0f));
    _205 = (_200 * _102);
    _206 = (_200 * _108);
    _207 = (_200 * _114);
  } else {
    _205 = 0.0f;
    _206 = 0.0f;
    _207 = 0.0f;
  }
  SV_Target.x = _205;
  SV_Target.y = _206;
  SV_Target.z = _207;
  SV_Target.w = (_57 / cb2_006y);
  return max(0, SV_Target);
}
