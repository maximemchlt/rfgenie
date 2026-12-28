cbuffer Inputs : register(b0)
{
    float4 _45_U[32] : packoffset(c0);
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

float easeOutQuad(float x)
{
    return ((-1.0f) * x) * (x - 2.0f);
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
    float2 p = ((coords * _45_U[1].xy) - _45_U[1].z.xx) / (_45_U[1].xy - (2.0f * _45_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _78 = p.x > (-0.00999999977648258209228515625f);
    bool _85;
    if (_78)
    {
        _85 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _85 = _78;
    }
    bool _92;
    if (_85)
    {
        _92 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _92 = _85;
    }
    bool _98;
    if (_92)
    {
        _98 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _98 = _92;
    }
    if (_98)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _115 = color.w;
        float4 _117 = color;
        float3 _120 = _117.xyz / _115.xxx;
        color.x = _120.x;
        color.y = _120.y;
        color.z = _120.z;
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
    float tOffset = (_45_U[0].x > 0.5f) ? 0.0f : 1.0f;
    float tvProgress = clamp((_45_U[0].z * 2.0f) - tOffset, 0.0f, 1.0f);
    float _345;
    if (_45_U[0].x > 0.5f)
    {
        float param = tvProgress;
        _345 = 1.0f - easeOutQuad(param);
    }
    else
    {
        float param_1 = tvProgress;
        _345 = easeOutQuad(param_1);
    }
    tvProgress = _345;
    float scale = (1.0f / lerp(1.0f, 0.5f, tvProgress)) - 1.0f;
    float2 coords = iTexCoord;
    coords.y = (coords.y * (scale + 1.0f)) - (scale * 0.5f);
    float _379;
    if (_45_U[0].x > 0.5f)
    {
        _379 = 1.0f - _45_U[0].z;
    }
    else
    {
        _379 = _45_U[0].z;
    }
    float param_2 = _379;
    float progress = easeInQuad(param_2);
    float time = (progress * _45_U[0].w) * _45_U[8].x;
    float strength = _45_U[7].x * progress;
    float displace = (1000.0f * strength) / _45_U[1].x;
    float yPos = (_45_U[6].x * _45_U[1].y) * (coords.y + (_45_U[5].x * 10.0f));
    float2 param_3 = float2(time, yPos * 0.00200000009499490261077880859375f);
    float _noise = clamp(simplex2D(param_3) - 0.5f, 0.0f, 1.0f);
    float2 param_4 = float2(time * 10.0f, yPos * 0.0500000007450580596923828125f);
    _noise += ((simplex2D(param_4) - 0.5f) * 0.1500000059604644775390625f);
    float xPos = clamp(coords.x - ((displace * _noise) * _noise), 0.0f, 1.0f);
    float2 param_5 = float2(xPos, coords.y);
    float4 oColor = getInputColor(param_5);
    float2 param_6 = (yPos * time).xx;
    float3 interference = _45_U[4].xyz * hash12(param_6);
    float interferenceStrength = _noise * min(strength, 1.0f);
    float4 _486 = oColor;
    float3 _494 = lerp(_486.xyz, interference, (_45_U[4].w * interferenceStrength).xxx);
    oColor.x = _494.x;
    oColor.y = _494.y;
    oColor.z = _494.z;
    float2 param_7 = (_45_U[1].xy * coords) + (time * 100.0f).xx;
    float3 grain = _45_U[4].xyz * simplex2D(param_7);
    float grainStrength = 0.20000000298023223876953125f * min(strength, 1.0f);
    float4 _523 = oColor;
    float3 _531 = lerp(_523.xyz, grain, (_45_U[4].w * grainStrength).xxx);
    oColor.x = _531.x;
    oColor.y = _531.y;
    oColor.z = _531.z;
    if (floor(mod(yPos * 0.25f, 2.0f)) == 0.0f)
    {
        float4 _546 = oColor;
        float3 _557 = lerp(_546.xyz, _45_U[4].xyz, (_45_U[4].w * (0.1500000059604644775390625f * _noise)).xxx);
        oColor.x = _557.x;
        oColor.y = _557.y;
        oColor.z = _557.z;
    }
    float offset = (0.100000001490116119384765625f * _noise) * displace;
    float2 param_8 = float2(xPos + offset, coords.y);
    oColor.y = lerp(oColor.y, getInputColor(param_8).y, 0.25f);
    float2 param_9 = float2(xPos - offset, coords.y);
    oColor.z = lerp(oColor.z, getInputColor(param_9).z, 0.25f);
    float tbProg = smoothstep(0.0f, 1.0f, clamp(tvProgress / 0.699999988079071044921875f, 0.0f, 1.0f));
    float lrProg = smoothstep(0.0f, 1.0f, clamp((tvProgress - 0.60000002384185791015625f) / 0.4000000059604644775390625f, 0.0f, 1.0f));
    float ffProg = smoothstep(0.0f, 1.0f, clamp(((tvProgress - 1.0f) + 0.100000001490116119384765625f) / 0.100000001490116119384765625f, 0.0f, 1.0f));
    float tb = coords.y * 2.0f;
    float _623;
    if (tb < 1.0f)
    {
        _623 = tb;
    }
    else
    {
        _623 = 2.0f - tb;
    }
    tb = _623;
    float lr = coords.x * 2.0f;
    float _637;
    if (lr < 1.0f)
    {
        _637 = lr;
    }
    else
    {
        _637 = 2.0f - lr;
    }
    lr = _637;
    float tbMask = 1.0f - smoothstep(0.0f, 1.0f, clamp((tbProg - tb) / 0.00999999977648258209228515625f, 0.0f, 1.0f));
    float lrMask = 1.0f - smoothstep(0.0f, 1.0f, clamp((lrProg - lr) / 0.00999999977648258209228515625f, 0.0f, 1.0f));
    float ffMask = 1.0f - smoothstep(0.0f, 1.0f, ffProg);
    float4 _666 = oColor;
    float _672 = oColor.w;
    float3 _680 = lerp(_666.xyz, _45_U[4].xyz * _672, (_45_U[4].w * smoothstep(0.0f, 1.0f, tvProgress)).xxx);
    oColor.x = _680.x;
    oColor.y = _680.y;
    oColor.z = _680.z;
    float mask = (tbMask * lrMask) * ffMask;
    oColor.w *= mask;
    float4 param_10 = oColor;
    setOutputColor(param_10);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
