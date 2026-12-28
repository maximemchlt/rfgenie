cbuffer Inputs : register(b0)
{
    float4 _54_U[32] : packoffset(c0);
};

Texture2D<float4> uTexture : register(t1);
SamplerState _uTexture_sampler : register(s1);
Texture2D<float4> uFontTexture : register(t2);
SamplerState _uFontTexture_sampler : register(s2);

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

float getEdgeMask(float2 uv, float2 maxUV, float fadeWidth)
{
    float mask = 1.0f;
    if (!(_54_U[0].y > 0.5f))
    {
        mask *= smoothstep(0.0f, 1.0f, clamp(uv.x / fadeWidth, 0.0f, 1.0f));
        mask *= smoothstep(0.0f, 1.0f, clamp(uv.y / fadeWidth, 0.0f, 1.0f));
        mask *= smoothstep(0.0f, 1.0f, clamp((maxUV.x - uv.x) / fadeWidth, 0.0f, 1.0f));
        mask *= smoothstep(0.0f, 1.0f, clamp((maxUV.y - uv.y) / fadeWidth, 0.0f, 1.0f));
    }
    return mask;
}

float getAbsoluteEdgeMask(float fadePixels, float offset)
{
    float padding = max(0.0f, _54_U[1].z - (fadePixels * offset));
    float2 uv = (iTexCoord * _54_U[1].xy) - padding.xx;
    float2 param = uv;
    float2 param_1 = _54_U[1].xy - (2.0f * padding).xx;
    float param_2 = fadePixels;
    return getEdgeMask(param, param_1, param_2);
}

float2 getRain(float2 fragCoord)
{
    float column = iTexCoord.x * _54_U[1].x;
    column -= mod(column, _54_U[6].x);
    float delay = frac(sin(column) * 78.233001708984375f) * lerp(0.0f, 1.0f, _54_U[7].x);
    float speed = (frac(cos(column) * 12.9890003204345703125f) * lerp(0.0f, 0.300000011920928955078125f, _54_U[7].x)) + 1.5f;
    float distToDrop = (((_54_U[0].z * 2.0f) - delay) * speed) - iTexCoord.y;
    float _420;
    if (distToDrop >= 0.0f)
    {
        _420 = exp((-distToDrop) / 0.20000000298023223876953125f);
    }
    else
    {
        _420 = 0.0f;
    }
    float rainAlpha = _420;
    float windowAlpha = 1.0f - (clamp(_54_U[1].y * distToDrop, 0.0f, 150.0f) / 150.0f);
    float param = 30.0f;
    float param_1 = 0.5f;
    rainAlpha *= getAbsoluteEdgeMask(param, param_1);
    float shorten = frac(sin(column + 42.0f) * 33.423000335693359375f) * lerp(0.0f, _54_U[8].x * 0.25f, _54_U[7].x);
    rainAlpha *= smoothstep(0.0f, 1.0f, clamp(iTexCoord.y / shorten, 0.0f, 1.0f));
    rainAlpha *= smoothstep(0.0f, 1.0f, clamp((1.0f - iTexCoord.y) / shorten, 0.0f, 1.0f));
    if (_54_U[0].x > 0.5f)
    {
        windowAlpha = 1.0f - windowAlpha;
    }
    return float2(rainAlpha, windowAlpha);
}

float2 hash22(float2 p)
{
    float3 p3 = frac(p.xyx * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xx + p3.yz) * p3.zy);
}

float getText(float2 fragCoord)
{
    float2 pixelCoords = fragCoord * _54_U[1].xy;
    float2 uv = mod(pixelCoords, _54_U[6].x.xx) / _54_U[6].x.xx;
    float2 block = (pixelCoords / _54_U[6].x.xx) - uv;
    float2 param = block;
    float2 param_1 = floor(((hash22(param) * float2(12.98980045318603515625f, 78.233001708984375f)) + ((2.0f * _54_U[0].z) * _54_U[0].w).xx) + 42.254001617431640625f.xx);
    uv += floor(hash22(param_1) * 16.0f);
    return uFontTexture.SampleLevel(_uFontTexture_sampler, uv / 16.0f.xx, 0.0f).x;
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _54_U[1].xy) - _54_U[1].z.xx) / (_54_U[1].xy - (2.0f * _54_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _87 = p.x > (-0.00999999977648258209228515625f);
    bool _94;
    if (_87)
    {
        _94 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _94 = _87;
    }
    bool _101;
    if (_94)
    {
        _101 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _101 = _94;
    }
    bool _107;
    if (_101)
    {
        _107 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _107 = _101;
    }
    if (_107)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _124 = color.w;
        float4 _126 = color;
        float3 _129 = _126.xyz / _124.xxx;
        color.x = _129.x;
        color.y = _129.y;
        color.z = _129.z;
    }
    return color;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _159 = under.w == 0.0f;
    bool _165;
    if (_159)
    {
        _165 = over.w == 0.0f;
    }
    else
    {
        _165 = _159;
    }
    if (_165)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float2 coords = iTexCoord;
    coords.y = (coords.y * (_54_U[8].x + 1.0f)) - (_54_U[8].x * 0.5f);
    float2 param = coords;
    float2 rainMask = getRain(param);
    float2 param_1 = coords;
    float textMask = getText(param_1);
    float2 param_2 = coords;
    float4 oColor = getInputColor(param_2);
    oColor.w *= rainMask.y;
    float finalFade = 1.0f - clamp((_54_U[0].z - 0.800000011920928955078125f) / 0.20000000298023223876953125f, 0.0f, 1.0f);
    float rainAlpha = finalFade * rainMask.x;
    float4 text = float4(lerp(_54_U[4].xyz, _54_U[5].xyz, min(1.0f, pow(rainAlpha + 0.100000001490116119384765625f, 4.0f)).xxx), rainAlpha * textMask);
    float4 param_3 = oColor;
    float4 param_4 = text;
    oColor = alphaOver(param_3, param_4);
    float4 param_5 = oColor;
    setOutputColor(param_5);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
