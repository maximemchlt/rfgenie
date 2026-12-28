cbuffer Inputs : register(b0)
{
    float4 _64_U[32] : packoffset(c0);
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

static float gAmp;
static float gThroat;
static float gFloor;
static float gProgress;
static float2 gAxes;
static float gFog;
static float gWinSize;
static float gWinAlpha;
static float gSheetScale;
static float gWinDepth;

float bounceTime()
{
    float total = 0.0f;
    float e = 1.0f;
    for (int i = 0; i < 3; i++)
    {
        e *= _64_U[9].x;
        total += (2.0f * e);
    }
    return total;
}

float bounceDip(float s)
{
    float start = 0.0f;
    float e = 1.0f;
    for (int i = 0; i < 3; i++)
    {
        e *= _64_U[9].x;
        float dur = 2.0f * e;
        if (s < (start + dur))
        {
            float x = (s - start) / dur;
            return (((e * e) * 4.0f) * x) * (1.0f - x);
        }
        start += dur;
    }
    return 0.0f;
}

float span(float2 t)
{
    return smoothstep(t.x, t.y, gProgress);
}

float fallSpan(float2 t)
{
    float x = clamp((gProgress - t.x) / (t.y - t.x), 0.0f, 1.0f);
    return x * x;
}

float shapeNorm(float2 v)
{
    float2 a = abs(v);
    return pow(pow(a.x, 2.5f) + pow(a.y, 2.5f), 0.4000000059604644775390625f);
}

float surfaceDepth(float u)
{
    if ((u >= 1.0f) || (gAmp <= 0.0f))
    {
        return 0.0f;
    }
    float d = max(u - gThroat, 0.0f) + gFloor;
    return ((gAmp * (1.0f - u)) * (1.0f - u)) / pow(d, 1.0f);
}

float project(float u)
{
    float param = u;
    return (u * 1.5f) / (1.5f + surfaceDepth(param));
}

float unproject(float uq)
{
    if ((uq >= 1.0f) || (gAmp <= 0.0f))
    {
        return uq;
    }
    float lo = 0.0f;
    float hi = 1.0f;
    for (int i = 0; i < 24; i++)
    {
        float mid = 0.5f * (lo + hi);
        float param = mid;
        if (project(param) < uq)
        {
            lo = mid;
        }
        else
        {
            hi = mid;
        }
    }
    return 0.5f * (lo + hi);
}

float2 getLayerPx()
{
    return _64_U[3].xy + (iTexCoord * _64_U[3].zw);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _64_U[1].xy) - _64_U[1].z.xx) / (_64_U[1].xy - (2.0f * _64_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _97 = p.x > (-0.00999999977648258209228515625f);
    bool _104;
    if (_97)
    {
        _104 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _104 = _97;
    }
    bool _111;
    if (_104)
    {
        _111 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _111 = _104;
    }
    bool _117;
    if (_111)
    {
        _117 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _117 = _111;
    }
    if (_117)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _134 = color.w;
        float4 _136 = color;
        float3 _139 = _136.xyz / _134.xxx;
        color.x = _139.x;
        color.y = _139.y;
        color.z = _139.z;
    }
    return color;
}

void sheetAt(float2 px, float2 v, float uq, out float2 sheetPx, out float bright)
{
    if ((uq >= 1.0f) || (gAmp <= 0.0f))
    {
        sheetPx = px;
        bright = 1.0f;
        return;
    }
    float param = uq;
    float u = unproject(param);
    sheetPx = _64_U[4].xy + ((v * (u / max(uq, 9.9999999747524270787835121154785e-07f))) * gAxes);
    float param_1 = u;
    float h = surfaceDepth(param_1);
    float param_2 = u + 0.001000000047497451305389404296875f;
    float slope = (surfaceDepth(param_2) - h) / (-0.001000000047497451305389404296875f);
    slope = max(slope, 0.0f) / (1.0f + max(slope, 0.0f));
    float2 _433;
    if (uq > 9.9999997473787516355514526367188e-06f)
    {
        _433 = normalize(v);
    }
    else
    {
        _433 = 0.0f.xx;
    }
    float2 dir = _433;
    bright = max(exp((-h) * gFog) * (1.0f + ((0.3499999940395355224609375f * dot(dir, 0.707099974155426025390625f.xx)) * slope)), 0.0f);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _461;
    if (_64_U[0].x > 0.5f)
    {
        _461 = _64_U[0].z;
    }
    else
    {
        _461 = 1.0f - _64_U[0].z;
    }
    gProgress = _461;
    gFog = 0.89999997615814208984375f / max(_64_U[8].x, 0.0500000007450580596923828125f);
    bool bounceOn = _64_U[9].x > 0.001000000047497451305389404296875f;
    bool _486 = bounceOn && true;
    bool _492;
    if (_486)
    {
        _492 = _64_U[0].x > 0.5f;
    }
    else
    {
        _492 = _486;
    }
    bool openBounce = _492;
    bool _495 = bounceOn && true;
    bool _502;
    if (_495)
    {
        _502 = !(_64_U[0].x > 0.5f);
    }
    else
    {
        _502 = _495;
    }
    bool closeBounce = _502;
    float dip = 0.0f;
    bool landed = false;
    float landAt = 1.0f;
    if ((openBounce || closeBounce) && true)
    {
        float knee = openBounce ? 0.449999988079071044921875f : 0.699999988079071044921875f;
        float speed = 1.0f + bounceTime();
        float fallDur = (1.0f - knee) / speed;
        landAt = knee + fallDur;
        float _534;
        if (_64_U[0].z <= knee)
        {
            _534 = _64_U[0].z;
        }
        else
        {
            _534 = min(knee + ((_64_U[0].z - knee) * speed), 1.0f);
        }
        float p = _534;
        float _553;
        if (_64_U[0].x > 0.5f)
        {
            _553 = p;
        }
        else
        {
            _553 = 1.0f - p;
        }
        gProgress = _553;
        if (_64_U[0].z > landAt)
        {
            landed = true;
            float param = (_64_U[0].z - landAt) / fallDur;
            dip = bounceDip(param);
        }
    }
    else
    {
        if (openBounce || closeBounce)
        {
            bool2 _587 = openBounce.xx;
            float2 fall = float2(_587.x ? float2(0.449999988079071044921875f, 1.0f).x : float2(0.0f, 0.300000011920928955078125f).x, _587.y ? float2(0.449999988079071044921875f, 1.0f).y : float2(0.0f, 0.300000011920928955078125f).y);
            float fallTime = fall.y - fall.x;
            float mainPart = 1.0f / (1.0f + (bounceTime() * fallTime));
            float p_1 = min(_64_U[0].z / mainPart, 1.0f);
            float _610;
            if (_64_U[0].x > 0.5f)
            {
                _610 = p_1;
            }
            else
            {
                _610 = 1.0f - p_1;
            }
            gProgress = _610;
            landAt = mainPart;
            if (_64_U[0].z > mainPart)
            {
                landed = true;
                float param_1 = (_64_U[0].z - mainPart) / (mainPart * fallTime);
                dip = bounceDip(param_1);
            }
        }
    }
    float2 param_2 = float2(0.0f, 0.300000011920928955078125f);
    float sink = span(param_2);
    if (closeBounce)
    {
        float x = clamp((0.300000011920928955078125f - gProgress) / 0.300000011920928955078125f, 0.0f, 1.0f);
        sink = (1.0f - (x * x)) + dip;
    }
    float2 param_3 = float2(0.0500000007450580596923828125f, 0.5f);
    float widen = span(param_3);
    float _658;
    if (openBounce)
    {
        float2 param_4 = float2(0.449999988079071044921875f, 1.0f);
        _658 = fallSpan(param_4) - dip;
    }
    else
    {
        float2 param_5 = float2(0.449999988079071044921875f, 1.0f);
        _658 = span(param_5);
    }
    float flatT = _658;
    if (closeBounce && landed)
    {
        sink = 1.0f;
        widen = 1.0f;
        flatT = 1.0f - dip;
    }
    float _678;
    if (openBounce)
    {
        float2 param_6 = float2(0.4000000059604644775390625f, 1.0f);
        _678 = fallSpan(param_6) - (dip * 0.0f);
    }
    else
    {
        float2 param_7 = float2(0.4000000059604644775390625f, 0.949999988079071044921875f);
        _678 = span(param_7);
    }
    float riseT = _678;
    if (openBounce && true)
    {
        float x_1 = clamp((_64_U[0].z - 0.4000000059604644775390625f) / (landAt - 0.4000000059604644775390625f), 0.0f, 1.0f);
        riseT = (x_1 * x_1) - (dip * 0.0f);
    }
    float flatness = 1.0f - flatT;
    float _716;
    if (closeBounce)
    {
        _716 = max(flatT, 1.0f - sink);
    }
    else
    {
        _716 = flatT;
    }
    float floorT = _716;
    gFloor = 0.00200000009499490261077880859375f + ((1.0f * floorT) * floorT);
    gAmp = ((0.5f * sink) * lerp(0.60000002384185791015625f, 1.0f, widen)) * flatness;
    gThroat = ((_64_U[7].x * sink) * lerp(0.3499999940395355224609375f, 1.0f, widen)) * flatness;
    gAxes = _64_U[5].xy * lerp(0.550000011920928955078125f, 1.0f, widen);
    gWinSize = exp((-3.506557941436767578125f) * (1.0f - riseT));
    float2 param_8 = float2(0.37999999523162841796875f, 0.4799999892711639404296875f);
    gWinAlpha = span(param_8);
    gSheetScale = exp((-2.120263576507568359375f) * (1.0f - riseT));
    float2 param_9 = _64_U[6].xy / gAxes;
    float extent = (shapeNorm(param_9) * gWinSize) / 0.89999997615814208984375f;
    float _791;
    if (extent >= 1.0f)
    {
        _791 = 0.0f;
    }
    else
    {
        float param_10 = extent;
        float param_11 = unproject(param_10);
        _791 = surfaceDepth(param_11);
    }
    gWinDepth = _791;
    float2 px = getLayerPx();
    float2 v = (px - _64_U[4].xy) / gAxes;
    float2 param_12 = v;
    float uq = shapeNorm(param_12);
    float4 oColor;
    if (_64_U[1].w < 0.5f)
    {
        if ((uq >= 1.0f) || (gAmp <= 0.0f))
        {
            float2 param_13 = iTexCoord;
            oColor = getInputColor(param_13);
        }
        else
        {
            float2 param_14 = px;
            float2 param_15 = v;
            float param_16 = uq;
            float2 param_17;
            float param_18;
            sheetAt(param_14, param_15, param_16, param_17, param_18);
            float2 sheetPx = param_17;
            float bright = param_18;
            float2 param_19 = iTexCoord + ((sheetPx - px) / _64_U[3].zw);
            oColor = getInputColor(param_19);
            float4 _857 = oColor;
            float3 _859 = _857.xyz * bright;
            oColor.x = _859.x;
            oColor.y = _859.y;
            oColor.z = _859.z;
            oColor.w = 1.0f;
        }
    }
    else
    {
        if (true)
        {
            if (((gAmp <= 0.0f) && (gSheetScale >= 0.99989998340606689453125f)) && (gWinAlpha >= 1.0f))
            {
                float2 param_20 = iTexCoord;
                oColor = getInputColor(param_20);
            }
            else
            {
                float2 param_21 = px;
                float2 param_22 = v;
                float param_23 = uq;
                float2 param_24;
                float param_25;
                sheetAt(param_21, param_22, param_23, param_24, param_25);
                float2 sheetPx_1 = param_24;
                float bright_1 = param_25;
                float2 srcPx = _64_U[4].xy + ((sheetPx_1 - _64_U[4].xy) / max(gSheetScale, 9.9999997473787516355514526367188e-05f).xx);
                float2 tc = iTexCoord + ((srcPx - px) / _64_U[3].zw);
                oColor = 0.0f.xxxx;
                bool _925 = all(bool2(tc.x >= 0.0f.xx.x, tc.y >= 0.0f.xx.y));
                bool _932;
                if (_925)
                {
                    _932 = all(bool2(tc.x <= 1.0f.xx.x, tc.y <= 1.0f.xx.y));
                }
                else
                {
                    _932 = _925;
                }
                if (_932)
                {
                    float2 param_26 = tc;
                    oColor = getInputColor(param_26);
                }
                float4 _939 = oColor;
                float3 _941 = _939.xyz * bright_1;
                oColor.x = _941.x;
                oColor.y = _941.y;
                oColor.z = _941.z;
                oColor.w *= gWinAlpha;
            }
            float4 param_27 = oColor;
            setOutputColor(param_27);
            return;
        }
        float P = gWinSize;
        if ((P >= 0.99989998340606689453125f) && (gWinAlpha >= 1.0f))
        {
            float2 param_28 = iTexCoord;
            oColor = getInputColor(param_28);
        }
        else
        {
            float2 srcPx_1 = _64_U[4].xy + ((px - _64_U[4].xy) / max(P, 9.9999997473787516355514526367188e-05f).xx);
            float2 tc_1 = iTexCoord + ((srcPx_1 - px) / _64_U[3].zw);
            oColor = 0.0f.xxxx;
            bool _996 = all(bool2(tc_1.x >= 0.0f.xx.x, tc_1.y >= 0.0f.xx.y));
            bool _1002;
            if (_996)
            {
                _1002 = all(bool2(tc_1.x <= 1.0f.xx.x, tc_1.y <= 1.0f.xx.y));
            }
            else
            {
                _1002 = _996;
            }
            if (_1002)
            {
                float2 param_29 = tc_1;
                oColor = getInputColor(param_29);
            }
            float4 _1014 = oColor;
            float3 _1016 = _1014.xyz * exp(((-gWinDepth) * gFog) * 0.5f);
            oColor.x = _1016.x;
            oColor.y = _1016.y;
            oColor.z = _1016.z;
            oColor.w *= gWinAlpha;
        }
    }
    float4 param_30 = oColor;
    setOutputColor(param_30);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
