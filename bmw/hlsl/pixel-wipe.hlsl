cbuffer Inputs : register(b0)
{
    float4 _42_U[32] : packoffset(c0);
};

Texture2D<float4> uTexture : register(t1);
SamplerState _uTexture_sampler : register(s1);

static float4 outputColor;
static float2 iTexCoord;

struct SPIRV_Cross_Input
{
    float2 iTexCoord : TEXCOORD0;
};

struct SPIRV_Cross_Output
{
    float4 outputColor : SV_Target0;
};

float mod(float x, float y)
{
    return x - y * floor(x / y);
}

float2 mod(float2 x, float2 y)
{
    return x - y * floor(x / y);
}

float3 mod(float3 x, float3 y)
{
    return x - y * floor(x / y);
}

float4 mod(float4 x, float4 y)
{
    return x - y * floor(x / y);
}

float easeOutQuad(float x)
{
    return ((-1.0f) * x) * (x - 2.0f);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _42_U[1].xy) - _42_U[1].z.xx) / (_42_U[1].xy - (2.0f * _42_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _75 = p.x > (-0.00999999977648258209228515625f);
    bool _82;
    if (_75)
    {
        _82 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _82 = _75;
    }
    bool _89;
    if (_82)
    {
        _89 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _89 = _82;
    }
    bool _95;
    if (_89)
    {
        _95 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _95 = _89;
    }
    if (_95)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _112 = color.w;
        float4 _114 = color;
        float3 _117 = _114.xyz / _112.xxx;
        color.x = _117.x;
        color.y = _117.y;
        color.z = _117.z;
    }
    return color;
}

float2 hash22(float2 p)
{
    float3 p3 = frac(p.xyx * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xx + p3.yz) * p3.zy);
}

float simplex2D(float2 p)
{
    float2 i = floor(p + ((p.x + p.y) * 0.3660254180431365966796875f).xx);
    float2 a = (p - i) + ((i.x + i.y) * 0.211324870586395263671875f).xx;
    float m = step(a.y, a.x);
    float2 o = float2(m, 1.0f - m);
    float2 b = (a - o) + 0.211324870586395263671875f.xx;
    float2 c = (a - 1.0f.xx) + 0.42264974117279052734375f.xx;
    float3 h = max(0.5f.xxx - float3(dot(a, a), dot(b, b), dot(c, c)), 0.0f.xxx);
    float2 param = i + 0.0f.xx;
    float2 param_1 = i + o;
    float2 param_2 = i + 1.0f.xx;
    float3 n = (((h * h) * h) * h) * float3(dot(a, (-1.0f).xx + (hash22(param) * 2.0f)), dot(b, (-1.0f).xx + (hash22(param_1) * 2.0f)), dot(c, (-1.0f).xx + (hash22(param_2) * 2.0f)));
    return 0.5f + (0.5f * dot(n, 70.0f.xxx));
}

float simplex2DFractal(inout float2 p)
{
    float2x2 m = float2x2(float2(1.60000002384185791015625f, 1.2000000476837158203125f), float2(-1.2000000476837158203125f, 1.60000002384185791015625f));
    float2 param = p;
    float f = 0.5f * simplex2D(param);
    p = mul(p, m);
    float2 param_1 = p;
    f += (0.25f * simplex2D(param_1));
    p = mul(p, m);
    float2 param_2 = p;
    f += (0.125f * simplex2D(param_2));
    p = mul(p, m);
    float2 param_3 = p;
    f += (0.0625f * simplex2D(param_3));
    p = mul(p, m);
    return f;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float circle = length(iTexCoord - _42_U[5].xy);
    float param = _42_U[0].z;
    float progress = easeOutQuad(param);
    progress = ((((1.0f - progress) * 2.0f) - 1.0f) + circle) / 1.0f;
    progress = smoothstep(0.0f, 1.0f, progress);
    float _374;
    if (_42_U[0].x > 0.5f)
    {
        _374 = progress;
    }
    else
    {
        _374 = 1.0f - progress;
    }
    progress = _374;
    float pixelSize = ceil((_42_U[4].x * progress) + 1.0f);
    float2 pixelGrid = pixelSize.xx / _42_U[1].xy;
    float2 texcoord = (iTexCoord - mod(iTexCoord, pixelGrid)) + (pixelGrid * 0.5f);
    float2 param_1 = texcoord;
    float4 oColor = getInputColor(param_1);
    float2 param_2 = (texcoord * _42_U[1].xy) / 20.0f.xx;
    float _420 = simplex2DFractal(param_2);
    float random = (_420 * 1.5f) - 0.25f;
    if (progress > random)
    {
        oColor.w *= max(0.0f, 1.0f - ((progress - random) * 10.0f));
    }
    float4 param_3 = oColor;
    setOutputColor(param_3);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
