cbuffer Inputs : register(b0)
{
    float4 _90_U[32] : packoffset(c0);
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

static int gWaveShape;
static float gBorderLead;
static float gBorderTrail;
static float gProgress;
static bool gBorder;
static bool gVertical;

float2 getLayerPx()
{
    return _90_U[3].xy + (iTexCoord * _90_U[3].zw);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _90_U[1].xy) - _90_U[1].z.xx) / (_90_U[1].xy - (2.0f * _90_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _123 = p.x > (-0.00999999977648258209228515625f);
    bool _130;
    if (_123)
    {
        _130 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _130 = _123;
    }
    bool _137;
    if (_130)
    {
        _137 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _137 = _130;
    }
    bool _143;
    if (_137)
    {
        _143 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _143 = _137;
    }
    if (_143)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _160 = color.w;
        float4 _161 = color;
        float3 _164 = _161.xyz / _160.xxx;
        color.x = _164.x;
        color.y = _164.y;
        color.z = _164.z;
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

float wavePosition(float2 cell)
{
    float2 pos = (cell + 0.5f.xx) * _90_U[5].xy;
    float2 size = _90_U[4].zw;
    float diag = (pos.x + pos.y) / (size.x + size.y);
    if (gWaveShape == 1)
    {
        return length(pos) / length(size);
    }
    if (gWaveShape == 2)
    {
        float along = (pos.x - pos.y) / (size.x + size.y);
        float bent = diag + (0.07999999821186065673828125f * sin(((along * 2.0f) * 2.0f) * 3.1415927410125732421875f));
        return (bent + 0.07999999821186065673828125f) / 1.15999996662139892578125f;
    }
    if (gWaveShape == 3)
    {
        float2 param = (pos / 300.0f.xx) + float2(17.299999237060546875f, 5.900000095367431640625f);
        float bent_1 = diag + (0.07999999821186065673828125f * ((simplex2D(param) * 2.0f) - 1.0f));
        return (bent_1 + 0.07999999821186065673828125f) / 1.15999996662139892578125f;
    }
    if (gWaveShape == 4)
    {
        return length(pos - (size * 0.5f)) / length(size * 0.5f);
    }
    return diag;
}

float panelHash(inout float2 p)
{
    p = frac(p * float2(123.339996337890625f, 456.209991455078125f));
    p += dot(p, p + 45.31999969482421875f.xx).xx;
    return frac(p.x * p.y);
}

float2 cellTiming(float2 cell)
{
    float2 param = cell;
    float2 param_1 = cell;
    float _602 = panelHash(param_1);
    float wave = clamp(lerp(wavePosition(param), _602, 0.0f), 0.0f, 1.0f);
    float span = (1.0f - gBorderLead) - gBorderTrail;
    float start = gBorderLead + ((wave * 0.60000002384185791015625f) * span);
    return float2(start, start + (0.4000000059604644775390625f * span));
}

float cellProgress(float2 cell)
{
    float2 param = cell;
    float2 t = cellTiming(param);
    return clamp((gProgress - t.x) / (t.y - t.x), 0.0f, 1.0f);
}

float4 getLayerColor(inout float2 p)
{
    p = clamp(p, 0.5f.xx, _90_U[2].xy - 0.5f.xx);
    float2 param = (p - _90_U[3].xy) / _90_U[3].zw;
    return getInputColor(param);
}

float cellBorder(float2 cell)
{
    float2 param = cell;
    float2 t = cellTiming(param);
    float fadeIn = smoothstep(t.x - max(gBorderLead, 0.001000000047497451305389404296875f), t.x, gProgress);
    float fadeOut = smoothstep(t.y, t.y + max(gBorderTrail, 0.001000000047497451305389404296875f), gProgress);
    float _676;
    if (gBorder)
    {
        _676 = fadeIn * (1.0f - fadeOut);
    }
    else
    {
        _676 = 0.0f;
    }
    return _676;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _231 = under.w == 0.0f;
    bool _237;
    if (_231)
    {
        _237 = over.w == 0.0f;
    }
    else
    {
        _237 = _231;
    }
    if (_237)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

float2 starHash2(inout float2 p)
{
    p = float2(dot(p, float2(127.09999847412109375f, 311.70001220703125f)), dot(p, float2(269.5f, 183.3000030517578125f)));
    return frac(sin(p) * 43758.546875f);
}

float3 starField(float2 p, float t)
{
    float3 col = 0.0f.xxx;
    float _1226;
    for (int i = 0; i < 3; i++)
    {
        float fi = float(i);
        float cellPx = 22.0f + (fi * 28.0f);
        float2 sp = (p / cellPx.xx) + float2((_90_U[15].x * 97.3000030517578125f) + (fi * 17.700000762939453125f), (_90_U[15].x * 53.09999847412109375f) - (fi * 11.30000019073486328125f));
        float2 cell = floor(sp);
        float2 param = cell;
        float2 _1133 = starHash2(param);
        float2 h1 = _1133;
        float2 param_1 = cell + float2(5.1700000762939453125f, 9.729999542236328125f);
        float2 _1141 = starHash2(param_1);
        float2 h2 = _1141;
        if (h2.x < (0.449999988079071044921875f - (fi * 0.100000001490116119384765625f)))
        {
            float2 star = (cell + 0.1500000059604644775390625f.xx) + (h1 * 0.699999988079071044921875f);
            float d = length(sp - star) * cellPx;
            float radius = lerp(0.60000002384185791015625f, 0.89999997615814208984375f + (fi * 0.5f), h2.y);
            float bright = lerp(0.5f, 1.0f, frac(h2.y * 7.309999942779541015625f)) * (0.75f + (0.1500000059604644775390625f * fi));
            float twinkle = 1.0f - (0.4000000059604644775390625f * (0.5f + (0.5f * sin((t * (2.0f + (5.0f * h1.x))) + (6.283199787139892578125f * h1.y)))));
            float3 tint = lerp(float3(0.7200000286102294921875f, 0.819999992847442626953125f, 1.0f), float3(1.0f, 0.87999999523162841796875f, 0.7200000286102294921875f), frac(h1.x * 13.69999980926513671875f).xxx);
            float core = exp((-(d * d)) / (radius * radius));
            if (fi == 2.0f)
            {
                _1226 = 0.1500000059604644775390625f * exp((-d) / (radius * 3.0f));
            }
            else
            {
                _1226 = 0.0f;
            }
            float halo = _1226;
            col += (((tint * bright) * twinkle) * (core + halo));
        }
    }
    return min(col, 1.0f.xxx);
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

float4 nebula(float2 p, float t)
{
    float2 u = (p / 520.0f.xx) + float2(_90_U[15].x * 41.700000762939453125f, (-_90_U[15].x) * 23.299999237060546875f);
    float2 param = (u * 0.449999988079071044921875f) + float2(11.30000019073486328125f, -4.099999904632568359375f);
    float _1279 = simplex2DFractal(param);
    float big = _1279;
    float mask = smoothstep(0.3300000131130218505859375f, 0.60000002384185791015625f, big);
    float2 param_1 = u;
    float _1287 = simplex2DFractal(param_1);
    float2 param_2 = u + float2(5.19999980926513671875f, 1.2999999523162841796875f);
    float _1294 = simplex2DFractal(param_2);
    float2 q = float2(_1287, _1294);
    float2 param_3 = (u + (q * 1.60000002384185791015625f)) + float2(0.039999999105930328369140625f * t, 0.0f);
    float _1306 = simplex2DFractal(param_3);
    float f = _1306;
    float dens = mask * smoothstep(0.25f, 0.75f, f);
    float3 col = lerp(float3(0.1599999964237213134765625f, 0.0599999986588954925537109375f, 0.37999999523162841796875f), float3(0.62000000476837158203125f, 0.14000000059604644775390625f, 0.519999980926513671875f), smoothstep(0.3499999940395355224609375f, 0.64999997615814208984375f, q.x).xxx);
    col = lerp(col, float3(0.100000001490116119384765625f, 0.5f, 0.660000026226043701171875f), (smoothstep(0.4000000059604644775390625f, 0.64999997615814208984375f, big) * smoothstep(0.449999988079071044921875f, 0.60000002384185791015625f, q.y)).xxx);
    float core = smoothstep(0.60000002384185791015625f, 0.949999988079071044921875f, dens);
    col = lerp(col, float3(1.0f, 0.86000001430511474609375f, 0.800000011920928955078125f), ((core * core) * 0.5f).xxx);
    float2 param_4 = (u * 2.099999904632568359375f) + float2(3.099999904632568359375f, -7.69999980926513671875f);
    float _1359 = simplex2DFractal(param_4);
    float dust = smoothstep(0.449999988079071044921875f, 0.60000002384185791015625f, _1359);
    float lum = (pow(dens, 1.0499999523162841796875f) * 1.5f) * lerp(0.449999988079071044921875f, 1.0f, dust);
    return float4(col * lum, dens);
}

float sdRoundBox(float2 p, float2 b, float r)
{
    float2 d = (abs(p) - b) + r.xx;
    return (length(max(d, 0.0f.xx)) + min(max(d.x, d.y), 0.0f)) - r;
}

float4 drawCake(float2 p, float aa, float t)
{
    float3 col = 0.0f.xxx;
    float a = 0.0f;
    float3 sponge = float3(0.2599999904632568359375f, 0.12999999523162841796875f, 0.070000000298023223876953125f);
    float3 filling = float3(0.449999988079071044921875f, 0.2599999904632568359375f, 0.1500000059604644775390625f);
    float3 icing = float3(0.17000000178813934326171875f, 0.07999999821186065673828125f, 0.039999999105930328369140625f);
    float3 cream = float3(0.980000019073486328125f, 0.949999988079071044921875f, 0.89999997615814208984375f);
    float2 param = p - float2(0.0f, -0.579999983310699462890625f);
    float2 param_1 = float2(0.7799999713897705078125f, 0.039999999105930328369140625f);
    float param_2 = 0.039999999105930328369140625f;
    float m = smoothstep(aa, -aa, sdRoundBox(param, param_1, param_2));
    col = lerp(col, float3(0.7799999713897705078125f, 0.800000011920928955078125f, 0.819999992847442626953125f), m.xxx);
    a = max(a, m);
    float2 param_3 = p - float2(0.0f, -0.2599999904632568359375f);
    float2 param_4 = float2(0.560000002384185791015625f, 0.2899999916553497314453125f);
    float param_5 = 0.0599999986588954925537109375f;
    float m_1 = smoothstep(aa, -aa, sdRoundBox(param_3, param_4, param_5));
    col = lerp(col, sponge, m_1.xxx);
    a = max(a, m_1);
    float2 param_6 = p - float2(0.0f, -0.2599999904632568359375f);
    float2 param_7 = float2(0.560000002384185791015625f, 0.02999999932944774627685546875f);
    float param_8 = 0.0199999995529651641845703125f;
    float m_2 = smoothstep(aa, -aa, sdRoundBox(param_6, param_7, param_8));
    col = lerp(col, filling, m_2.xxx);
    a = max(a, m_2);
    float2 param_9 = p - float2(0.0f, 0.0599999986588954925537109375f);
    float2 param_10 = float2(0.579999983310699462890625f, 0.070000000298023223876953125f);
    float param_11 = 0.070000000298023223876953125f;
    float m_3 = smoothstep(aa, -aa, sdRoundBox(param_9, param_10, param_11));
    col = lerp(col, icing, m_3.xxx);
    a = max(a, m_3);
    for (int i = 0; i < 6; i++)
    {
        float x = (-0.449999988079071044921875f) + (float(i) * 0.180000007152557373046875f);
        float len = 0.039999999105930328369140625f + (0.0500000007450580596923828125f * frac(sin(float(i) * 12.98980045318603515625f) * 43758.546875f));
        float2 param_12 = p - float2(x, (-0.0199999995529651641845703125f) - (len * 0.5f));
        float2 param_13 = float2(0.0350000001490116119384765625f, len);
        float param_14 = 0.0350000001490116119384765625f;
        float m_4 = smoothstep(aa, -aa, sdRoundBox(param_12, param_13, param_14));
        col = lerp(col, icing, m_4.xxx);
        a = max(a, m_4);
    }
    float2 param_15 = p - float2(-0.119999997317790985107421875f, 0.100000001490116119384765625f);
    float2 param_16 = float2(0.300000011920928955078125f, 0.01200000010430812835693359375f);
    float param_17 = 0.01200000010430812835693359375f;
    float m_5 = smoothstep(aa, -aa, sdRoundBox(param_15, param_16, param_17));
    col = lerp(col, float3(0.4199999868869781494140625f, 0.25f, 0.1500000059604644775390625f), m_5.xxx);
    a = max(a, m_5);
    float _921;
    for (int i_1 = 0; i_1 < 4; i_1++)
    {
        if (i_1 < 2)
        {
            _921 = (-0.4199999868869781494140625f) + (float(i_1) * 0.20000000298023223876953125f);
        }
        else
        {
            _921 = 0.2199999988079071044921875f + (float(i_1 - 2) * 0.20000000298023223876953125f);
        }
        float x_1 = _921;
        float m_6 = smoothstep(aa, -aa, length(p - float2(x_1, 0.1500000059604644775390625f)) - 0.0599999986588954925537109375f);
        col = lerp(col, cream, m_6.xxx);
        a = max(a, m_6);
        float m_7 = smoothstep(aa, -aa, length(p - float2(x_1, 0.20999999344348907470703125f)) - 0.054999999701976776123046875f);
        col = lerp(col, float3(0.699999988079071044921875f, 0.0500000007450580596923828125f, 0.07999999821186065673828125f), m_7.xxx);
        a = max(a, m_7);
    }
    float3 stripe = lerp(1.0f.xxx, float3(0.85000002384185791015625f, 0.1500000059604644775390625f, 0.20000000298023223876953125f), step(0.5f, frac((p.y + p.x) * 14.0f)).xxx);
    float2 param_18 = p - float2(0.0f, 0.300000011920928955078125f);
    float2 param_19 = float2(0.02999999932944774627685546875f, 0.17000000178813934326171875f);
    float param_20 = 0.00999999977648258209228515625f;
    float m_8 = smoothstep(aa, -aa, sdRoundBox(param_18, param_19, param_20));
    col = lerp(col, stripe, m_8.xxx);
    a = max(a, m_8);
    float2 fp = p - float2(0.00999999977648258209228515625f * sin(t * 31.0f), 0.560000002384185791015625f);
    float flame = length(fp * float2(1.0f, 0.550000011920928955078125f + (0.1500000059604644775390625f * step(0.0f, fp.y)))) - 0.04500000178813934326171875f;
    float m_9 = smoothstep(aa, -aa, flame);
    col = lerp(col, lerp(float3(1.0f, 0.550000011920928955078125f, 0.100000001490116119384765625f), float3(1.0f, 0.949999988079071044921875f, 0.60000002384185791015625f), smoothstep(0.0f, -0.039999999105930328369140625f, flame).xxx), m_9.xxx);
    a = max(a, m_9);
    return float4(col, a);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _1383;
    if (_90_U[0].x > 0.5f)
    {
        _1383 = _90_U[0].z;
    }
    else
    {
        _1383 = 1.0f - _90_U[0].z;
    }
    gProgress = _1383;
    gWaveShape = int(_90_U[6].x + 0.5f);
    gVertical = _90_U[7].x > 0.5f;
    int style = int(_90_U[8].x + 0.5f);
    bool _1409 = style > 0;
    bool _1416;
    if (_1409)
    {
        _1416 = _90_U[9].w > 0.0f;
    }
    else
    {
        _1416 = _1409;
    }
    gBorder = _1416;
    gBorderLead = ((style == 2) || (style == 4)) ? 0.25f : 0.0f;
    gBorderTrail = ((style == 3) || (style == 4)) ? 0.1500000059604644775390625f : 0.0f;
    float4 oColor = 0.0f.xxxx;
    bool back = _90_U[1].w > 0.5f;
    float2 px = getLayerPx();
    float2 q = px - _90_U[4].xy;
    bool _1447 = any(bool2(q.x < 0.0f.xx.x, q.y < 0.0f.xx.y));
    bool _1457;
    if (!_1447)
    {
        _1457 = any(bool2(q.x >= _90_U[4].zw.x, q.y >= _90_U[4].zw.y));
    }
    else
    {
        _1457 = _1447;
    }
    if (_1457)
    {
        float2 param = iTexCoord;
        oColor = getInputColor(param);
        if (back)
        {
            float2 nearest = floor(clamp(q, 0.0f.xx, _90_U[4].zw - 0.001000000047497451305389404296875f.xx) / _90_U[5].xy);
            float2 param_1 = nearest;
            float reveal = clamp((cellProgress(param_1) * 2.0f) - 1.0f, 0.0f, 1.0f);
            oColor.w *= reveal;
        }
    }
    else
    {
        float2 cell = floor(q / _90_U[5].xy);
        float2 cellUV = (q - (cell * _90_U[5].xy)) / _90_U[5].xy;
        float2 param_2 = cell;
        float local = cellProgress(param_2);
        float squash = abs(cos(local * 3.1415927410125732421875f));
        float theta = local * 3.1415927410125732421875f;
        float cT = cos(theta);
        float sT = sin(theta);
        float dist = 2.5f * max(_90_U[4].z, _90_U[4].w);
        float2 centre = ((cell + 0.5f.xx) * _90_U[5].xy) - (_90_U[4].zw * 0.5f);
        float2 screen = centre + ((cellUV - 0.5f.xx) * _90_U[5].xy);
        if (!gVertical)
        {
            centre = centre.yx;
            screen = screen.yx;
        }
        bool onPanel = false;
        float2 panelUV = cellUV;
        float den = (dist * cT) + (screen.x * sT);
        if (abs(den) > 0.001000000047497451305389404296875f)
        {
            float u = (dist * (screen.x - centre.x)) / den;
            float s = dist / (dist - (u * sT));
            float v = (screen.y / s) - centre.y;
            if (local > 0.5f)
            {
                u = -u;
            }
            float2 _1620;
            if (gVertical)
            {
                _1620 = float2(u, v);
            }
            else
            {
                _1620 = float2(v, u);
            }
            float2 m = _1620;
            panelUV = (m / _90_U[5].xy) + 0.5f.xx;
            bool _1643 = (dist - (u * sT)) > 0.0f;
            bool _1651;
            if (_1643)
            {
                _1651 = all(bool2(panelUV.x >= (-0.00200000009499490261077880859375f).xx.x, panelUV.y >= (-0.00200000009499490261077880859375f).xx.y));
            }
            else
            {
                _1651 = _1643;
            }
            bool _1659;
            if (_1651)
            {
                _1659 = all(bool2(panelUV.x <= 1.00199997425079345703125f.xx.x, panelUV.y <= 1.00199997425079345703125f.xx.y));
            }
            else
            {
                _1659 = _1651;
            }
            onPanel = _1659;
            panelUV = clamp(panelUV, 0.0f.xx, 1.0f.xx);
        }
        bool _1672;
        if (onPanel)
        {
            _1672 = (!back) || (local > 0.5f);
        }
        else
        {
            _1672 = onPanel;
        }
        if (_1672)
        {
            float2 src = _90_U[4].xy + ((cell + panelUV) * _90_U[5].xy);
            float2 param_3 = src;
            float4 _1690 = getLayerColor(param_3);
            float4 panel = _1690;
            float4 _1693 = panel;
            float3 _1695 = _1693.xyz * lerp(0.4000000059604644775390625f, 1.0f, squash);
            panel.x = _1695.x;
            panel.y = _1695.y;
            panel.z = _1695.z;
            bool _1704;
            if (back)
            {
                _1704 = local > 0.5f;
            }
            else
            {
                _1704 = local <= 0.5f;
            }
            bool showingFace = _1704;
            float2 param_4 = cell;
            float amount = cellBorder(param_4);
            if (showingFace && (amount > 0.0f))
            {
                float2 _1725;
                if (gVertical)
                {
                    _1725 = float2(_90_U[5].x * squash, _90_U[5].y);
                }
                else
                {
                    _1725 = float2(_90_U[5].x, _90_U[5].y * squash);
                }
                float2 rimScale = _1725;
                float2 edge = min(panelUV, 1.0f.xx - panelUV) * rimScale;
                float _line = 1.0f - smoothstep(0.5f, 1.5f, min(edge.x, edge.y));
                float4 border = _90_U[9];
                border.w *= (_line * amount);
                float4 param_5 = panel;
                float4 param_6 = border;
                panel = alphaOver(param_5, param_6);
            }
            oColor = panel;
        }
        else
        {
            if (!back)
            {
                if (_90_U[10].x > 0.5f)
                {
                    oColor = float4(0.0f, 0.0f, 0.0f, 1.0f);
                    if (_90_U[13].x > 0.5f)
                    {
                        float2 screenPx = _90_U[16].xy + px;
                        float t = _90_U[0].z * _90_U[0].w;
                        float2 param_7 = screenPx;
                        float param_8 = t;
                        float3 stars = starField(param_7, param_8);
                        if (_90_U[14].x > 0.5f)
                        {
                            float2 param_9 = screenPx;
                            float param_10 = t;
                            float4 neb = nebula(param_9, param_10);
                            float3 _1834 = min(neb.xyz + (stars * (1.0f - (0.60000002384185791015625f * neb.w))), 1.0f.xxx);
                            oColor.x = _1834.x;
                            oColor.y = _1834.y;
                            oColor.z = _1834.z;
                        }
                        else
                        {
                            oColor.x = stars.x;
                            oColor.y = stars.y;
                            oColor.z = stars.z;
                        }
                    }
                }
                bool _1852 = _90_U[11].x > 0.5f;
                bool _1862;
                if (_1852)
                {
                    _1862 = all(bool2(_90_U[4].zw.x >= 384.0f.xx.x, _90_U[4].zw.y >= 384.0f.xx.y));
                }
                else
                {
                    _1862 = _1852;
                }
                if (_1862)
                {
                    float2 centre_1 = 64.0f.xx + (_90_U[12].xy * (_90_U[4].zw - 128.0f.xx));
                    float2 c = ((q - centre_1) / 64.0f.xx) * 0.800000011920928955078125f;
                    c.y = -c.y;
                    float2 _1892 = abs(c);
                    if (all(bool2(_1892.x <= 0.819999992847442626953125f.xx.x, _1892.y <= 0.819999992847442626953125f.xx.y)))
                    {
                        float2 param_11 = c;
                        float param_12 = 0.012500000186264514923095703125f;
                        float param_13 = _90_U[0].z * _90_U[0].w;
                        float4 param_14 = oColor;
                        float4 param_15 = drawCake(param_11, param_12, param_13);
                        oColor = alphaOver(param_14, param_15);
                    }
                }
            }
        }
    }
    float4 param_16 = oColor;
    setOutputColor(param_16);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
