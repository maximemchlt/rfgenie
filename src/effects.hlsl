// The corners of every effect, and the genie's picture. The other effects' shaders are in bmw/hlsl: their inputs are t1 and s1 too,
// and the first two numbers of TEXCOORD0.
Texture2D pic : register(t1);
SamplerState smp : register(s1);
struct V { float2 uv : TEXCOORD0; float alpha : ALPHA; float shade : SHADE; float4 pos : SV_Position; };

V vs(float2 pos : POSITION, float2 uv : TEXCOORD, float alpha : ALPHA, float shade : SHADE) {
    V v; v.pos = float4(pos, 0, 1); v.uv = uv; v.alpha = alpha; v.shade = shade; return v;
}

// (premultiplied)
float4 ps(V v) : SV_Target {
    float4 c = pic.Sample(smp, v.uv);
    return float4(min(c.rgb * v.shade, c.a), c.a) * v.alpha;
}
