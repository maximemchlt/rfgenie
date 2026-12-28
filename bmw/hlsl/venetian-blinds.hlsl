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

float getSlatProgress(float index, float prog)
{
    float total = min(_43_U[5].x, 0.949999988079071044921875f);
    float delay = (index / max(_43_U[4].x - 1.0f, 1.0f)) * total;
    return clamp((prog - delay) / (1.0f - total), 0.0f, 1.0f);
}

float easeInOutCubic(float t)
{
    float _149;
    if (t < 0.5f)
    {
        _149 = ((4.0f * t) * t) * t;
    }
    else
    {
        _149 = (((t - 1.0f) * ((2.0f * t) - 2.0f)) * ((2.0f * t) - 2.0f)) + 1.0f;
    }
    return _149;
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

float4 getSlatColor(float index, float local, float height, float t)
{
    float limit = 0.5f * height;
    if (abs(local) >= limit)
    {
        return 0.0f.xxxx;
    }
    float turn = sqrt(1.0f - (height * height));
    float rel = local / max(limit, 0.00999999977648258209228515625f);
    float x = iTexCoord.x;
    if (_43_U[6].x > 0.5f)
    {
        float shrink = (0.20000000298023223876953125f * turn) * ((0.5f * rel) + 0.5f);
        x = 0.5f + ((x - 0.5f) / (1.0f - shrink));
        if ((x < 0.0f) || (x > 1.0f))
        {
            return 0.0f.xxxx;
        }
    }
    float y = ((index + 0.5f) + (local / max(height, 0.0199999995529651641845703125f))) / _43_U[4].x;
    float2 param = float2(x, y);
    float4 color = getInputColor(param);
    float4 _283 = color;
    float3 _285 = _283.xyz * ((1.0f - (turn * 0.550000011920928955078125f)) - ((turn * 0.25f) * rel));
    color.x = _285.x;
    color.y = _285.y;
    color.z = _285.z;
    float4 _299 = color;
    float3 _302 = _299.xyz + ((smoothstep(0.800000011920928955078125f, 1.0f, abs(rel)) * turn) * 0.25f).xxx;
    color.x = _302.x;
    color.y = _302.y;
    color.z = _302.z;
    float edge = 1.0f - smoothstep(limit - 0.02999999932944774627685546875f, limit, abs(local));
    color.w *= lerp(1.0f, edge, smoothstep(0.0f, 0.0500000007450580596923828125f, t));
    return color;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _334;
    if (_43_U[0].x > 0.5f)
    {
        _334 = 1.0f - _43_U[0].z;
    }
    else
    {
        _334 = _43_U[0].z;
    }
    float prog = _334;
    float pos = iTexCoord.y * _43_U[4].x;
    if (!(_43_U[7].x > 0.5f))
    {
        float index = floor(pos);
        float param = index;
        float param_1 = prog;
        float t = getSlatProgress(param, param_1);
        float param_2 = t;
        float height = cos(easeInOutCubic(param_2) * 1.5707962512969970703125f);
        float param_3 = index;
        float param_4 = frac(pos) - 0.5f;
        float param_5 = height;
        float param_6 = t;
        float4 oColor = getSlatColor(param_3, param_4, param_5, param_6);
        oColor.w *= (1.0f - smoothstep(0.920000016689300537109375f, 1.0f, t));
        float4 param_7 = oColor;
        setOutputColor(param_7);
        return;
    }
    float fold = clamp(prog / 0.87999999523162841796875f, 0.0f, 1.0f);
    float4 oColor_1 = 0.0f.xxxx;
    for (int i = 0; i < 15; i++)
    {
        float index_1 = float(i);
        if (index_1 >= _43_U[4].x)
        {
            break;
        }
        float param_8 = index_1;
        float param_9 = fold;
        float t_1 = getSlatProgress(param_8, param_9);
        float param_10 = t_1;
        float e = easeInOutCubic(param_10);
        float height_1 = lerp(1.0f, 0.2199999988079071044921875f, e);
        float center = lerp(index_1 + 0.5f, 0.10999999940395355224609375f, e);
        float local = pos - center;
        if (abs(local) < (0.5f * height_1))
        {
            float param_11 = index_1;
            float param_12 = local;
            float param_13 = height_1;
            float param_14 = t_1;
            oColor_1 = getSlatColor(param_11, param_12, param_13, param_14);
            break;
        }
    }
    oColor_1.w *= (1.0f - smoothstep(0.87999999523162841796875f, 1.0f, prog));
    float4 param_15 = oColor_1;
    setOutputColor(param_15);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
