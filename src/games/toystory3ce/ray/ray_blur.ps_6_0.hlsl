Texture2D<float4> rays : register(t0);
SamplerState linear_clamp : register(s0);

cbuffer BlurConstants : register(b0) {
  float2 texel_step;
  float operation;
};

float4 main(float2 uv : TEXCOORD0) : SV_Target {
  if (operation == 2.0f) {
    // Mix the native ray resolution with two progressively softer levels.
    float3 color = rays.SampleLevel(linear_clamp, uv, 0).rgb * 0.75f;
    color += rays.SampleLevel(linear_clamp, uv, 1).rgb * 0.20f;
    color += rays.SampleLevel(linear_clamp, uv, 2).rgb * 0.05f;
    return float4(color, 1.0f);
  }

  if (operation == 1.0f) {
    float3 color = rays.SampleLevel(linear_clamp, uv + texel_step, 0).rgb;
    color += rays.SampleLevel(linear_clamp, uv - texel_step, 0).rgb;
    color += rays.SampleLevel(linear_clamp, uv + texel_step * float2(1, -1), 0).rgb;
    color += rays.SampleLevel(linear_clamp, uv + texel_step * float2(-1, 1), 0).rgb;
    return float4(color * 0.25f, 1.0f);
  }

  // Nine Gaussian taps along one axis, paired into five bilinear fetches.
  float3 color = rays.SampleLevel(linear_clamp, uv, 0).rgb * 0.2270270270f;
  float2 offset = texel_step * 1.3846153846f;
  color += rays.SampleLevel(linear_clamp, uv + offset, 0).rgb * 0.3162162162f;
  color += rays.SampleLevel(linear_clamp, uv - offset, 0).rgb * 0.3162162162f;
  offset = texel_step * 3.2307692308f;
  color += rays.SampleLevel(linear_clamp, uv + offset, 0).rgb * 0.0702702703f;
  color += rays.SampleLevel(linear_clamp, uv - offset, 0).rgb * 0.0702702703f;
  return float4(color, 1.0f);
}
