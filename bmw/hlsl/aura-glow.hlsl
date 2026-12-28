cbuffer Inputs : register(b0)
{
    float4 _66_U[32] : packoffset(c0);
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

float easeOutSine(float t)
{
    return sin((t * 3.1415927410125732421875f) / 2.0f);
}

float easeOutCubic(float t)
{
    float f = t - 1.0f;
    return ((f * f) * f) + 1.0f;
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _66_U[1].xy) - _66_U[1].z.xx) / (_66_U[1].xy - (2.0f * _66_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _99 = p.x > (-0.00999999977648258209228515625f);
    bool _106;
    if (_99)
    {
        _106 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _106 = _99;
    }
    bool _113;
    if (_106)
    {
        _113 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _113 = _106;
    }
    bool _119;
    if (_113)
    {
        _119 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _119 = _113;
    }
    if (_119)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _136 = color.w;
        float4 _137 = color;
        float3 _140 = _137.xyz / _136.xxx;
        color.x = _140.x;
        color.y = _140.y;
        color.z = _140.z;
    }
    return color;
}

float4 getBlurredInputColor(float2 uv, float radius, float samples)
{
    float4 color = 0.0f.xxxx;
    for (float d = 0.0f; d < 6.283185482025146484375f; d += 0.418879032135009765625f)
    {
        for (float s = 0.0f; s < 1.0f; s += (1.0f / samples))
        {
            float2 offset = ((float2(cos(d), sin(d)) * radius) * (1.0f - s)) / _66_U[1].xy;
            float2 param = uv + offset;
            color += getInputColor(param);
        }
    }
    return (color / samples.xxxx) / 15.0f.xxxx;
}

float hash12(float2 p)
{
    float3 p3 = frac(p.xyx * 0.103100001811981201171875f);
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.x + p3.y) * p3.z);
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
    float _335;
    if (maxC > 0.0f)
    {
        _335 = delta / maxC;
    }
    else
    {
        _335 = 0.0f;
    }
    float saturation = _335;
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

float4 alphaOver(float4 under, float4 over)
{
    bool _226 = under.w == 0.0f;
    bool _232;
    if (_226)
    {
        _232 = over.w == 0.0f;
    }
    else
    {
        _232 = _226;
    }
    if (_232)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

float easeInSine(float t)
{
    return 1.0f - cos((t * 3.1415927410125732421875f) / 2.0f);
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _618;
    if (_66_U[0].x > 0.5f)
    {
        _618 = _66_U[0].z;
    }
    else
    {
        _618 = 1.0f - _66_U[0].z;
    }
    float progress = _618;
    float2 uv = ((iTexCoord - 0.5f.xx) * _66_U[1].xy) / (1.0f.xx - ((_66_U[1].z * 2.0f).xx / _66_U[1].xy));
    uv = (uv / _66_U[1].xy) + 0.5f.xx;
    float2 oneToOneUV = uv;
    oneToOneUV -= 0.5f.xx;
    if (_66_U[1].x > _66_U[1].y)
    {
        oneToOneUV.y *= (_66_U[1].y / _66_U[1].x);
    }
    else
    {
        oneToOneUV.x *= (_66_U[1].x / _66_U[1].y);
    }
    oneToOneUV += 0.5f.xx;
    uv = lerp(oneToOneUV, uv, progress.xx);
    float shape = lerp(2.0f, 100.0f, pow(progress, 5.0f));
    float gradient = pow(abs(uv.x - 0.5f) * 2.0f, shape) + pow(abs(uv.y - 0.5f) * 2.0f, shape);
    float2 param = iTexCoord + _66_U[9].xy;
    gradient += (simplex2D(param) * 0.5f);
    float glowMask = (progress - gradient) / (_66_U[10].x + 0.100000001490116119384765625f);
    glowMask = 1.0f - clamp(glowMask, 0.0f, 1.0f);
    float param_1 = min(1.0f, (1.0f - progress) * 4.0f);
    glowMask *= easeOutSine(param_1);
    float param_2 = progress;
    float2 windowUV = ((iTexCoord - 0.5f.xx) * lerp(1.10000002384185791015625f, 1.0f, easeOutCubic(param_2))) + 0.5f.xx;
    float4 windowColor;
    if (_66_U[8].x > 0.0f)
    {
        float2 param_3 = windowUV;
        float param_4 = (1.0f - progress) * _66_U[8].x;
        float param_5 = 3.0f;
        windowColor = getBlurredInputColor(param_3, param_4, param_5);
    }
    else
    {
        float2 param_6 = windowUV;
        windowColor = getInputColor(param_6);
    }
    glowMask *= windowColor.w;
    float3 glowColor = cos(((progress * _66_U[4].x).xxx + uv.xyx) + float3(0.0f, 2.0f, 4.0f));
    float _805;
    if (_66_U[5].x > 0.5f)
    {
        float2 param_7 = _66_U[9].xy;
        _805 = hash12(param_7);
    }
    else
    {
        _805 = _66_U[6].x;
    }
    float colorOffset = _805;
    float3 param_8 = glowColor;
    float param_9 = colorOffset + 0.100000001490116119384765625f;
    glowColor = offsetHue(param_8, param_9);
    glowColor = clamp(glowColor * _66_U[7].x, 0.0f.xxx, 1.0f.xxx);
    float4 _835 = windowColor;
    float3 _837 = _835.xyz + (glowColor * glowMask);
    windowColor.x = _837.x;
    windowColor.y = _837.y;
    windowColor.z = _837.z;
    float4 param_10 = windowColor;
    float4 param_11 = float4(glowColor, glowMask * 0.20000000298023223876953125f);
    windowColor = alphaOver(param_10, param_11);
    float softCrop = 1.0f - smoothstep(progress - 0.5f, progress + 0.5f, gradient);
    float hardCrop = 1.0f - smoothstep(progress - 0.0500000007450580596923828125f, progress + 0.0500000007450580596923828125f, gradient);
    float cropMask = lerp(softCrop, hardCrop, _66_U[11].x);
    float param_12 = min(1.0f, progress * 2.0f);
    cropMask *= easeInSine(param_12);
    float param_13 = min(1.0f, (1.0f - progress) * 4.0f);
    cropMask = max(cropMask, 1.0f - easeOutSine(param_13));
    windowColor.w *= cropMask;
    float4 param_14 = windowColor;
    setOutputColor(param_14);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
