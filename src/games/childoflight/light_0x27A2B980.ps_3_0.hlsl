sampler2D TextureSampler1 : register(s1);
float4 ps_colorCorrection : register(c5);

float4 main(float2 texcoord : TEXCOORD) : COLOR
{
	float4 o;

	float4 r0;

	r0 = tex2D(TextureSampler1, texcoord);
	r0.xyz = r0.xyz * ps_colorCorrection.xyz;
	o.w = r0.w;
	o.xyz = r0.xyz * ps_colorCorrection.w;
	return o;
}
