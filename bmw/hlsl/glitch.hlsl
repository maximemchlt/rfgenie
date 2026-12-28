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

float easeInQuad(float x)
{
    return x * x;
}

float2 hash22(float2 p)
{
    float3 p3 = frac(p.xyx * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xx + p3.yz) * p3.zy);
}

float simplex2D(float2 p)
{
    float2 i = floor(p + ((p.x + p.y) * 0.3660254180431365966796875f).xx);
    float2 a = (p - i) + ((i.x + i.y) * 0.211324870586395263671875f).xx;
    float m = step(a.y, a.x);
    float2 o = float2(m, 1.0f - m);
    float2 b = (a - o) + 0.211324870586395263671875f.xx;
    float2 c = (a - 1.0f.xx) + 0.42264974117279052734375f.xx;
    float3 h = max(0.5f.xxx - float3(dot(a, a), dot(b, b), dot(c, c)), 0.0f.xxx);
    float2 param = i + 0.0f.xx;
    float2 param_1 = i + o;
    float2 param_2 = i + 1.0f.xx;
    float3 n = (((h * h) * h) * h) * float3(dot(a, (-1.0f).xx + (hash22(param) * 2.0f)), dot(b, (-1.0f).xx + (hash22(param_1) * 2.0f)), dot(c, (-1.0f).xx + (hash22(param_2) * 2.0f)));
    return 0.5f + (0.5f * dot(n, 70.0f.xxx));
}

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

float hash12(float2 p)
{
    float3 p3 = frac(p.xyx * 0.103100001811981201171875f);
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.x + p3.y) * p3.z);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _324;
    if (_42_U[0].x > 0.5f)
    {
        _324 = 1.0f - _42_U[0].z;
    }
    else
    {
        _324 = _42_U[0].z;
    }
    float param = _324;
    float progress = easeInQuad(param);
    float time = (progress * _42_U[0].w) * _42_U[8].x;
    float strength = _42_U[7].x * progress;
    float displace = (1000.0f * strength) / _42_U[1].x;
    float yPos = (_42_U[6].x * _42_U[1].y) * (iTexCoord.y + (_42_U[5].x * 10.0f));
    float2 param_1 = float2(time, yPos * 0.00200000009499490261077880859375f);
    float _noise = clamp(simplex2D(param_1) - 0.5f, 0.0f, 1.0f);
    float2 param_2 = float2(time * 10.0f, yPos * 0.0500000007450580596923828125f);
    _noise += ((simplex2D(param_2) - 0.5f) * 0.1500000059604644775390625f);
    float xPos = clamp(iTexCoord.x - ((displace * _noise) * _noise), 0.0f, 1.0f);
    float2 param_3 = float2(xPos, iTexCoord.y);
    float4 oColor = getInputColor(param_3);
    float2 param_4 = (yPos * time).xx;
    float3 interference = _42_U[4].xyz * hash12(param_4);
    float interferenceStrength = _noise * min(strength, 1.0f);
    float4 _434 = oColor;
    float3 _442 = lerp(_434.xyz, interference, (_42_U[4].w * interferenceStrength).xxx);
    oColor.x = _442.x;
    oColor.y = _442.y;
    oColor.z = _442.z;
    float2 param_5 = (_42_U[1].xy * iTexCoord) + (time * 100.0f).xx;
    float3 grain = _42_U[4].xyz * simplex2D(param_5);
    float grainStrength = 0.20000000298023223876953125f * min(strength, 1.0f);
    float4 _471 = oColor;
    float3 _479 = lerp(_471.xyz, grain, (_42_U[4].w * grainStrength).xxx);
    oColor.x = _479.x;
    oColor.y = _479.y;
    oColor.z = _479.z;
    if (floor(mod(yPos * 0.25f, 2.0f)) == 0.0f)
    {
        float4 _494 = oColor;
        float3 _505 = lerp(_494.xyz, _42_U[4].xyz, (_42_U[4].w * (0.1500000059604644775390625f * _noise)).xxx);
        oColor.x = _505.x;
        oColor.y = _505.y;
        oColor.z = _505.z;
    }
    float offset = (0.100000001490116119384765625f * _noise) * displace;
    float2 param_6 = float2(xPos + offset, iTexCoord.y);
    oColor.y = lerp(oColor.y, getInputColor(param_6).y, 0.25f);
    float2 param_7 = float2(xPos - offset, iTexCoord.y);
    oColor.z = lerp(oColor.z, getInputColor(param_7).z, 0.25f);
    float fadeDelay = 1.5f;
    float alpha = clamp(((_noise + 1.0f) + fadeDelay) - ((3.0f + fadeDelay) * progress), 0.0f, 1.0f);
    oColor.w *= alpha;
    float4 param_8 = oColor;
    setOutputColor(param_8);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
