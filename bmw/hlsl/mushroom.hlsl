cbuffer Inputs : register(b0)
{
    float4 _126_U[32] : packoffset(c0);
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

float eightBitScale(float progress)
{
    float scale = 1.0f;
    if (progress <= 0.100000001490116119384765625f)
    {
        scale = 0.25f;
    }
    else
    {
        if (progress <= 0.20000000298023223876953125f)
        {
            scale = 0.5f;
        }
        else
        {
            if (progress <= 0.300000011920928955078125f)
            {
                scale = 0.25f;
            }
            else
            {
                if (progress <= 0.4000000059604644775390625f)
                {
                    scale = 0.5f;
                }
                else
                {
                    if (progress <= 0.5f)
                    {
                        scale = 0.25f;
                    }
                    else
                    {
                        if (progress <= 0.60000002384185791015625f)
                        {
                            scale = 0.5f;
                        }
                        else
                        {
                            if (progress <= 0.699999988079071044921875f)
                            {
                                scale = 1.0f;
                            }
                            else
                            {
                                if (progress <= 0.800000011920928955078125f)
                                {
                                    scale = 0.25f;
                                }
                                else
                                {
                                    if (progress <= 0.89999997615814208984375f)
                                    {
                                        scale = 0.5f;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    return scale;
}

float easeInOutSine(float t)
{
    return (-0.5f) * (cos(3.1415927410125732421875f * t) - 1.0f);
}

float easeInQuad(float x)
{
    return x * x;
}

float2 scaleUV(inout float2 uv, float2 scale)
{
    uv = (uv * 2.0f) - 1.0f.xx;
    uv /= lerp(1.0f.xx, 0.0f.xx, scale);
    uv = (uv * 0.5f) + 0.5f.xx;
    return uv;
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _126_U[1].xy) - _126_U[1].z.xx) / (_126_U[1].xy - (2.0f * _126_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _159 = p.x > (-0.00999999977648258209228515625f);
    bool _166;
    if (_159)
    {
        _166 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _166 = _159;
    }
    bool _173;
    if (_166)
    {
        _173 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _173 = _166;
    }
    bool _179;
    if (_173)
    {
        _179 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _179 = _173;
    }
    if (_179)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _196 = color.w;
        float4 _197 = color;
        float3 _200 = _197.xyz / _196.xxx;
        color.x = _200.x;
        color.y = _200.y;
        color.z = _200.z;
    }
    return color;
}

float2 hash21(float p)
{
    float3 p3 = frac(p.xxx * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xx + p3.yz) * p3.zy);
}

float zeroStartEnd(float t, float max_size, float power)
{
    float s = ((-1.0f) * pow(abs((t - 0.5f) / 0.5f), power)) + 1.0f;
    s = clamp(s, 0.0f, 1.0f) * max_size;
    return s;
}

float2 rotate(float2 a, float angle, float2 center)
{
    return float2(((cos(angle) * (a.x - center.x)) + (sin(angle) * (a.y - center.y))) + center.x, ((cos(angle) * (a.y - center.y)) - (sin(angle) * (a.x - center.x))) + center.y);
}

float easeInExpo(float t)
{
    float _290;
    if (t == 0.0f)
    {
        _290 = 0.0f;
    }
    else
    {
        _290 = pow(2.0f, 10.0f * (t - 1.0f));
    }
    return _290;
}

float easeInSine(float t)
{
    return 1.0f - cos((t * 3.1415927410125732421875f) / 2.0f);
}

float getSpark(inout float2 uv, float2 center, inout float brightness, inout float size, float rotation)
{
    brightness = clamp(brightness, 0.001000000047497451305389404296875f, 1.0f);
    size = clamp(size, 0.001000000047497451305389404296875f, 1.0f);
    float bn = lerp(0.0f, 0.070000000298023223876953125f, brightness);
    uv += 0.5f.xx;
    uv -= center;
    float2 param = uv;
    float2 param_1 = (1.0f - size).xx;
    float2 _667 = scaleUV(param, param_1);
    uv = _667;
    float2 param_2 = uv;
    float param_3 = rotation;
    float2 param_4 = 0.5f.xx;
    uv = rotate(param_2, param_3, param_4);
    float param_5 = bn;
    float p = lerp(-1.0f, 1000.0f, easeInExpo(param_5));
    float m = lerp(0.0f, 1.0f, clamp(pow(abs(uv.x - 0.5f) * 2.0f, p) + pow(abs(uv.y - 0.5f) * 2.0f, p), 0.0f, 1.0f));
    float param_6 = 1.0f - (m - bn);
    float mask = easeInSine(param_6) - 0.0040000001899898052215576171875f;
    mask = clamp(mask, 0.0f, 1.0f);
    return mask;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _230 = under.w == 0.0f;
    bool _236;
    if (_230)
    {
        _236 = over.w == 0.0f;
    }
    else
    {
        _236 = _230;
    }
    if (_236)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

float4 getSparks(float progress)
{
    float aspect = _126_U[1].x / _126_U[1].y;
    float2 uv = iTexCoord * float2(aspect, 1.0f);
    float4 result = 0.0f.xxxx;
    float xEdge = ((-1.0f) * pow(abs(uv.x - (aspect * 0.5f)) / (aspect * 0.5f), 8.0f)) + 1.0f;
    xEdge = clamp(xEdge, 0.0f, 1.0f);
    float2 h = 0.0f.xx;
    float y = 0.0f;
    float x = 0.0f;
    for (float xusp = 0.0f; xusp < _126_U[5].x; xusp += 1.0f)
    {
        float param = xusp + _126_U[18].x;
        h = hash21(param);
        y = lerp(0.0f - h.y, 1.0f + (1.0f - h.y), progress);
        y = clamp(y, 0.0f, 1.0f);
        x = 0.660000026226043701171875f * sin(h.x * 6.280000209808349609375f);
        x += (0.5f * aspect);
        float param_1 = y;
        float param_2 = 1.0f;
        float param_3 = 4.0f;
        float param_4 = y;
        float param_5 = 0.5f;
        float param_6 = 4.0f;
        float2 param_7 = uv;
        float2 param_8 = float2(x, y);
        float param_9 = zeroStartEnd(param_1, param_2, param_3) * xEdge;
        float param_10 = zeroStartEnd(param_4, param_5, param_6) * xEdge;
        float param_11 = (progress * 6.280000209808349609375f) * _126_U[7].x;
        float _1020 = getSpark(param_7, param_8, param_9, param_10, param_11);
        float a4ps = _1020;
        float4 param_12 = result;
        float4 param_13 = float4(_126_U[6].x, _126_U[6].y, _126_U[6].z, _126_U[6].w * a4ps);
        result = alphaOver(param_12, param_13);
    }
    return result;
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

float remap(float value, float oldMin, float oldMax, float newMin, float newMax)
{
    return clamp(newMin + (((value - oldMin) * (newMax - newMin)) / (oldMax - oldMin)), newMin, newMax);
}

float4 getRays(float progress)
{
    float2 rayUV = iTexCoord;
    rayUV *= float2(10.0f, 0.5f);
    rayUV.y += (progress * (-1.0f));
    rayUV.x += _126_U[18].y;
    float2 param = rayUV;
    float ray = simplex2D(param);
    float param_1 = iTexCoord.y;
    float param_2 = 1.0f;
    float param_3 = 8.0f;
    ray *= zeroStartEnd(param_1, param_2, param_3);
    float param_4 = iTexCoord.x;
    float param_5 = 1.0f;
    float param_6 = 8.0f;
    ray *= zeroStartEnd(param_4, param_5, param_6);
    float param_7 = progress;
    float param_8 = 1.0f;
    float param_9 = 8.0f;
    ray *= zeroStartEnd(param_7, param_8, param_9);
    float param_10 = ray * 1.10000002384185791015625f;
    float param_11 = 0.0f;
    float param_12 = 1.0f;
    float param_13 = -5.0f;
    float param_14 = 1.0f;
    ray = remap(param_10, param_11, param_12, param_13, param_14);
    float alpha = clamp(_126_U[8].w * ray, 0.0f, 1.0f);
    return float4(_126_U[8].x, _126_U[8].y, _126_U[8].z, alpha);
}

float3 getPosByAngle(float angle)
{
    return float3(cos(angle), sin(angle), 0.0f);
}

float getStar(float2 uv, float2 center, float npoints, float radiusRatio, float size, inout float rotation)
{
    float radiusMax = 1.0f;
    float radiusMin = radiusMax * radiusRatio;
    float PI = 3.141592502593994140625f;
    float starangle = (2.0f * PI) / npoints;
    rotation += ((PI / 2.0f) - (starangle / 1.0f));
    float param = rotation;
    float3 p0 = getPosByAngle(param) * (radiusMax * size);
    float param_1 = starangle + rotation;
    float3 p1 = getPosByAngle(param_1) * (radiusMin * size);
    float2 curPosuv = uv - center;
    float curRadius = length(curPosuv);
    float curPosAngle = atan2(curPosuv.y, curPosuv.x) - rotation;
    float a = frac(curPosAngle / starangle);
    if (a >= 0.5f)
    {
        a = 1.0f - a;
    }
    a *= starangle;
    float param_2 = a + rotation;
    float3 curPos = getPosByAngle(param_2) * curRadius;
    float3 dir0 = p1 - p0;
    float3 dir1 = curPos - p0;
    return step(0.0f, cross(dir0, dir1).z);
}

float4 getStarColor(inout float v, float alpha)
{
    v = clamp(v, 0.0f, 1.0f);
    float steps[6];
    steps[0] = 0.0f;
    steps[1] = 0.16660000383853912353515625f;
    steps[2] = 0.3332000076770782470703125f;
    steps[3] = 0.4997999966144561767578125f;
    steps[4] = 0.666400015354156494140625f;
    steps[5] = 0.833000004291534423828125f;
    float4 colors[6];
    colors[0] = _126_U[12];
    colors[1] = _126_U[13];
    colors[2] = _126_U[14];
    colors[3] = _126_U[15];
    colors[4] = _126_U[16];
    colors[5] = _126_U[17];
    for (int i = 0; i < 6; i++)
    {
        colors[i].w = alpha * colors[i].w;
    }
    if (v <= steps[0])
    {
        return colors[0];
    }
    if (v >= steps[5])
    {
        return colors[5];
    }
    for (int i_1 = 0; i_1 < 5; i_1++)
    {
        if (v <= steps[i_1 + 1])
        {
            float t = (v - steps[i_1]) / (steps[i_1 + 1] - steps[i_1]);
            return lerp(colors[i_1], colors[i_1 + 1], t.xxxx);
        }
    }
    return float4(0.0f, 0.0f, 0.0f, 1.0f);
}

float4 getStars(float2 starUV, float aspect, float progress, float oColorAlpha)
{
    float4 result = 0.0f.xxxx;
    float2 h = 0.0f.xx;
    float y = 0.0f;
    for (float r = 0.0f; r < _126_U[9].x; r += 1.0f)
    {
        float spread = r * (1.0f / _126_U[9].x);
        y = lerp(0.0f - spread, 1.0f + (1.0f - spread), 1.0f - progress);
        y = clamp(y, 9.9999997473787516355514526367188e-06f, 0.999989986419677734375f);
        for (float s = 0.0f; s < _126_U[11].x; s += 1.0f)
        {
            float param = y;
            float param_1 = 0.100000001490116119384765625f;
            float param_2 = 2.0f;
            float2 param_3 = starUV;
            float2 param_4 = float2((sin(((progress * _126_U[10].x) * 6.280000209808349609375f) + (s * (6.280000209808349609375f / _126_U[11].x))) * aspect) * 0.3300000131130218505859375f, y);
            float param_5 = 5.0f;
            float param_6 = 0.5f;
            float param_7 = zeroStartEnd(param, param_1, param_2);
            float param_8 = 0.0f;
            float _1189 = getStar(param_3, param_4, param_5, param_6, param_7, param_8);
            float a5ps = _1189;
            a5ps = clamp(a5ps, 0.0f, 1.0f);
            float depth = cos(((progress * _126_U[10].x) * 6.280000209808349609375f) + (s * (6.280000209808349609375f / _126_U[11].x)));
            if (depth < 0.0f)
            {
                float param_9 = y;
                float param_10 = a5ps;
                float4 _1213 = getStarColor(param_9, param_10);
                float4 param_11 = result;
                float4 param_12 = _1213;
                result = alphaOver(param_11, param_12);
            }
            else
            {
                float param_13 = y;
                float param_14 = a5ps;
                float4 _1223 = getStarColor(param_13, param_14);
                float4 param_15 = _1223 * (1.0f - oColorAlpha);
                float4 param_16 = result;
                result = alphaOver(param_15, param_16);
            }
        }
    }
    return result;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _1242;
    if (_126_U[0].x > 0.5f)
    {
        _1242 = 1.0f - _126_U[0].z;
    }
    else
    {
        _1242 = _126_U[0].z;
    }
    float progress = _1242;
    float4 oColor = 0.0f.xxxx;
    float param = progress;
    float scale8bit = eightBitScale(param);
    float param_1 = progress;
    float param_2 = progress;
    float2 scaleV2 = float2(easeInOutSine(param_1), easeInQuad(param_2));
    float2 fscale = lerp(scale8bit.xx, scaleV2, _126_U[4].x.xx);
    float2 param_3 = iTexCoord;
    float2 param_4 = fscale;
    float2 _1277 = scaleUV(param_3, param_4);
    float2 param_5 = _1277;
    oColor = getInputColor(param_5);
    float oColorAlpha = oColor.w;
    float aspect = _126_U[1].x / _126_U[1].y;
    float2 starUV = float2(iTexCoord.x - 0.5f, 1.0f - iTexCoord.y) * float2(aspect, 1.0f);
    if (_126_U[5].x > 0.0f)
    {
        float param_6 = progress;
        float4 param_7 = oColor;
        float4 param_8 = getSparks(param_6);
        oColor = alphaOver(param_7, param_8);
    }
    if (_126_U[8].w > 0.0f)
    {
        float param_9 = progress;
        float4 param_10 = oColor;
        float4 param_11 = getRays(param_9);
        oColor = alphaOver(param_10, param_11);
    }
    bool _1326 = _126_U[9].x > 0.0f;
    bool _1332;
    if (_1326)
    {
        _1332 = _126_U[11].x > 0.0f;
    }
    else
    {
        _1332 = _1326;
    }
    if (_1332)
    {
        float2 param_12 = starUV;
        float param_13 = aspect;
        float param_14 = progress;
        float param_15 = oColorAlpha;
        float4 param_16 = oColor;
        float4 param_17 = getStars(param_12, param_13, param_14, param_15);
        oColor = alphaOver(param_16, param_17);
    }
    float4 param_18 = oColor;
    setOutputColor(param_18);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
