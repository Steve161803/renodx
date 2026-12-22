#include "./common.hlsli"

float4 UniformPixelVector_0 : register(c8);
float4 UniformPixelVector_1 : register(c9);
float4 UniformPixelVector_2 : register(c10);
float4 UniformPixelScalars_2 : register(c11);
sampler2D PixelUE_Texture2D_0 : register(s0);
sampler2D PixelUE_Texture2D_1 : register(s1);
sampler2D PixelUE_Texture2D_2 : register(s2);
sampler2D PixelUE_Texture2D_3 : register(s3);

struct PS_IN
{
	float2 texcoord : TEXCOORD;
	float4 texcoord7 : TEXCOORD7;
};

float4 main(PS_IN i) : COLOR
{
	float4 o;

	float4 r0;
	float4 r1;
	float4 r2;

	r0.xy = UniformPixelVector_2.xy + i.texcoord.xy;
	r0 = tex2D(PixelUE_Texture2D_3, r0);
	r0.yz = UniformPixelVector_1.xy + i.texcoord.xy;
	r1 = tex2D(PixelUE_Texture2D_3, r0.yzzw);
	r2 = tex2D(PixelUE_Texture2D_2, r0.yzzw);
	r0.yzw = (-r2.xxyz + 1).yzw;
	r0.x = r0.x * r1.x;
	r0.x = r0.x * 10;
    r1.x = pow(abs(r0.x), UniformPixelScalars_2.z);
    r0.x = abs(r0.x) + -9.99999997e-007;
    r2 = tex2D(PixelUE_Texture2D_0, i.texcoord);
    r1.yzw = (r2.xyzx * float4(1, 1, 1.39999998, 3)).yzw;
	r1.x = r1.w * r1.x;
	r1.x = r1.x * UniformPixelScalars_2.w;
	o.w = (r0.x >= 0) ? r1.x : 0;
	r2 = tex2D(PixelUE_Texture2D_1, i.texcoord);
	r1.yz = (r1.xyzw * r2.xyzw).yz;
	r1.x = 0;
	r1.xyz = r1.xyz * 6;
	r2 = tex2D(PixelUE_Texture2D_2, i.texcoord);
	r0.x = -r2.y + 1;
	r0.xyz = r0.yzw * r0.x;
	r2.xyz = r0.xyz * float3(0, 10, 12) + -r1.xyz;
	r0.xyz = r0.xyz * r2.xyz + r1.xyz;
	r0.xyz = r0.xyz + UniformPixelVector_0.xyz;
	r1.xyz = min(r0.xyz, 4);
	o.xyz = r1.xyz * i.texcoord7.w + i.texcoord7.xyz;
	return saturate(o);
}
