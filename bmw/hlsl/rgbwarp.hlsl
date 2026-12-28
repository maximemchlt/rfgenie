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

float FadeInOut(float t, float power)
{
    float s = ((-1.0f) * pow(abs((t - 0.5f) / 0.5f), power)) + 1.0f;
    s = clamp(s, 0.0f, 1.0f);
    return s;
}

float getEdgeMask(float2 uv, float2 maxUV, float fadeWidth)
{
    float mask = 1.0f;
    if (!(_42_U[0].y > 0.5f))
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
    float padding = max(0.0f, _42_U[1].z - (fadePixels * offset));
    float2 uv = (iTexCoord * _42_U[1].xy) - padding.xx;
    float2 param = uv;
    float2 param_1 = _42_U[1].xy - (2.0f * padding).xx;
    float param_2 = fadePixels;
    return getEdgeMask(param, param_1, param_2);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _247;
    if (_42_U[0].x > 0.5f)
    {
        _247 = 1.0f - _42_U[0].z;
    }
    else
    {
        _247 = _42_U[0].z;
    }
    float progress = _247;
    float minSpeed = min(_42_U[5].x, min(_42_U[6].x, _42_U[7].x));
    float waveTime = lerp(0.100000001490116119384765625f, 0.89999997615814208984375f, minSpeed);
    float waveProgress = progress / waveTime;
    float t = iTexCoord.y;
    float offset = max(waveProgress - t, 0.0f);
    offset /= ((1.0f / waveTime) - 1.0f);
    offset *= (1.0f - waveTime);
    float2 param = iTexCoord + float2(0.0f, offset * ((_42_U[5].x - minSpeed) + 1.0f));
    float4 colorR = getInputColor(param);
    float2 param_1 = iTexCoord + float2(0.0f, offset * ((_42_U[6].x - minSpeed) + 1.0f));
    float4 colorG = getInputColor(param_1);
    float2 param_2 = iTexCoord + float2(0.0f, offset * ((_42_U[7].x - minSpeed) + 1.0f));
    float4 colorB = getInputColor(param_2);
    float4 oColor = float4(colorR.x, colorG.y, colorB.z, ((colorR.w + colorG.w) + colorB.w) / 3.0f);
    float param_3 = progress;
    float param_4 = 4.0f;
    float4 _362 = oColor;
    float3 _364 = _362.xyz * lerp(1.0f, _42_U[4].x, FadeInOut(param_3, param_4));
    oColor.x = _364.x;
    oColor.y = _364.y;
    oColor.z = _364.z;
    float param_5 = 30.0f;
    float param_6 = 1.0f;
    oColor.w *= getAbsoluteEdgeMask(param_5, param_6);
    float4 param_7 = oColor;
    setOutputColor(param_7);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
