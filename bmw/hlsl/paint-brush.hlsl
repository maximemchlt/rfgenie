cbuffer Inputs : register(b0)
{
    float4 _32_U[32] : packoffset(c0);
};

Texture2D<float4> uTexture : register(t1);
SamplerState _uTexture_sampler : register(s1);
Texture2D<float4> uBrushTexture : register(t2);
SamplerState _uBrushTexture_sampler : register(s2);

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

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _32_U[1].xy) - _32_U[1].z.xx) / (_32_U[1].xy - (2.0f * _32_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _65 = p.x > (-0.00999999977648258209228515625f);
    bool _72;
    if (_65)
    {
        _72 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _72 = _65;
    }
    bool _79;
    if (_72)
    {
        _79 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _79 = _72;
    }
    bool _85;
    if (_79)
    {
        _85 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _85 = _79;
    }
    if (_85)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _102 = color.w;
        float4 _104 = color;
        float3 _107 = _104.xyz / _102.xxx;
        color.x = _107.x;
        color.y = _107.y;
        color.z = _107.z;
    }
    return color;
}

float getMask(float2 texCoord, float progress)
{
    float brush = uBrushTexture.SampleLevel(_uBrushTexture_sampler, texCoord, 0.0f)[int(_32_U[4].x - 1.0f)];
    if (_32_U[0].x > 0.5f)
    {
        return step(brush, progress);
    }
    return step(progress, brush);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float2 param = iTexCoord;
    float4 oColor = getInputColor(param);
    float2 param_1 = iTexCoord;
    float param_2 = _32_U[0].z;
    float mask = getMask(param_1, param_2);
    if (mask == 0.0f)
    {
        for (float i = 0.0f; i < 10.0f; i += 1.0f)
        {
            float2 shadowTexCoord = iTexCoord - float2(0.0f, (i * 0.02999999932944774627685546875f) / 10.0f);
            float2 param_3 = shadowTexCoord;
            float param_4 = _32_U[0].z;
            float shadowMask = getMask(param_3, param_4);
            float2 param_5 = shadowTexCoord;
            float shadowAlpha = ((1.0f - (i / 10.0f)) * shadowMask) * getInputColor(param_5).w;
            if (shadowAlpha > 0.0f)
            {
                oColor = float4(0.0f, 0.0f, 0.0f, shadowAlpha * 0.20000000298023223876953125f);
                break;
            }
            if (i == 9.0f)
            {
                oColor.w = 0.0f;
            }
        }
    }
    float4 param_6 = oColor;
    setOutputColor(param_6);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
