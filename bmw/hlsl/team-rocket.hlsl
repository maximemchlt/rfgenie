cbuffer Inputs : register(b0)
{
    float4 _91_U[32] : packoffset(c0);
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

static float TAU;

float remap(float value, float oldMin, float oldMax, float newMin, float newMax)
{
    return clamp(newMin + (((value - oldMin) * (newMax - newMin)) / (oldMax - oldMin)), newMin, newMax);
}

float easeOutQuad(float x)
{
    return ((-1.0f) * x) * (x - 2.0f);
}

float easeInOutSine(float t)
{
    return (-0.5f) * (cos(3.1415927410125732421875f * t) - 1.0f);
}

float3 hash32(float2 p)
{
    float3 p3 = frac(p.xyx * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yxz + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xxy + p3.yzz) * p3.zyx);
}

float2 rotate(float2 a, float angle)
{
    return float2((a.x * cos(angle)) - (a.y * sin(angle)), (a.x * sin(angle)) + (a.y * cos(angle)));
}

float fadeInOut(float t, float power)
{
    float s = ((-1.0f) * pow(abs((t - 0.5f) / 0.5f), power)) + 1.0f;
    s = clamp(s, 0.0f, 1.0f);
    return s;
}

float2 scaleUV(inout float2 uv, float2 scale, float2 centerOffset)
{
    uv -= centerOffset;
    uv = (uv * 2.0f) - 1.0f.xx;
    uv /= lerp(1.0f.xx, 0.0f.xx, scale);
    uv = (uv * 0.5f) + 0.5f.xx;
    return uv;
}

float2 rotate(float2 a, float angle, float2 center)
{
    return float2(((cos(angle) * (a.x - center.x)) + (sin(angle) * (a.y - center.y))) + center.x, ((cos(angle) * (a.y - center.y)) - (sin(angle) * (a.x - center.x))) + center.y);
}

float easeInExpo(float t)
{
    float _258;
    if (t == 0.0f)
    {
        _258 = 0.0f;
    }
    else
    {
        _258 = pow(2.0f, 10.0f * (t - 1.0f));
    }
    return _258;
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
    float2 param_2 = 0.0f.xx;
    float2 _430 = scaleUV(param, param_1, param_2);
    uv = _430;
    float2 param_3 = uv;
    float param_4 = rotation;
    float2 param_5 = 0.5f.xx;
    uv = rotate(param_3, param_4, param_5);
    float param_6 = bn;
    float p = lerp(-1.0f, 1000.0f, easeInExpo(param_6));
    float m = lerp(0.0f, 1.0f, clamp(pow(abs(uv.x - 0.5f) * 2.0f, p) + pow(abs(uv.y - 0.5f) * 2.0f, p), 0.0f, 1.0f));
    float param_7 = 1.0f - (m - bn);
    float mask = easeInSine(param_7) - 0.0040000001899898052215576171875f;
    mask = clamp(mask, 0.0f, 1.0f);
    return mask;
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _91_U[1].xy) - _91_U[1].z.xx) / (_91_U[1].xy - (2.0f * _91_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _124 = p.x > (-0.00999999977648258209228515625f);
    bool _131;
    if (_124)
    {
        _131 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _131 = _124;
    }
    bool _138;
    if (_131)
    {
        _138 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _138 = _131;
    }
    bool _144;
    if (_138)
    {
        _144 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _144 = _138;
    }
    if (_144)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _161 = color.w;
        float4 _162 = color;
        float3 _165 = _162.xyz / _161.xxx;
        color.x = _165.x;
        color.y = _165.y;
        color.z = _165.z;
    }
    return color;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _195 = under.w == 0.0f;
    bool _201;
    if (_195)
    {
        _201 = over.w == 0.0f;
    }
    else
    {
        _201 = _195;
    }
    if (_201)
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
    TAU = 6.280000209808349609375f;
    float _493;
    if (_91_U[0].x > 0.5f)
    {
        _493 = 1.0f - _91_U[0].z;
    }
    else
    {
        _493 = _91_U[0].z;
    }
    float progress = _493;
    float param = progress;
    float param_1 = 0.0f;
    float param_2 = _91_U[4].x + 0.100000001490116119384765625f;
    float param_3 = 0.0f;
    float param_4 = 1.0f;
    float scalep = remap(param, param_1, param_2, param_3, param_4);
    float param_5 = scalep;
    scalep = easeOutQuad(param_5);
    float param_6 = progress;
    float param_7 = _91_U[4].x - 0.100000001490116119384765625f;
    float param_8 = 1.0f;
    float param_9 = 0.0f;
    float param_10 = 1.0f;
    float sparkp = remap(param_6, param_7, param_8, param_9, param_10);
    float param_11 = sparkp;
    sparkp = easeInOutSine(param_11);
    float2 offset = float2(_91_U[5].x, _91_U[6].x * (-1.0f)) * 0.20000000298023223876953125f;
    float2 scaleOffset = lerp(0.0f.xx, float2(_91_U[5].x, _91_U[6].x * (-1.0f)) * 0.5f, scalep.xx);
    float aspect = _91_U[1].x / _91_U[1].y;
    float2 uv = iTexCoord * float2(aspect, 1.0f);
    float2 uv2 = iTexCoord;
    uv2 = (uv2 * 2.0f) - 1.0f.xx;
    uv2 -= ((scaleOffset / float2(aspect, 1.0f)) * scalep);
    uv2 /= (1.0f - scalep).xx;
    float3 rot = 0.0f.xxx;
    if (_91_U[9].x > 0.5f)
    {
        float2 param_12 = _91_U[10].xy;
        rot = hash32(param_12);
        rot *= 2.0f;
        rot -= 1.0f.xxx;
        rot *= 0.100000001490116119384765625f;
    }
    uv2.x /= lerp(1.0f, (rot.x * TAU) * uv2.y, scalep);
    uv2.y /= lerp(1.0f, (rot.y * TAU) * uv2.x, scalep);
    float2 param_13 = uv2;
    float param_14 = (rot.z * TAU) * scalep;
    uv2 = rotate(param_13, param_14);
    uv2 = (uv2 * 0.5f) + 0.5f.xx;
    float size = lerp(25.0f, 50.0f, _91_U[8].x);
    float param_15 = sparkp;
    float param_16 = 2.0f;
    float param_17 = sparkp;
    float param_18 = 2.0f;
    float2 param_19 = uv;
    float2 param_20 = offset + float2(0.5f * aspect, 0.5f);
    float param_21 = fadeInOut(param_15, param_16) * _91_U[8].x;
    float param_22 = fadeInOut(param_17, param_18) * size;
    float param_23 = (sparkp * TAU) * _91_U[7].x;
    float _687 = getSpark(param_19, param_20, param_21, param_22, param_23);
    float sparkle = _687;
    float param_24 = iTexCoord.y;
    float param_25 = 8.0f;
    sparkle *= fadeInOut(param_24, param_25);
    float param_26 = iTexCoord.x;
    float param_27 = 8.0f;
    sparkle *= fadeInOut(param_26, param_27);
    float2 param_28 = uv2;
    float4 oColor = getInputColor(param_28);
    float4 param_29 = oColor;
    float4 param_30 = float4(1.0f, 1.0f, 1.0f, sparkle);
    oColor = alphaOver(param_29, param_30);
    float4 param_31 = oColor;
    setOutputColor(param_31);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
