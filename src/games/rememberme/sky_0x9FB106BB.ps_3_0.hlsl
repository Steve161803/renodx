#include "./common.hlsli"

float4 UniformPixelVector_0 : register(c0);
float4 MinZ_MaxZRatio : register(c2);
sampler2D PixelTexture2D_0 : register(s0);

struct PS_IN
{
	float4 texcoord5 : TEXCOORD5;
	float2 texcoord : TEXCOORD;
};

float4 main(PS_IN i) : COLOR
{
	float4 o;

	float4 r0;
	float3 r1;
	float3 r2;

	r0 = tex2D(PixelTexture2D_0, i.texcoord);
	r1.xyz = r0.xyz + -0.972000003;
	r2.xyz = r0.xyz * -1.02750003 + 1;
	r0.xyz = r0.xyz * 0.226050004;
	r1.xyz = (r1.xyz >= 0) ? 0.00126997079 : r2.xyz;
	r2.x = 1 / r1.x;
	r2.y = 1 / r1.y;
    r2.z = 1 / r1.z;
	float3 sky = r0.rgb * r2.rgb;
	if (RENODX_TONE_MAP_TYPE > 0.f) {
      const float shoulder_start = 1.f;
	  const float shoulder_ceiling = 2.f;
	  const float shoulder_span = 2.f * (shoulder_ceiling - shoulder_start);
	  const float3 shoulder = saturate((sky - shoulder_start) / shoulder_span);
	  sky = min(sky, shoulder_start) + (shoulder_span * shoulder) * (1.f - 0.5f * shoulder);
	}
    o.rgb = sky + UniformPixelVector_0.rgb;
    // o.xyz = r0.xyz * r2.xyz + UniformPixelVector_0.xyz;
	r0.x = 1 / i.texcoord5.w;
	o.w = MinZ_MaxZRatio.x * r0.x + MinZ_MaxZRatio.y;
	return o;
}
