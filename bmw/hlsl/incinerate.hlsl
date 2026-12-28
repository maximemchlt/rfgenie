cbuffer Inputs : register(b0)
{
    float4 _67_U[32] : packoffset(c0);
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

float simplex2DFractal(inout float2 p)
{
    float2x2 m = float2x2(float2(1.60000002384185791015625f, 1.2000000476837158203125f), float2(-1.2000000476837158203125f, 1.60000002384185791015625f));
    float2 param = p;
    float f = 0.5f * simplex2D(param);
    p = mul(p, m);
    float2 param_1 = p;
    f += (0.25f * simplex2D(param_1));
    p = mul(p, m);
    float2 param_2 = p;
    f += (0.125f * simplex2D(param_2));
    p = mul(p, m);
    float2 param_3 = p;
    f += (0.0625f * simplex2D(param_3));
    p = mul(p, m);
    return f;
}

float getEdgeMask(float2 uv, float2 maxUV, float fadeWidth)
{
    float mask = 1.0f;
    if (!(_67_U[0].y > 0.5f))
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
    float padding = max(0.0f, _67_U[1].z - (fadePixels * offset));
    float2 uv = (iTexCoord * _67_U[1].xy) - padding.xx;
    float2 param = uv;
    float2 param_1 = _67_U[1].xy - (2.0f * padding).xx;
    float param_2 = fadePixels;
    return getEdgeMask(param, param_1, param_2);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _67_U[1].xy) - _67_U[1].z.xx) / (_67_U[1].xy - (2.0f * _67_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _100 = p.x > (-0.00999999977648258209228515625f);
    bool _107;
    if (_100)
    {
        _107 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _107 = _100;
    }
    bool _114;
    if (_107)
    {
        _114 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _114 = _107;
    }
    bool _120;
    if (_114)
    {
        _120 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _120 = _114;
    }
    if (_120)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _137 = color.w;
        float4 _138 = color;
        float3 _141 = _138.xyz / _137.xxx;
        color.x = _141.x;
        color.y = _141.y;
        color.z = _141.z;
    }
    return color;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _171 = under.w == 0.0f;
    bool _177;
    if (_171)
    {
        _177 = over.w == 0.0f;
    }
    else
    {
        _177 = _171;
    }
    if (_177)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

float3 tritone(float val, float3 shadows, float3 midtones, float3 highlights)
{
    if (val < 0.5f)
    {
        return lerp(shadows, midtones, smoothstep(0.0f, 1.0f, val * 2.0f).xxx);
    }
    return lerp(midtones, highlights, smoothstep(0.0f, 1.0f, (val * 2.0f) - 1.0f).xxx);
}

float4 getFireColor(float val)
{
    float param = val;
    float3 param_1 = 0.0f.xxx;
    float3 param_2 = _67_U[5].xyz;
    float3 param_3 = 1.0f.xxx;
    return float4(tritone(param, param_1, param_2, param_3), val);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float SCORCH_WIDTH = 0.20000000298023223876953125f * _67_U[6].x;
    float BURN_WIDTH = 0.02999999932944774627685546875f * _67_U[6].x;
    float SMOKE_WIDTH = 0.89999997615814208984375f * _67_U[6].x;
    float FLAME_WIDTH = 0.20000000298023223876953125f * _67_U[6].x;
    float _549;
    if (_67_U[0].x > 0.5f)
    {
        _549 = 0.0f;
    }
    else
    {
        _549 = -SCORCH_WIDTH;
    }
    float hideThreshold = lerp(_549, 1.0f + SMOKE_WIDTH, _67_U[0].z);
    float2 _565;
    if (_67_U[0].x > 0.5f)
    {
        _565 = float2(hideThreshold - SCORCH_WIDTH, hideThreshold);
    }
    else
    {
        _565 = float2(hideThreshold, hideThreshold + SCORCH_WIDTH);
    }
    float2 scorchRange = _565;
    float2 burnRange = float2(hideThreshold - BURN_WIDTH, hideThreshold + BURN_WIDTH);
    float2 flameRange = float2(hideThreshold - FLAME_WIDTH, hideThreshold);
    float2 smokeRange = float2(hideThreshold - SMOKE_WIDTH, hideThreshold);
    float circle = length((iTexCoord - _67_U[8].xy) * (_67_U[1].xy / max(_67_U[1].x, _67_U[1].y).xx));
    float2 uv = ((iTexCoord / _67_U[6].x.xx) * _67_U[1].xy) / 1.5f.xx;
    float2 param = ((uv * 0.00999999977648258209228515625f) + _67_U[4].xy) + (float2(0.0f, 0.300000011920928955078125f * _67_U[0].w) * _67_U[0].z);
    float _651 = simplex2DFractal(param);
    float smokeNoise = _651;
    float gradient = lerp(circle, smokeNoise, ((200.0f * _67_U[7].x) * _67_U[6].x) / max(_67_U[1].x, _67_U[1].y));
    float param_1 = 100.0f;
    float param_2 = 0.300000011920928955078125f;
    float smokeMask = smoothstep(0.0f, 1.0f, (gradient - smokeRange.x) / SMOKE_WIDTH) * getAbsoluteEdgeMask(param_1, param_2);
    float param_3 = 20.0f;
    float param_4 = 0.0f;
    float flameMask = smoothstep(0.0f, 1.0f, (gradient - flameRange.x) / FLAME_WIDTH) * getAbsoluteEdgeMask(param_3, param_4);
    float fireMask = smoothstep(1.0f, 0.0f, abs(gradient - hideThreshold) / BURN_WIDTH);
    float scorchMask = smoothstep(1.0f, 0.0f, (gradient - scorchRange.x) / SCORCH_WIDTH);
    if (_67_U[0].x > 0.5f)
    {
        scorchMask = 1.0f - scorchMask;
    }
    float4 oColor = 0.0f.xxxx;
    bool _727 = (!(_67_U[0].x > 0.5f)) && (gradient > hideThreshold);
    bool _738;
    if (!_727)
    {
        _738 = (_67_U[0].x > 0.5f) && (gradient < hideThreshold);
    }
    else
    {
        _738 = _727;
    }
    if (_738)
    {
        float2 distort = 0.0f.xx;
        bool _746 = scorchRange.x < gradient;
        bool _753;
        if (_746)
        {
            _753 = gradient < scorchRange.y;
        }
        else
        {
            _753 = _746;
        }
        if (_753)
        {
            distort = (float2(ddx(gradient), ddy(gradient)) * scorchMask) * 5.0f;
        }
        float2 param_5 = iTexCoord + distort;
        oColor = getInputColor(param_5);
    }
    bool _773 = smokeRange.x < gradient;
    bool _780;
    if (_773)
    {
        _780 = gradient < smokeRange.y;
    }
    else
    {
        _780 = _773;
    }
    if (_780)
    {
        float smoke = smokeMask * smokeNoise;
        float4 param_6 = oColor;
        float4 param_7 = float4(smoke.xxx * 0.5f, smoke);
        oColor = alphaOver(param_6, param_7);
        float2 param_8 = ((uv * 0.0500000007450580596923828125f) + _67_U[4].xy) - (float2(0.0f, (0.300000011920928955078125f * smokeMask) * _67_U[0].w) * smokeNoise);
        float _817 = simplex2DFractal(param_8);
        float emberNoise = _817;
        float embers = clamp(pow(emberNoise + 0.300000011920928955078125f, 100.0f), 0.0f, 2.0f) * smoke;
        float param_9 = embers;
        oColor += getFireColor(param_9);
    }
    bool _833 = scorchRange.x < gradient;
    bool _840;
    if (_833)
    {
        _840 = gradient < scorchRange.y;
    }
    else
    {
        _840 = _833;
    }
    if (_840)
    {
        float4 _843 = oColor;
        float4 _845 = oColor;
        float3 _855 = lerp(_843.xyz, lerp(_845.xyz, float3(0.100000001490116119384765625f, 0.0500000007450580596923828125f, 0.0199999995529651641845703125f), 0.4000000059604644775390625f.xxx), scorchMask.xxx);
        oColor.x = _855.x;
        oColor.y = _855.y;
        oColor.z = _855.z;
    }
    bool _868 = min(burnRange.x, flameRange.x) < gradient;
    bool _878;
    if (_868)
    {
        _878 = gradient < max(burnRange.y, flameRange.y);
    }
    else
    {
        _878 = _868;
    }
    if (_878)
    {
        float2 param_10 = (((uv * 0.0199999995529651641845703125f) + _67_U[4].xy) + (float2(0.0f, 1.0f * _67_U[0].w) * smokeNoise)) + float2(0.0f, _67_U[0].z * _67_U[0].w);
        float _903 = simplex2DFractal(param_10);
        float flameNoise = _903;
        bool _907 = flameRange.x < gradient;
        bool _914;
        if (_907)
        {
            _914 = gradient < flameRange.y;
        }
        else
        {
            _914 = _907;
        }
        if (_914)
        {
            float flame = clamp(pow(flameNoise + 0.300000011920928955078125f, 20.0f), 0.0f, 2.0f) * flameMask;
            flame += (((clamp(pow(flameNoise + 0.4000000059604644775390625f, 10.0f), 0.0f, 2.0f) * flameMask) * flameMask) * 0.100000001490116119384765625f);
            float param_11 = flame;
            oColor += getFireColor(param_11);
        }
        bool _944 = burnRange.x < gradient;
        bool _951;
        if (_944)
        {
            _951 = gradient < burnRange.y;
        }
        else
        {
            _951 = _944;
        }
        if (_951)
        {
            float fire = (fireMask * pow(flameNoise + 0.4000000059604644775390625f, 4.0f)) * oColor.w;
            float param_12 = fire;
            oColor += getFireColor(param_12);
        }
    }
    float4 param_13 = oColor;
    setOutputColor(param_13);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
