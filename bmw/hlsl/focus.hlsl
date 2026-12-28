cbuffer Inputs : register(b0)
{
    float4 _40_U[32] : packoffset(c0);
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

float easeInOutSine(float t)
{
    return (-0.5f) * (cos(3.1415927410125732421875f * t) - 1.0f);
}

float easeInOutCubic(float t)
{
    float _202;
    if (t < 0.5f)
    {
        _202 = ((4.0f * t) * t) * t;
    }
    else
    {
        _202 = (((t - 1.0f) * ((2.0f * t) - 2.0f)) * ((2.0f * t) - 2.0f)) + 1.0f;
    }
    return _202;
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _40_U[1].xy) - _40_U[1].z.xx) / (_40_U[1].xy - (2.0f * _40_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _73 = p.x > (-0.00999999977648258209228515625f);
    bool _80;
    if (_73)
    {
        _80 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _80 = _73;
    }
    bool _87;
    if (_80)
    {
        _87 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _87 = _80;
    }
    bool _93;
    if (_87)
    {
        _93 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _93 = _87;
    }
    if (_93)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _110 = color.w;
        float4 _112 = color;
        float3 _115 = _112.xyz / _110.xxx;
        color.x = _115.x;
        color.y = _115.y;
        color.z = _115.z;
    }
    return color;
}

float4 getBlurredInputColor(float2 uv, float radius, float samples)
{
    float4 color = 0.0f.xxxx;
    for (float d = 0.0f; d < 6.283185482025146484375f; d += 0.418879032135009765625f)
    {
        for (float s = 0.0f; s < 1.0f; s += (1.0f / samples))
        {
            float2 offset = ((float2(cos(d), sin(d)) * radius) * (1.0f - s)) / _40_U[1].xy;
            float2 param = uv + offset;
            color += getInputColor(param);
        }
    }
    return (color / samples.xxxx) / 15.0f.xxxx;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _240;
    if (_40_U[0].x > 0.5f)
    {
        _240 = _40_U[0].z;
    }
    else
    {
        _240 = 1.0f - _40_U[0].z;
    }
    float progl = _240;
    float param = progl;
    float easedProgressBlur = easeInOutSine(param);
    float param_1 = progl;
    float easedProgressAlpha = easeInOutCubic(param_1);
    float blurAmount = lerp(_40_U[4].x, 0.0f, easedProgressBlur);
    float2 param_2 = iTexCoord;
    float param_3 = blurAmount;
    float param_4 = _40_U[5].x;
    float4 texColor = getBlurredInputColor(param_2, param_3, param_4);
    float alpha = easedProgressAlpha;
    texColor.w *= alpha;
    float4 param_5 = texColor;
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
