void main(uint id : SV_VertexID, out float2 uv : TEXCOORD0, out float4 position : SV_Position) {
  uv = float2(id == 1, id == 2) * 2.0f;
  position = float4(uv * float2(2.0f, -2.0f) + float2(-1.0f, 1.0f), 0.0f, 1.0f);
}
