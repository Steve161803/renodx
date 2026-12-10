Texture2D<float4> t6 : register(t6);

Texture2D<float4> t4 : register(t4);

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

SamplerState s6 : register(s6);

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
  float4 _29 = t6.Sample(s6, float2((((TEXCOORD_6.x / TEXCOORD_6.w) * 0.5f) + 0.5f), (0.5f - ((TEXCOORD_6.y / TEXCOORD_6.w) * 0.5f))));
  float4 _33 = t4.Sample(s4, float2(TEXCOORD_3.x, TEXCOORD_3.y));
  float _38 = (_33.x * 2.0f) + -1.0f;
  float _39 = (_33.y * 2.0f) + -1.0f;
  float _42 = sqrt(1.0f - dot(float2(_38, _39), float2(_38, _39)));
  float _43 = _38 * PerMaterial_000;
  float _45 = -0.0f - (PerMaterial_000 * _39);
  float _48 = mad(_42, TEXCOORD.x, mad(_45, TEXCOORD_2.x, (_43 * TEXCOORD_1.x)));
  float _51 = mad(_42, TEXCOORD.y, mad(_45, TEXCOORD_2.y, (_43 * TEXCOORD_1.y)));
  float _54 = mad(_42, TEXCOORD.z, mad(_45, TEXCOORD_2.z, (_43 * TEXCOORD_1.z)));
  float _56 = rsqrt(dot(float3(_48, _51, _54), float3(_48, _51, _54)));
  float _57 = -0.0f - TEXCOORD_5.z;
  float _205;
  float _206;
  float _207;
  if (!(((-0.10000000149011612f - TEXCOORD_5.z) / cb1_018y) > _29.x)) {
    float _80 = (floor(PerMaterial_012 * TEXCOORD_3.x) / PerMaterial_012) * 4.0f;
    float _81 = (floor(PerMaterial_012 * TEXCOORD_3.y) / PerMaterial_012) * 4.0f;
    float _86 = frac(abs(_80)) * 0.25f;
    float _87 = frac(abs(_81)) * 0.25f;
    float _94 = select((_80 >= 0.0f), _86, (-0.0f - _86)) + 3.0f;
    float _95 = select((_81 >= 0.0f), _87, (-0.0f - _87)) + 3.0f;
    float _98 = exp2(_94 * 4.263078689575195f);
    float _101 = frac(exp2(_95 * 0.4453665316104889f) * _98);
    float _107 = frac(exp2(_95 * 4.263078689575195f) * exp2(_94 * 1.4911707639694214f));
    float _111 = exp2(_95 * 1.4911707639694214f);
    float _113 = frac(_111 * exp2(_94 * 0.4453665316104889f));
    float _119 = (_101 * 2.0f) + -1.0f;
    float _120 = (_107 * 2.0f) + -1.0f;
    float _121 = (_113 * 2.0f) + -1.0f;
    float _136 = mad(_121, (PerInstance_000[2].x), mad(_120, (PerInstance_000[1].x), ((PerInstance_000[0].x) * _119)));
    float _139 = mad(_121, (PerInstance_000[2].y), mad(_120, (PerInstance_000[1].y), ((PerInstance_000[0].y) * _119)));
    float _142 = mad(_121, (PerInstance_000[2].z), mad(_120, (PerInstance_000[1].z), ((PerInstance_000[0].z) * _119)));
    float _144 = rsqrt(dot(float3(_136, _139, _142), float3(_136, _139, _142)));
    float _148 = (_144 * _136) + (_56 * _48);
    float _149 = (_144 * _139) + (_56 * _51);
    float _150 = (_144 * _142) + (_56 * _54);
    float _152 = rsqrt(dot(float3(_148, _149, _150), float3(_148, _149, _150)));
    float _153 = _148 * _152;
    float _154 = _149 * _152;
    float _155 = _150 * _152;
    float _162 = TEXCOORD_7.x - cb1_008w;
    float _163 = TEXCOORD_7.y - cb1_009w;
    float _164 = TEXCOORD_7.z - cb1_010w;
    float _166 = rsqrt(dot(float3(_162, _163, _164), float3(_162, _163, _164)));
    float _171 = dot(float3((_166 * _162), (_166 * _163), (_164 * _166)), float3(_153, _154, _155)) * 2.0f;
    float _200 = (PerMaterial_024 * exp2(log2((((((_166 * ((_162 + _164) + _163)) - (_171 * _155)) - (_171 * _153)) - (_171 * _154)) * 0.5770000219345093f) * float((bool)(bool)(frac(_111 * _98) > PerMaterial_016))) * PerMaterial_020)) * (1.0f - min(max(((_57 - PerMaterial_028) / (PerMaterial_032 - PerMaterial_028)), 0.0f), 1.0f));
    _205 = (_200 * _101);
    _206 = (_200 * _107);
    _207 = (_200 * _113);
  } else {
    _205 = 0.0f;
    _206 = 0.0f;
    _207 = 0.0f;
  }
  SV_Target.x = _205;
  SV_Target.y = _206;
  SV_Target.z = _207;
  SV_Target.w = (_57 / PerMaterial_032);
  return max(0, SV_Target);
}
