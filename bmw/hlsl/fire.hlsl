cbuffer Inputs : register(b0)
{
    float4 _94_U[32] : packoffset(c0);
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
    float3 _803 = hash33(param);
    float4 d;
    d.x = dot((-0.5f).xxx + _803, x);
    float3 param_1 = s + i1;
    float3 _813 = hash33(param_1);
    d.y = dot((-0.5f).xxx + _813, x1);
    float3 param_2 = s + i2;
    float3 _823 = hash33(param_2);
    d.z = dot((-0.5f).xxx + _823, x2);
    float3 param_3 = s + 1.0f.xxx;
    float3 _833 = hash33(param_3);
    d.w = dot((-0.5f).xxx + _833, x3);
    w *= w;
    w *= w;
    d *= w;
    return (dot(d, 52.0f.xxxx) * 0.5f) + 0.5f;
}

float simplex3DFractal(float3 m)
{
    float3 param = mul(float3x3(float3(-0.37000000476837158203125f, 0.36000001430511474609375f, 0.85000002384185791015625f), float3(-0.14000000059604644775390625f, -0.930000007152557373046875f, 0.3400000035762786865234375f), float3(0.920000016689300537109375f, 0.00999999977648258209228515625f, 0.4000000059604644775390625f)), m);
    float3 param_1 = mul(float3x3(float3(-0.550000011920928955078125f, -0.38999998569488525390625f, 0.7400000095367431640625f), float3(0.3300000131130218505859375f, -0.910000026226043701171875f, -0.23999999463558197021484375f), float3(0.769999980926513671875f, 0.119999997317790985107421875f, 0.62999999523162841796875f)), m * 2.0f);
    float3 param_2 = mul(float3x3(float3(-0.709999978542327880859375f, 0.519999980926513671875f, -0.4699999988079071044921875f), float3(-0.07999999821186065673828125f, -0.7200000286102294921875f, -0.680000007152557373046875f), float3(-0.699999988079071044921875f, -0.449999988079071044921875f, 0.560000002384185791015625f)), m * 4.0f);
    float3 param_3 = m * 8.0f;
    return (((0.533333301544189453125f * simplex3D(param)) + (0.266666710376739501953125f * simplex3D(param_1))) + (0.1333332955837249755859375f * simplex3D(param_2))) + (0.066666699945926666259765625f * simplex3D(param_3));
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

float easeOutQuad(float x)
{
    return ((-1.0f) * x) * (x - 2.0f);
}

float getEdgeMask(float2 uv, float2 maxUV, float fadeWidth)
{
    float mask = 1.0f;
    if (!(_94_U[0].y > 0.5f))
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
    float padding = max(0.0f, _94_U[1].z - (fadePixels * offset));
    float2 uv = (iTexCoord * _94_U[1].xy) - padding.xx;
    float2 param = uv;
    float2 param_1 = _94_U[1].xy - (2.0f * padding).xx;
    float param_2 = fadePixels;
    return getEdgeMask(param, param_1, param_2);
}

float2 effectMask(float hideTime, float fadeWidth, float edgeFadeWidth)
{
    float param = _94_U[0].z;
    float progress = easeOutQuad(param);
    float burnProgress = clamp(progress / hideTime, 0.0f, 1.0f);
    float afterBurnProgress = clamp((progress - hideTime) / (1.0f - hideTime), 0.0f, 1.0f);
    bool _1036;
    if (_94_U[0].x > 0.5f)
    {
        _1036 = _94_U[15].x > 0.5f;
    }
    else
    {
        _1036 = _94_U[14].x > 0.5f;
    }
    bool bottomToTop = _1036;
    float _1051;
    if (bottomToTop)
    {
        _1051 = 1.0f - iTexCoord.y;
    }
    else
    {
        _1051 = iTexCoord.y;
    }
    float y = _1051;
    float t = y * (1.0f - fadeWidth);
    float windowMask = 1.0f - clamp((burnProgress - t) / fadeWidth, 0.0f, 1.0f);
    float effectMask_1 = clamp((t * (1.0f - windowMask)) / burnProgress, 0.0f, 1.0f);
    if (progress > hideTime)
    {
        float fade = sqrt(1.0f - (afterBurnProgress * afterBurnProgress));
        effectMask_1 *= (lerp(1.0f, 1.0f - t, afterBurnProgress) * fade);
    }
    float param_1 = edgeFadeWidth;
    float param_2 = 0.5f;
    effectMask_1 *= getAbsoluteEdgeMask(param_1, param_2);
    if (_94_U[0].x > 0.5f)
    {
        windowMask = 1.0f - windowMask;
    }
    return float2(windowMask, effectMask_1);
}

float hash11(inout float p)
{
    p = frac(p * 0.103100001811981201171875f);
    p *= (p + 33.3300018310546875f);
    p *= (p + p);
    return frac(p);
}

float3 offsetHue(float3 color, float hueOffset)
{
    float maxC = max(max(color.x, color.y), color.z);
    float minC = min(min(color.x, color.y), color.z);
    float delta = maxC - minC;
    float hue = 0.0f;
    if (delta > 0.0f)
    {
        if (maxC == color.x)
        {
            hue = mod((color.y - color.z) / delta, 6.0f);
        }
        else
        {
            if (maxC == color.y)
            {
                hue = ((color.z - color.x) / delta) + 2.0f;
            }
            else
            {
                hue = ((color.x - color.y) / delta) + 4.0f;
            }
        }
    }
    hue /= 6.0f;
    float _307;
    if (maxC > 0.0f)
    {
        _307 = delta / maxC;
    }
    else
    {
        _307 = 0.0f;
    }
    float saturation = _307;
    float value = maxC;
    hue = mod(hue + hueOffset, 1.0f);
    float c = value * saturation;
    float x = c * (1.0f - abs(mod(hue * 6.0f, 2.0f) - 1.0f));
    float m = value - c;
    float3 rgb;
    if (hue < 0.16666667163372039794921875f)
    {
        rgb = float3(c, x, 0.0f);
    }
    else
    {
        if (hue < 0.3333333432674407958984375f)
        {
            rgb = float3(x, c, 0.0f);
        }
        else
        {
            if (hue < 0.5f)
            {
                rgb = float3(0.0f, c, x);
            }
            else
            {
                if (hue < 0.666666686534881591796875f)
                {
                    rgb = float3(0.0f, x, c);
                }
                else
                {
                    if (hue < 0.833333313465118408203125f)
                    {
                        rgb = float3(x, 0.0f, c);
                    }
                    else
                    {
                        rgb = float3(c, 0.0f, x);
                    }
                }
            }
        }
    }
    return rgb + m.xxx;
}

float4 getFireColor(float v, float4 c0, float4 c1, float4 c2, float4 c3, float4 c4)
{
    float steps[5];
    steps[0] = 0.0f;
    steps[1] = 0.20000000298023223876953125f;
    steps[2] = 0.3499999940395355224609375f;
    steps[3] = 0.5f;
    steps[4] = 0.800000011920928955078125f;
    float4 colors[5];
    colors[0] = c0;
    colors[1] = c1;
    colors[2] = c2;
    colors[3] = c3;
    colors[4] = c4;
    if (v < steps[0])
    {
        return colors[0];
    }
    for (int i = 0; i < 4; i++)
    {
        if (v <= steps[i + 1])
        {
            return lerp(colors[i], colors[i + 1], (v - steps[i]).xxxx / (steps[i + 1] - steps[i]).xxxx);
        }
    }
    return colors[4];
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _94_U[1].xy) - _94_U[1].z.xx) / (_94_U[1].xy - (2.0f * _94_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _127 = p.x > (-0.00999999977648258209228515625f);
    bool _134;
    if (_127)
    {
        _134 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _134 = _127;
    }
    bool _141;
    if (_134)
    {
        _141 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _141 = _134;
    }
    bool _147;
    if (_141)
    {
        _147 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _147 = _141;
    }
    if (_147)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _164 = color.w;
        float4 _165 = color;
        float3 _168 = _165.xyz / _164.xxx;
        color.x = _168.x;
        color.y = _168.y;
        color.z = _168.z;
    }
    return color;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _198 = under.w == 0.0f;
    bool _204;
    if (_198)
    {
        _204 = over.w == 0.0f;
    }
    else
    {
        _204 = _198;
    }
    if (_204)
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
    float2 uv = ((iTexCoord * _94_U[1].xy) / float2(400.0f, 600.0f)) / _94_U[5].x.xx;
    uv.y += ((_94_U[0].z * _94_U[0].w) * _94_U[6].x);
    float _1152;
    if (_94_U[4].x > 0.5f)
    {
        float3 param = float3(uv * 4.0f, ((_94_U[0].z * _94_U[0].w) * _94_U[6].x) * 1.5f);
        _1152 = simplex3DFractal(param);
    }
    else
    {
        float2 param_1 = uv * 4.0f;
        float _1176 = simplex2DFractal(param_1);
        _1152 = _1176;
    }
    float _noise = _1152;
    float param_2 = 0.4000000059604644775390625f;
    float param_3 = 0.100000001490116119384765625f;
    float param_4 = 70.0f;
    float2 effectMask_1 = effectMask(param_2, param_3, param_4);
    _noise *= effectMask_1.y;
    float4 fire = 0.0f.xxxx;
    if (_94_U[12].x > 0.5f)
    {
        float param_5 = _94_U[13].x;
        float _1201 = hash11(param_5);
        float3 param_6 = float3(1.0f, 0.0f, 0.0f);
        float param_7 = _1201;
        float3 baseColor0 = offsetHue(param_6, param_7);
        float3 param_8 = baseColor0;
        float param_9 = 0.100000001490116119384765625f;
        float3 baseColor1 = offsetHue(param_8, param_9);
        float3 param_10 = baseColor1;
        float param_11 = 0.100000001490116119384765625f;
        float3 baseColor2 = offsetHue(param_10, param_11);
        float4 c0 = float4(baseColor0, 0.0f);
        float4 c1 = float4(baseColor0, 0.5f);
        float4 c2 = float4(baseColor1, 0.800000011920928955078125f);
        float4 c3 = float4(baseColor1, 0.89999997615814208984375f);
        float4 c4 = float4(baseColor2, 1.0f);
        float param_12 = _noise;
        float4 param_13 = c0;
        float4 param_14 = c1;
        float4 param_15 = c2;
        float4 param_16 = c3;
        float4 param_17 = c4;
        fire = getFireColor(param_12, param_13, param_14, param_15, param_16, param_17);
    }
    else
    {
        float param_18 = _noise;
        float4 param_19 = _94_U[7];
        float4 param_20 = _94_U[8];
        float4 param_21 = _94_U[9];
        float4 param_22 = _94_U[10];
        float4 param_23 = _94_U[11];
        fire = getFireColor(param_18, param_19, param_20, param_21, param_22, param_23);
    }
    float2 param_24 = iTexCoord;
    float4 oColor = getInputColor(param_24);
    oColor.w *= effectMask_1.x;
    float4 param_25 = oColor;
    float4 param_26 = fire;
    oColor = alphaOver(param_25, param_26);
    float4 param_27 = oColor;
    setOutputColor(param_27);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
