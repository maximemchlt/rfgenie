cbuffer Inputs : register(b0)
{
    float4 _26_U[32] : packoffset(c0);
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

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _26_U[1].xy) - _26_U[1].z.xx) / (_26_U[1].xy - (2.0f * _26_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _60 = p.x > (-0.00999999977648258209228515625f);
    bool _67;
    if (_60)
    {
        _67 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _67 = _60;
    }
    bool _74;
    if (_67)
    {
        _74 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _74 = _67;
    }
    bool _80;
    if (_74)
    {
        _80 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _80 = _74;
    }
    if (_80)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _97 = color.w;
        float4 _99 = color;
        float3 _102 = _99.xyz / _97.xxx;
        color.x = _102.x;
        color.y = _102.y;
        color.z = _102.z;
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
    float _135;
    if (_26_U[0].x > 0.5f)
    {
        _135 = 1.0f - _26_U[0].z;
    }
    else
    {
        _135 = _26_U[0].z;
    }
    float progress = smoothstep(0.0f, 1.0f, _135);
    float pixelSize = ceil((_26_U[4].x * progress) + 1.0f);
    float2 pixelGrid = pixelSize.xx / _26_U[1].xy;
    float2 texcoord = (iTexCoord - mod(iTexCoord, pixelGrid)) + (pixelGrid * 0.5f);
    float2 param = texcoord;
    float4 oColor = getInputColor(param);
    float2 down = float2(0.0f, 1.0f);
    float2 fragDir = normalize(texcoord - 0.5f.xx);
    float angle = (0.5f * acos(dot(down, fragDir))) / 3.1415927410125732421875f;
    if (fragDir.x < 0.0f)
    {
        angle = 1.0f - angle;
    }
    float threshold = mod(angle * _26_U[5].x, 1.0f);
    if (progress > threshold)
    {
        oColor.w = 0.0f;
    }
    float4 param_1 = oColor;
    setOutputColor(param_1);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
