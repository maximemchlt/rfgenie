cbuffer Inputs : register(b0)
{
    float4 _36_U[32] : packoffset(c0);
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
    float2 p = ((coords * _36_U[1].xy) - _36_U[1].z.xx) / (_36_U[1].xy - (2.0f * _36_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _69 = p.x > (-0.00999999977648258209228515625f);
    bool _76;
    if (_69)
    {
        _76 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _76 = _69;
    }
    bool _83;
    if (_76)
    {
        _83 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _83 = _76;
    }
    bool _89;
    if (_83)
    {
        _89 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _89 = _83;
    }
    if (_89)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _106 = color.w;
        float4 _108 = color;
        float3 _111 = _108.xyz / _106.xxx;
        color.x = _111.x;
        color.y = _111.y;
        color.z = _111.z;
    }
    return color;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _141 = under.w == 0.0f;
    bool _147;
    if (_141)
    {
        _147 = over.w == 0.0f;
    }
    else
    {
        _147 = _141;
    }
    if (_147)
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
    float _191;
    if (_36_U[0].x > 0.5f)
    {
        float param = _36_U[0].z;
        _191 = 1.0f - easeOutQuad(param);
    }
    else
    {
        float param_1 = _36_U[0].z;
        _191 = easeOutQuad(param_1);
    }
    float prog = _191;
    float scale = (1.0f / lerp(1.0f, _36_U[5].x, prog)) - 1.0f;
    float2 coords = iTexCoord;
    coords.y = (coords.y * (scale + 1.0f)) - (scale * 0.5f);
    float tbProg = smoothstep(0.0f, 1.0f, clamp(prog / 0.699999988079071044921875f, 0.0f, 1.0f));
    float lrTime = (_36_U[6].x > 0.5f) ? 0.25f : 0.4000000059604644775390625f;
    float lrProg = smoothstep(0.0f, 1.0f, clamp((prog - 0.60000002384185791015625f) / lrTime, 0.0f, 1.0f));
    float ffProg = smoothstep(0.0f, 1.0f, clamp(((prog - 1.0f) + 0.100000001490116119384765625f) / 0.100000001490116119384765625f, 0.0f, 1.0f));
    float tb = coords.y * 2.0f;
    float _262;
    if (tb < 1.0f)
    {
        _262 = tb;
    }
    else
    {
        _262 = 2.0f - tb;
    }
    tb = _262;
    float lr = coords.x * 2.0f;
    float _276;
    if (lr < 1.0f)
    {
        _276 = lr;
    }
    else
    {
        _276 = 2.0f - lr;
    }
    lr = _276;
    float tbMask = 1.0f - smoothstep(0.0f, 1.0f, clamp((tbProg - tb) / 0.00999999977648258209228515625f, 0.0f, 1.0f));
    float lrMask = 1.0f - smoothstep(0.0f, 1.0f, clamp((lrProg - lr) / 0.00999999977648258209228515625f, 0.0f, 1.0f));
    float ffMask = 1.0f - smoothstep(0.0f, 1.0f, ffProg);
    float mask = (tbMask * lrMask) * ffMask;
    float2 param_2 = coords;
    float4 oColor = getInputColor(param_2);
    float4 _315 = oColor;
    float _322 = oColor.w;
    float3 _330 = lerp(_315.xyz, _36_U[4].xyz * _322, (_36_U[4].w * smoothstep(0.0f, 1.0f, prog)).xxx);
    oColor.x = _330.x;
    oColor.y = _330.y;
    oColor.z = _330.z;
    oColor.w *= mask;
    if (_36_U[6].x > 0.5f)
    {
        float2 size = _36_U[1].xy * float2(1.0f - lrProg, (1.0f - tbProg) / (scale + 1.0f));
        size = clamp(size, 3.0f.xx, _36_U[1].xy - (2.0f * _36_U[1].z).xx);
        float2 pos = abs(iTexCoord - 0.5f.xx) * _36_U[1].xy;
        float dist = length(max(pos - (size * 0.5f), 0.0f.xx));
        float2 border = (_36_U[1].xy * 0.5f) - pos;
        float glow = exp((-dist) / 12.0f) * 0.60000002384185791015625f;
        glow *= smoothstep(0.0f, 12.0f, min(border.x, border.y));
        float _line = 1.0f - smoothstep(0.0f, 2.0f, dist);
        float fade = (smoothstep(0.300000011920928955078125f, 1.0f, tbProg) * ffMask) * _36_U[4].w;
        float4 param_3 = oColor;
        float4 param_4 = float4(_36_U[4].xyz, max(_line, glow) * fade);
        oColor = alphaOver(param_3, param_4);
    }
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
