cbuffer Inputs : register(b0)
{
    float4 _59_U[32] : packoffset(c0);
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
    if (!(_59_U[0].y > 0.5f))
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
    float padding = max(0.0f, _59_U[1].z - (fadePixels * offset));
    float2 uv = (iTexCoord * _59_U[1].xy) - padding.xx;
    float2 param = uv;
    float2 param_1 = _59_U[1].xy - (2.0f * padding).xx;
    float param_2 = fadePixels;
    return getEdgeMask(param, param_1, param_2);
}

float getRelativeEdgeMask(float fadeAmount)
{
    float2 uv = iTexCoord;
    float2 param = uv;
    float2 param_1 = 1.0f.xx;
    float param_2 = fadeAmount;
    return getEdgeMask(param, param_1, param_2);
}

float2 getMasks(float progress)
{
    float fadeInProgress = clamp(progress / 0.300000011920928955078125f, 0.0f, 1.0f);
    float fadeOutProgress = clamp((progress - 0.300000011920928955078125f) / 0.60000002384185791015625f, 0.0f, 1.0f);
    float heartProgress = clamp((progress - 0.699999988079071044921875f) / 0.300000011920928955078125f, 0.0f, 1.0f);
    float dist = length(iTexCoord - 0.5f.xx) * 4.0f;
    float atomMask = smoothstep(0.0f, 1.0f, ((fadeInProgress * 2.0f) - dist) + 1.0f);
    atomMask *= fadeInProgress;
    atomMask *= smoothstep(1.0f, 0.0f, fadeOutProgress);
    float param = 50.0f;
    float param_1 = 0.5f;
    float edgeFade = getAbsoluteEdgeMask(param, param_1);
    atomMask *= edgeFade;
    float param_2 = 0.5f;
    float heartMask = getRelativeEdgeMask(param_2);
    heartMask = 3.0f * pow(heartMask, 5.0f);
    heartMask *= fadeOutProgress;
    heartMask *= (1.0f - heartProgress);
    atomMask = clamp(heartMask + atomMask, 0.0f, 1.0f);
    float windowMask = pow(1.0f - fadeOutProgress, 2.0f);
    if (_59_U[0].x > 0.5f)
    {
        windowMask = 1.0f - windowMask;
    }
    return float2(atomMask, windowMask);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _59_U[1].xy) - _59_U[1].z.xx) / (_59_U[1].xy - (2.0f * _59_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _92 = p.x > (-0.00999999977648258209228515625f);
    bool _99;
    if (_92)
    {
        _99 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _99 = _92;
    }
    bool _106;
    if (_99)
    {
        _106 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _106 = _99;
    }
    bool _112;
    if (_106)
    {
        _112 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _112 = _106;
    }
    if (_112)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _129 = color.w;
        float4 _130 = color;
        float3 _133 = _130.xyz / _129.xxx;
        color.x = _133.x;
        color.y = _133.y;
        color.z = _133.z;
    }
    return color;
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
    float3 _380 = hash33(param);
    float4 d;
    d.x = dot((-0.5f).xxx + _380, x);
    float3 param_1 = s + i1;
    float3 _390 = hash33(param_1);
    d.y = dot((-0.5f).xxx + _390, x1);
    float3 param_2 = s + i2;
    float3 _400 = hash33(param_2);
    d.z = dot((-0.5f).xxx + _400, x2);
    float3 param_3 = s + 1.0f.xxx;
    float3 _410 = hash33(param_3);
    d.w = dot((-0.5f).xxx + _410, x3);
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
    float param = _59_U[0].z;
    float progress = easeOutQuad(param);
    float param_1 = progress;
    float2 masks = getMasks(param_1);
    float2 param_2 = iTexCoord;
    float4 oColor = getInputColor(param_2);
    float4 _530 = oColor;
    float3 _539 = lerp(_59_U[4].xyz, _530.xyz, ((0.20000000298023223876953125f * masks.y) + 0.800000011920928955078125f).xxx);
    oColor.x = _539.x;
    oColor.y = _539.y;
    oColor.z = _539.z;
    oColor.w *= masks.y;
    float2 scaledUV = (iTexCoord - 0.5f.xx) * (1.0f + (0.100000001490116119384765625f * progress));
    scaledUV /= _59_U[5].x.xx;
    float2 uv = scaledUV + float2(0.0f, (0.100000001490116119384765625f * _59_U[0].z) * _59_U[0].w);
    uv *= (float2(0.5f * _59_U[1].x, _59_U[1].y) * 0.0105980001389980316162109375f);
    float3 param_3 = float3(uv, (0.0f * _59_U[0].z) * _59_U[0].w);
    float particles = 0.20000000298023223876953125f * pow(simplex3D(param_3), 3.0f);
    for (float i = 1.0f; i <= 3.0f; i += 1.0f)
    {
        float2 uv_1 = ((scaledUV * 0.121540002524852752685546875f) / pow(1.5f, i).xx) * _59_U[1].xy;
        float3 param_4 = float3(uv_1, ((2.0f * _59_U[0].z) * _59_U[0].w) / i);
        float atoms = simplex3D(param_4);
        particles += (0.5f * pow(0.20000000298023223876953125f * ((1.0f / (1.0f - atoms)) - 1.0f), 2.0f));
    }
    float4 _657 = oColor;
    float3 _659 = _657.xyz + ((_59_U[4].xyz * particles) * masks.x);
    oColor.x = _659.x;
    oColor.y = _659.y;
    oColor.z = _659.z;
    oColor.w += (particles * masks.x);
    float4 param_5 = oColor;
    setOutputColor(param_5);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
