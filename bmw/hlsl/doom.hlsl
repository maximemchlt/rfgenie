cbuffer Inputs : register(b0)
{
    float4 _43_U[32] : packoffset(c0);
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

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _43_U[1].xy) - _43_U[1].z.xx) / (_43_U[1].xy - (2.0f * _43_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _76 = p.x > (-0.00999999977648258209228515625f);
    bool _83;
    if (_76)
    {
        _83 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _83 = _76;
    }
    bool _90;
    if (_83)
    {
        _90 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _90 = _83;
    }
    bool _96;
    if (_90)
    {
        _96 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _96 = _90;
    }
    if (_96)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _113 = color.w;
        float4 _115 = color;
        float3 _118 = _115.xyz / _113.xxx;
        color.x = _118.x;
        color.y = _118.y;
        color.z = _118.z;
    }
    return color;
}

float getEdgeMask(float2 uv, float fadeWidth)
{
    float mask = 1.0f;
    mask *= smoothstep(0.0f, 1.0f, clamp(uv.y / fadeWidth, 0.0f, 1.0f));
    mask *= smoothstep(0.0f, 1.0f, clamp((1.0f - uv.y) / fadeWidth, 0.0f, 1.0f));
    return mask;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _366;
    if (_43_U[0].x > 0.5f)
    {
        _366 = 0.89999997615814208984375f - _43_U[0].z;
    }
    else
    {
        _366 = _43_U[0].z;
    }
    float pixelateProgress = _366;
    float pixelSize = max(1.0f, ceil((_43_U[7].x * pixelateProgress) + 1.0f));
    float2 pixelGrid = pixelSize.xx / _43_U[1].xy;
    float2 texcoord = iTexCoord;
    texcoord.y = ((texcoord.y * _43_U[4].x) + 0.5f) - (_43_U[4].x * 0.5f);
    texcoord -= mod(iTexCoord, pixelGrid);
    texcoord += (pixelGrid * 0.5f);
    float hScale = (_43_U[5].x * _43_U[1].x) * 0.001000000047497451305389404296875f;
    float2 param = texcoord.xx * hScale;
    float _433 = simplex2DFractal(param);
    float _noise = (_433 * 2.0f) - 0.5f;
    float vScale = ((_43_U[6].x * _43_U[1].y) * 1.9999999494757503271102905273438e-05f) * _43_U[4].x;
    float _452;
    if (_43_U[0].x > 0.5f)
    {
        _452 = lerp((-vScale) - 1.0f, 0.0f, _43_U[0].z);
    }
    else
    {
        _452 = lerp(-vScale, 1.0f + vScale, _43_U[0].z);
    }
    float shiftProgress = _452;
    float shift = (_noise * vScale) + shiftProgress;
    if (_43_U[0].x > 0.5f)
    {
        texcoord.y -= ((0.5f * _43_U[4].x) * min(shift, 0.0f));
    }
    else
    {
        texcoord.y -= ((0.5f * _43_U[4].x) * max(shift, 0.0f));
    }
    float2 param_1 = texcoord;
    float4 oColor = getInputColor(param_1);
    float2 param_2 = iTexCoord;
    float param_3 = 0.100000001490116119384765625f;
    oColor.w *= getEdgeMask(param_2, param_3);
    float4 param_4 = oColor;
    setOutputColor(param_4);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
