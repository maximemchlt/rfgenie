cbuffer Inputs : register(b0)
{
    float4 _31_U[32] : packoffset(c0);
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

float easeOutQuad(float x)
{
    return ((-1.0f) * x) * (x - 2.0f);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _31_U[1].xy) - _31_U[1].z.xx) / (_31_U[1].xy - (2.0f * _31_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _64 = p.x > (-0.00999999977648258209228515625f);
    bool _71;
    if (_64)
    {
        _71 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _71 = _64;
    }
    bool _78;
    if (_71)
    {
        _78 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _78 = _71;
    }
    bool _84;
    if (_78)
    {
        _84 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _84 = _78;
    }
    if (_84)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _101 = color.w;
        float4 _103 = color;
        float3 _106 = _103.xyz / _101.xxx;
        color.x = _106.x;
        color.y = _106.y;
        color.z = _106.z;
    }
    return color;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float param = _31_U[0].z;
    float progress = easeOutQuad(param);
    float _151;
    if (_31_U[0].x > 0.5f)
    {
        _151 = 1.0f - progress;
    }
    else
    {
        _151 = progress;
    }
    progress = _151;
    float2 coords = (iTexCoord * 2.0f) - 1.0f.xx;
    coords /= lerp(1.0f, _31_U[4].x, progress).xx;
    coords.y /= lerp(1.0f, 1.0f - (0.20000000298023223876953125f * _31_U[5].x), progress);
    coords.x /= lerp(1.0f, 1.0f - ((0.100000001490116119384765625f * _31_U[6].x) * coords.y), progress);
    coords.y += (_31_U[7].x * progress);
    coords = (coords * 0.5f) + 0.5f.xx;
    float2 param_1 = coords;
    float4 oColor = getInputColor(param_1);
    float _223;
    if (_31_U[0].x > 0.5f)
    {
        _223 = _31_U[0].z;
    }
    else
    {
        _223 = pow(1.0f - _31_U[0].z, 2.0f);
    }
    oColor.w *= _223;
    float4 param_2 = oColor;
    setOutputColor(param_2);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
