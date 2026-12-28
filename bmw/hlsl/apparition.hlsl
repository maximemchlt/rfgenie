cbuffer Inputs : register(b0)
{
    float4 _33_U[32] : packoffset(c0);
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

float2 whirl(float2 coords, float warping, float rotation)
{
    float angle = (pow(1.0f - length(coords), 2.0f) * warping) + rotation;
    float s = sin(angle);
    float c = cos(angle);
    return float2(dot(coords, float2(c, -s)), dot(coords, float2(s, c)));
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _33_U[1].xy) - _33_U[1].z.xx) / (_33_U[1].xy - (2.0f * _33_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _66 = p.x > (-0.00999999977648258209228515625f);
    bool _73;
    if (_66)
    {
        _73 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _73 = _66;
    }
    bool _80;
    if (_73)
    {
        _80 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _80 = _73;
    }
    bool _86;
    if (_80)
    {
        _86 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _86 = _80;
    }
    if (_86)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _103 = color.w;
        float4 _105 = color;
        float3 _108 = _105.xyz / _103.xxx;
        color.x = _108.x;
        color.y = _108.y;
        color.z = _108.z;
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
    float _170;
    if (_33_U[0].x > 0.5f)
    {
        _170 = 1.0f - _33_U[0].z;
    }
    else
    {
        _170 = _33_U[0].z;
    }
    float progress = _170;
    float2 center = (_33_U[4].xy * _33_U[8].x) + (0.5f * (1.0f - _33_U[8].x)).xx;
    float2 coords = ((iTexCoord * 2.0f) - 0.5f.xx) - center;
    coords.x += (((progress * 0.0500000007450580596923828125f) * _33_U[5].x) * sin(((progress + _33_U[4].x) * (1.0f + _33_U[4].x)) * _33_U[5].x));
    coords.y += (((progress * 0.0500000007450580596923828125f) * _33_U[5].x) * cos(((progress + _33_U[4].y) * (1.0f + _33_U[4].y)) * _33_U[5].x));
    float dist = length(coords) / 1.41421353816986083984375f;
    coords += ((((coords * progress) / dist.xx) * 0.5f) * _33_U[7].x);
    float2 param = coords;
    float param_1 = _33_U[6].x * progress;
    float param_2 = 0.0f;
    coords = whirl(param, param_1, param_2);
    float2 param_3 = coords + center;
    float4 oColor = getInputColor(param_3);
    oColor.w *= (1.0f - progress);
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
