cbuffer Inputs : register(b0)
{
    float4 _70_U[32] : packoffset(c0);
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

float getEdgeMask(float2 uv, float2 maxUV, float fadeWidth)
{
    float mask = 1.0f;
    if (!(_70_U[0].y > 0.5f))
    {
        mask *= smoothstep(0.0f, 1.0f, clamp(uv.x / fadeWidth, 0.0f, 1.0f));
        mask *= smoothstep(0.0f, 1.0f, clamp(uv.y / fadeWidth, 0.0f, 1.0f));
        mask *= smoothstep(0.0f, 1.0f, clamp((maxUV.x - uv.x) / fadeWidth, 0.0f, 1.0f));
        mask *= smoothstep(0.0f, 1.0f, clamp((maxUV.y - uv.y) / fadeWidth, 0.0f, 1.0f));
    }
    return mask;
}

float getRelativeEdgeMask(float fadeAmount)
{
    float2 uv = iTexCoord;
    float2 param = uv;
    float2 param_1 = 1.0f.xx;
    float param_2 = fadeAmount;
    return getEdgeMask(param, param_1, param_2);
}

float getAbsoluteEdgeMask(float fadePixels, float offset)
{
    float padding = max(0.0f, _70_U[1].z - (fadePixels * offset));
    float2 uv = (iTexCoord * _70_U[1].xy) - padding.xx;
    float2 param = uv;
    float2 param_1 = _70_U[1].xy - (2.0f * padding).xx;
    float param_2 = fadePixels;
    return getEdgeMask(param, param_1, param_2);
}

float4 getMasks(float progress)
{
    float showerProgress = progress / 0.300000011920928955078125f;
    float streakProgress = clamp((progress - 0.300000011920928955078125f) / 0.60000002384185791015625f, 0.0f, 1.0f);
    float fadeProgress = clamp((progress - 0.300000011920928955078125f) / 0.699999988079071044921875f, 0.0f, 1.0f);
    float t = iTexCoord.y;
    float showerMask = smoothstep(1.0f, 0.0f, abs((showerProgress - t) - 0.300000011920928955078125f) / 0.300000011920928955078125f);
    float streakMask = float(((showerProgress - t) - 0.300000011920928955078125f) > 0.0f);
    float param = 0.20000000298023223876953125f;
    float atomMask = getRelativeEdgeMask(param);
    atomMask = max(0.0f, atomMask - showerMask);
    atomMask *= streakMask;
    atomMask *= sqrt(1.0f - (fadeProgress * fadeProgress));
    showerMask += (0.0500000007450580596923828125f * streakMask);
    streakMask = max(streakMask, showerMask);
    float param_1 = 50.0f;
    float param_2 = 0.5f;
    float edgeFade = getAbsoluteEdgeMask(param_1, param_2);
    streakMask *= edgeFade;
    showerMask *= edgeFade;
    float fade = smoothstep(0.0f, 1.0f, (1.0f + t) - (2.0f * streakProgress));
    streakMask *= fade;
    showerMask *= fade;
    float windowMask = pow(1.0f - fadeProgress, 2.0f);
    if (_70_U[0].x > 0.5f)
    {
        windowMask = 1.0f - windowMask;
    }
    return float4(showerMask, streakMask, atomMask, windowMask);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _70_U[1].xy) - _70_U[1].z.xx) / (_70_U[1].xy - (2.0f * _70_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _103 = p.x > (-0.00999999977648258209228515625f);
    bool _110;
    if (_103)
    {
        _110 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _110 = _103;
    }
    bool _117;
    if (_110)
    {
        _117 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _117 = _110;
    }
    bool _123;
    if (_117)
    {
        _123 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _123 = _117;
    }
    if (_123)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _140 = color.w;
        float4 _141 = color;
        float3 _144 = _141.xyz / _140.xxx;
        color.x = _144.x;
        color.y = _144.y;
        color.z = _144.z;
    }
    return color;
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

float3 hash33(inout float3 p3)
{
    p3 = frac(p3 * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yxz + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xxy + p3.yxx) * p3.zyx);
}

float simplex3D(float3 p)
{
    float3 s = floor(p + dot(p, 0.333333313465118408203125f.xxx).xxx);
    float3 x = (p - s) + dot(s, 0.16666670143604278564453125f.xxx).xxx;
    float3 e = step(0.0f.xxx, x - x.yzx);
    float3 i1 = e * (1.0f.xxx - e.zxy);
    float3 i2 = 1.0f.xxx - (e.zxy * (1.0f.xxx - e));
    float3 x1 = (x - i1) + 0.16666670143604278564453125f.xxx;
    float3 x2 = (x - i2) + 0.3333334028720855712890625f.xxx;
    float3 x3 = (x - 1.0f.xxx) + 0.50000011920928955078125f.xxx;
    float4 w;
    w.x = dot(x, x);
    w.y = dot(x1, x1);
    w.z = dot(x2, x2);
    w.w = dot(x3, x3);
    w = max(0.60000002384185791015625f.xxxx - w, 0.0f.xxxx);
    float3 param = s;
    float3 _578 = hash33(param);
    float4 d;
    d.x = dot((-0.5f).xxx + _578, x);
    float3 param_1 = s + i1;
    float3 _588 = hash33(param_1);
    d.y = dot((-0.5f).xxx + _588, x1);
    float3 param_2 = s + i2;
    float3 _598 = hash33(param_2);
    d.z = dot((-0.5f).xxx + _598, x2);
    float3 param_3 = s + 1.0f.xxx;
    float3 _608 = hash33(param_3);
    d.w = dot((-0.5f).xxx + _608, x3);
    w *= w;
    w *= w;
    d *= w;
    return (dot(d, 52.0f.xxxx) * 0.5f) + 0.5f;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float param = _70_U[0].z;
    float progress = easeOutQuad(param);
    float param_1 = progress;
    float4 masks = getMasks(param_1);
    float2 param_2 = iTexCoord;
    float4 oColor = getInputColor(param_2);
    float4 _750 = oColor;
    float3 _757 = lerp(_70_U[4].xyz, _750.xyz, ((0.5f * masks.w) + 0.5f).xxx);
    oColor.x = _757.x;
    oColor.y = _757.y;
    oColor.z = _757.z;
    oColor.w *= masks.w;
    float2 showerUV = iTexCoord + float2(0.0f, ((-0.699999988079071044921875f) * progress) / 0.300000011920928955078125f);
    showerUV *= ((_70_U[1].xy * 0.0199999995529651641845703125f) / _70_U[5].x.xx);
    float2 param_3 = showerUV;
    float shower = pow(simplex2D(param_3), 10.0f);
    float4 _804 = oColor;
    float3 _806 = _804.xyz + ((_70_U[4].xyz * shower) * masks.x);
    oColor.x = _806.x;
    oColor.y = _806.y;
    oColor.z = _806.z;
    oColor.w += (shower * masks.x);
    float2 streakUV = iTexCoord + float2(0.0f, (-progress) / 0.300000011920928955078125f);
    streakUV *= (float2(0.0500000007450580596923828125f * _70_U[1].x, 0.001000000047497451305389404296875f * _70_U[1].y) / _70_U[5].x.xx);
    float2 param_4 = streakUV;
    float _845 = simplex2DFractal(param_4);
    float streaks = _845 * 0.5f;
    float4 _855 = oColor;
    float3 _857 = _855.xyz + ((_70_U[4].xyz * streaks) * masks.y);
    oColor.x = _857.x;
    oColor.y = _857.y;
    oColor.z = _857.z;
    oColor.w += (streaks * masks.y);
    float2 atomUV = iTexCoord + float2(0.0f, ((-0.02500000037252902984619140625f) * progress) / 0.300000011920928955078125f);
    atomUV *= ((_70_U[1].xy * 0.20000000298023223876953125f) / _70_U[5].x.xx);
    float3 param_5 = float3(atomUV, _70_U[0].z * _70_U[0].w);
    float atoms = pow(simplex3D(param_5), 5.0f);
    float4 _912 = oColor;
    float3 _914 = _912.xyz + ((_70_U[4].xyz * atoms) * masks.z);
    oColor.x = _914.x;
    oColor.y = _914.y;
    oColor.z = _914.z;
    oColor.w += (atoms * masks.z);
    float4 param_6 = oColor;
    setOutputColor(param_6);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
