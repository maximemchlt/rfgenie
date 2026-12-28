cbuffer Inputs : register(b0)
{
    float4 _88_U[32] : packoffset(c0);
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

static float gEdge;
static float gProgress;
static bool MELT;
static float gBlur;

float2 getLayerPx()
{
    return _88_U[3].xy + (iTexCoord * _88_U[3].zw);
}

float span(float2 t)
{
    return smoothstep(t.x, t.y, gProgress);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _88_U[1].xy) - _88_U[1].z.xx) / (_88_U[1].xy - (2.0f * _88_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _120 = p.x > (-0.00999999977648258209228515625f);
    bool _127;
    if (_120)
    {
        _127 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _127 = _120;
    }
    bool _134;
    if (_127)
    {
        _134 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _134 = _127;
    }
    bool _140;
    if (_134)
    {
        _140 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _140 = _134;
    }
    if (_140)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _157 = color.w;
        float4 _159 = color;
        float3 _162 = _159.xyz / _157.xxx;
        color.x = _162.x;
        color.y = _162.y;
        color.z = _162.z;
    }
    return color;
}

float4 readLayer(float2 tc)
{
    if (_88_U[1].w < 0.5f)
    {
        float2 param = clamp(tc, 0.0f.xx, 1.0f.xx);
        return getInputColor(param);
    }
    bool _578 = any(bool2(tc.x < 0.0f.xx.x, tc.y < 0.0f.xx.y));
    bool _585;
    if (!_578)
    {
        _585 = any(bool2(tc.x > 1.0f.xx.x, tc.y > 1.0f.xx.y));
    }
    else
    {
        _585 = _578;
    }
    if (_585)
    {
        return 0.0f.xxxx;
    }
    float2 param_1 = tc;
    return getInputColor(param_1);
}

float4 blockColor(float2 c, float bs)
{
    float4 acc = 0.0f.xxxx;
    for (int j = 0; j < 3; j++)
    {
        for (int i = 0; i < 3; i++)
        {
            float2 p = c + ((((float2(float(i), float(j)) + 0.5f.xx) / 3.0f.xx) - 0.5f.xx) * bs);
            float2 param = (p - _88_U[3].xy) / _88_U[3].zw;
            float4 t = readLayer(param);
            acc += float4(t.xyz * t.w, t.w);
        }
    }
    acc /= 9.0f.xxxx;
    float4 _918;
    if (acc.w > 0.0f)
    {
        _918 = float4(acc.xyz / acc.w.xxx, acc.w);
    }
    else
    {
        _918 = 0.0f.xxxx;
    }
    return _918;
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

float hash12(float2 p)
{
    float3 p3 = frac(p.xyx * 0.103100001811981201171875f);
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.x + p3.y) * p3.z);
}

float4 pixelateMain(float2 px)
{
    float2 param = float2(0.0f, 0.5f);
    float2 param_1 = float2(0.5f, 1.0f);
    float coarse = span(param) * (1.0f - span(param_1));
    float bs = floor(lerp(1.0f, max(24.0f * _88_U[7].x, 1.0f), coarse) + 0.5f);
    float2 centre = _88_U[4].xy + (_88_U[4].zw * 0.5f);
    float2 cell = floor((px - centre) / bs.xx);
    float2 lo = centre + (cell * bs);
    float2 blockC = lo + (0.5f * bs).xx;
    float2 _993 = _88_U[4].xy + _88_U[4].zw;
    bool _995 = all(bool2(lo.x < _993.x, lo.y < _993.y));
    bool _1007;
    if (_995)
    {
        float2 _1001 = lo + bs.xx;
        _1007 = all(bool2(_1001.x > _88_U[4].xy.x, _1001.y > _88_U[4].xy.y));
    }
    else
    {
        _1007 = _995;
    }
    bool inRegion = _1007;
    float4 _1013;
    if (inRegion && (bs > 1.0f))
    {
        float2 param_2 = blockC;
        float param_3 = bs;
        _1013 = blockColor(param_2, param_3);
    }
    else
    {
        float2 param_4 = iTexCoord;
        _1013 = getInputColor(param_4);
    }
    float4 oColor = _1013;
    if (_88_U[1].w < 0.5f)
    {
        oColor.w = 1.0f;
    }
    else
    {
        float2 param_5 = float2(0.0f, 1.0f);
        float f = span(param_5);
        if (f < 1.0f)
        {
            float peak = max(floor((24.0f * _88_U[7].x) + 0.5f), 1.0f);
            float2 pcell = floor((blockC - centre) / peak.xx);
            float2 pC = centre + ((pcell + 0.5f.xx) * peak);
            float2 param_6 = ((pC / 380.0f.xx) + (_88_U[5].xy * 37.0f)) + 3.7000000476837158203125f.xx;
            float n = simplex2D(param_6);
            n = clamp(((n - 0.5f) * 1.60000002384185791015625f) + 0.5f, 0.0f, 1.0f);
            float2 param_7 = pcell + floor(_88_U[5].xy * 1000.0f);
            n = lerp(n, hash12(param_7), 0.75f);
            n = clamp(((n - 0.5f) * 1.2999999523162841796875f) + 0.5f, 0.0f, 1.0f);
            float t0 = n * 0.5f;
            oColor.w *= smoothstep(t0, t0 + 0.5f, f);
        }
    }
    return oColor;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

float frameDist(float2 px)
{
    float2 c = _88_U[4].xy + (_88_U[4].zw * 0.5f);
    float2 h = max((_88_U[4].zw * 0.5f) - 24.0f.xx, 0.0f.xx);
    float2 q = abs(px - c) - h;
    return (length(max(q, 0.0f.xx)) + min(max(q.x, q.y), 0.0f)) - 24.0f;
}

float regionMask(float2 px)
{
    float2 param = px;
    return 1.0f - smoothstep(0.0f, 5.0f, frameDist(param));
}

float streamFn(float2 p)
{
    float2 param = p;
    float2 param_1 = (p * 2.0299999713897705078125f) + float2(17.1000003814697265625f, 5.30000019073486328125f);
    return simplex2D(param) + (0.5f * simplex2D(param_1));
}

float2 flowAt(float2 px)
{
    float2 param = px;
    float m = regionMask(param);
    if (m <= 0.0f)
    {
        return 0.0f.xx;
    }
    float2 p = (px / 160.0f.xx) + (_88_U[5].xy * 100.0f);
    float2 param_1 = p + float2(0.00999999977648258209228515625f, 0.0f);
    float2 param_2 = p - float2(0.00999999977648258209228515625f, 0.0f);
    float dx = (streamFn(param_1) - streamFn(param_2)) / 0.0199999995529651641845703125f;
    float2 param_3 = p + float2(0.0f, 0.00999999977648258209228515625f);
    float2 param_4 = p - float2(0.0f, 0.00999999977648258209228515625f);
    float dy = (streamFn(param_3) - streamFn(param_4)) / 0.0199999995529651641845703125f;
    float2 c = float2(dy, -dx);
    c /= (2.2999999523162841796875f + (0.300000011920928955078125f * length(c))).xx;
    float2 centre = _88_U[4].xy + (_88_U[4].zw * 0.5f);
    float2 rel = (px - centre) / max(_88_U[4].zw * 0.5f, 1.0f.xx);
    float r = length(rel);
    float2 _536;
    if (r > 9.9999997473787516355514526367188e-05f)
    {
        _536 = (rel / r.xx) * sin(3.141590118408203125f * min(r, 1.0f));
    }
    else
    {
        _536 = 0.0f.xx;
    }
    float2 radial = _536;
    return ((c * 30.0f) + (radial * 30.0f)) * (m * _88_U[7].x);
}

float luma(float4 c)
{
    return (c.w * dot(c.xyz, float3(0.2989999949932098388671875f, 0.58700001239776611328125f, 0.114000000059604644775390625f))) + ((1.0f - c.w) * 0.5f);
}

float2 meltDir(float2 tc)
{
    float2 g = 0.0f.xx;
    for (int k = 0; k < 8; k++)
    {
        float ang = float(k) * 0.785398185253143310546875f;
        float2 dir = float2(cos(ang), sin(ang));
        float2 param = tc + ((dir * 8.0f) / _88_U[3].zw);
        float4 param_1 = readLayer(param);
        g += (dir * luma(param_1));
    }
    g *= 0.25f;
    float len = length(g);
    if (len < 9.9999997473787516355514526367188e-05f)
    {
        return 0.0f.xx;
    }
    float strength = smoothstep(0.0199999995529651641845703125f, 0.25f, len);
    if (gEdge < 0.0f)
    {
        gEdge = strength;
    }
    float2 n = g / len.xx;
    return ((float2(-n.y, n.x) * 0.699999988079071044921875f) + (n * 0.5f)) * strength;
}

float2 meltAdvect(inout float2 tc, float amt, float2 px, float2 flow)
{
    float2 param = px;
    float m = regionMask(param);
    gEdge = -1.0f;
    for (int i = 0; i < 3; i++)
    {
        float2 param_1 = tc;
        float2 _817 = meltDir(param_1);
        float2 d = (((_817 * m) * 40.0f) * _88_U[7].x) + (flow * 0.3499999940395355224609375f);
        tc += (((d * amt) / 3.0f.xx) / _88_U[3].zw);
    }
    if (gEdge < 0.0f)
    {
        gEdge = 0.0f;
    }
    return tc;
}

float4 blurredRead(float2 tc, float r)
{
    if (r < 0.5f)
    {
        float2 param = tc;
        return readLayer(param);
    }
    float4 acc = 0.0f.xxxx;
    float n = 0.0f;
    float2 o;
    float _637;
    for (int i = 0; i < 13; i++)
    {
        if (i == 0)
        {
            o = 0.0f.xx;
        }
        else
        {
            float k = float(i - 1);
            float ang = (k * 0.52359879016876220703125f) + ((k < 6.0f) ? 0.0f : 0.261799395084381103515625f);
            if (k < 6.0f)
            {
                _637 = 0.5f * r;
            }
            else
            {
                _637 = r;
            }
            float rad = _637;
            o = float2(cos(ang), sin(ang)) * rad;
        }
        float2 param_1 = tc + (o / _88_U[3].zw);
        float4 s = readLayer(param_1);
        acc += float4(s.xyz * s.w, s.w);
        n += 1.0f;
    }
    acc /= n.xxxx;
    float4 _686;
    if (acc.w > 0.0f)
    {
        _686 = float4(acc.xyz / acc.w.xxx, acc.w);
    }
    else
    {
        _686 = 0.0f.xxxx;
    }
    return _686;
}

void frag_main()
{
    gEdge = 0.0f;
    float _1123;
    if (_88_U[0].x > 0.5f)
    {
        _1123 = _88_U[0].z;
    }
    else
    {
        _1123 = 1.0f - _88_U[0].z;
    }
    gProgress = _1123;
    if (_88_U[6].x > 1.5f)
    {
        float2 param = getLayerPx();
        float4 param_1 = pixelateMain(param);
        setOutputColor(param_1);
        return;
    }
    MELT = _88_U[6].x > 0.5f;
    gBlur = 6.0f * min(_88_U[7].x, 1.0f);
    float2 px = getLayerPx();
    float2 param_2 = px;
    float2 flow = flowAt(param_2);
    float4 oColor;
    if (_88_U[1].w < 0.5f)
    {
        float2 param_3 = float2(0.0f, 0.60000002384185791015625f);
        float s = span(param_3);
        if ((s <= 0.0f) || all(bool2(flow.x == 0.0f.xx.x, flow.y == 0.0f.xx.y)))
        {
            float2 param_4 = iTexCoord;
            oColor = getInputColor(param_4);
        }
        else
        {
            float2 _1187;
            if (MELT)
            {
                float2 param_5 = iTexCoord;
                float param_6 = -s;
                float2 param_7 = px;
                float2 param_8 = flow;
                float2 _1199 = meltAdvect(param_5, param_6, param_7, param_8);
                _1187 = _1199;
            }
            else
            {
                _1187 = iTexCoord - ((flow * s) / _88_U[3].zw);
            }
            float2 tc = _1187;
            float2 param_9 = px;
            float2 param_10 = tc;
            float param_11 = (gBlur * s) * regionMask(param_9);
            oColor = blurredRead(param_10, param_11);
        }
        oColor.w = 1.0f;
    }
    else
    {
        float2 param_12 = float2(0.4000000059604644775390625f, 1.0f);
        float w = 1.0f - span(param_12);
        float2 param_13 = float2(0.20000000298023223876953125f, 0.85000002384185791015625f);
        float f = span(param_13);
        if ((w <= 0.0f) && (f >= 1.0f))
        {
            float2 param_14 = iTexCoord;
            oColor = getInputColor(param_14);
        }
        else
        {
            float2 _1249;
            if (MELT)
            {
                float2 param_15 = iTexCoord;
                float param_16 = w;
                float2 param_17 = px;
                float2 param_18 = flow;
                float2 _1260 = meltAdvect(param_15, param_16, param_17, param_18);
                _1249 = _1260;
            }
            else
            {
                _1249 = iTexCoord + ((flow * w) / _88_U[3].zw);
            }
            float2 tc_1 = _1249;
            float2 param_19 = px;
            float2 param_20 = tc_1;
            float param_21 = (gBlur * w) * regionMask(param_19);
            oColor = blurredRead(param_20, param_21);
            float2 param_22 = ((px / 380.0f.xx) + (_88_U[5].xy * 37.0f)) + 3.7000000476837158203125f.xx;
            float n = simplex2D(param_22);
            n = clamp(((n - 0.5f) * 1.60000002384185791015625f) + 0.5f, 0.0f, 1.0f);
            float early = MELT ? 0.3499999940395355224609375f : 0.0f;
            n -= (early * gEdge);
            float a = smoothstep(n - 0.2199999988079071044921875f, n + 0.2199999988079071044921875f, lerp((-0.2199999988079071044921875f) - early, 1.2200000286102294921875f, f));
            oColor.w *= a;
        }
    }
    float4 param_23 = oColor;
    setOutputColor(param_23);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
