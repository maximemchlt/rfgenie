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

float easeOutCubic(float t)
{
    float f = t - 1.0f;
    return ((f * f) * f) + 1.0f;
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
    float _150;
    if (_31_U[0].x > 0.5f)
    {
        _150 = _31_U[0].z;
    }
    else
    {
        _150 = 1.0f - _31_U[0].z;
    }
    float prog = _150;
    float _165;
    if (_31_U[6].x > 0.0f)
    {
        _165 = 1.0f;
    }
    else
    {
        _165 = smoothstep(0.0f, 0.1500000059604644775390625f, prog);
    }
    float fade = _165;
    if (_31_U[6].x > 1.0f)
    {
        prog = min(floor(prog * _31_U[6].x), _31_U[6].x - 1.0f) / (_31_U[6].x - 1.0f);
    }
    else
    {
        if (_31_U[6].x > 0.0f)
        {
            prog = 1.0f;
        }
    }
    float param = clamp(prog / 0.5f, 0.0f, 1.0f);
    float growProg = easeOutCubic(param);
    float scale = lerp(_31_U[5].x, 1.0f, growProg);
    float2 coords = ((iTexCoord - 0.5f.xx) / scale.xx) + 0.5f.xx;
    float2 param_1 = coords;
    float4 oColor = getInputColor(param_1);
    bool _226 = coords.x < 0.0f;
    bool _233;
    if (!_226)
    {
        _233 = coords.x > 1.0f;
    }
    else
    {
        _233 = _226;
    }
    bool _240;
    if (!_233)
    {
        _240 = coords.y < 0.0f;
    }
    else
    {
        _240 = _233;
    }
    bool _247;
    if (!_240)
    {
        _247 = coords.y > 1.0f;
    }
    else
    {
        _247 = _240;
    }
    if (_247)
    {
        oColor.w = 0.0f;
    }
    float tint = 1.0f - smoothstep(0.5f, 1.0f, prog);
    float4 _255 = oColor;
    float3 _266 = lerp(_255.xyz, _31_U[4].xyz, (_31_U[4].w * tint).xxx);
    oColor.x = _266.x;
    oColor.y = _266.y;
    oColor.z = _266.z;
    oColor.w *= (fade * lerp(0.60000002384185791015625f, 1.0f, growProg));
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
