cbuffer Inputs : register(b0)
{
    float4 _74_U[32] : packoffset(c0);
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

float easeOutQuad(float x)
{
    return ((-1.0f) * x) * (x - 2.0f);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _74_U[1].xy) - _74_U[1].z.xx) / (_74_U[1].xy - (2.0f * _74_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _107 = p.x > (-0.00999999977648258209228515625f);
    bool _114;
    if (_107)
    {
        _114 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _114 = _107;
    }
    bool _121;
    if (_114)
    {
        _121 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _121 = _114;
    }
    bool _127;
    if (_121)
    {
        _127 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _127 = _121;
    }
    if (_127)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _144 = color.w;
        float4 _145 = color;
        float3 _148 = _145.xyz / _144.xxx;
        color.x = _148.x;
        color.y = _148.y;
        color.z = _148.z;
    }
    return color;
}

float2 hash22(float2 p)
{
    float3 p3 = frac(p.xyx * float3(0.103100001811981201171875f, 0.10300000011920928955078125f, 0.097300000488758087158203125f));
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.xx + p3.yz) * p3.zy);
}

float hash12(float2 p)
{
    float3 p3 = frac(p.xyx * 0.103100001811981201171875f);
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.x + p3.y) * p3.z);
}

float3 tritone(float val, float3 shadows, float3 midtones, float3 highlights)
{
    if (val < 0.5f)
    {
        return lerp(shadows, midtones, smoothstep(0.0f, 1.0f, val * 2.0f).xxx);
    }
    return lerp(midtones, highlights, smoothstep(0.0f, 1.0f, (val * 2.0f) - 1.0f).xxx);
}

float4 getWisps(float2 texCoords, float gridSize, float2 seed)
{
    float2 param = seed;
    float2 coords = (texCoords + hash22(param)) * _74_U[1].xy;
    coords /= gridSize.xx;
    float2 cellUV = mod(coords, 1.0f.xx);
    float2 cellID = (coords - cellUV) + 362.45599365234375f.xx;
    float2 param_1 = (cellID * seed) * 134.4510040283203125f;
    float speed = (lerp(10.0f, 15.0f, hash12(param_1)) / gridSize) * 10.0f;
    float2 param_2 = (cellID * seed) * 54.412899017333984375f;
    float rotation = lerp(0.0f, 6.28299999237060546875f, hash12(param_2));
    float2 param_3 = (cellID * seed) * 19.12490081787109375f;
    float radius = lerp(0.5f, 1.0f, hash12(param_3)) * 20.0f;
    float2 param_4 = (cellID * seed) * 7.519489765167236328125f;
    float roundness = lerp(-1.0f, 1.0f, hash12(param_4));
    float2 offset = float2(sin(speed * ((_74_U[0].z * _74_U[0].w) + 1.0f)) * roundness, cos(speed * ((_74_U[0].z * _74_U[0].w) + 1.0f)));
    offset *= (0.5f - ((0.5f * radius) / gridSize));
    offset = float2((offset.x * cos(rotation)) - (offset.y * sin(rotation)), (offset.x * sin(rotation)) + (offset.y * cos(rotation)));
    cellUV += offset;
    float2 param_5 = (cellID * seed) * 1.256000041961669921875f;
    float param_6 = hash12(param_5);
    float3 param_7 = _74_U[6].xyz;
    float3 param_8 = _74_U[7].xyz;
    float3 param_9 = _74_U[8].xyz;
    float3 color = tritone(param_6, param_7, param_8, param_9);
    float dist = (length(cellUV - 0.5f.xx) * gridSize) / radius;
    if (dist < 1.0f)
    {
        float alpha = min(5.0f, 0.00999999977648258209228515625f / pow(dist, 2.0f));
        return float4(color * alpha, alpha);
    }
    return 0.0f.xxxx;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _178 = under.w == 0.0f;
    bool _184;
    if (_178)
    {
        _184 = over.w == 0.0f;
    }
    else
    {
        _184 = _178;
    }
    if (_184)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

float getEdgeMask(float2 uv, float2 maxUV, float fadeWidth)
{
    float mask = 1.0f;
    if (!(_74_U[0].y > 0.5f))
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

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float _707;
    if (_74_U[0].x > 0.5f)
    {
        float param = _74_U[0].z;
        _707 = 1.0f - easeOutQuad(param);
    }
    else
    {
        float param_1 = _74_U[0].z;
        _707 = easeOutQuad(param_1);
    }
    float progress = _707;
    float scale = (1.0f / lerp(1.0f, 0.89999997615814208984375f, progress)) - 1.0f;
    float2 coords = (iTexCoord * (scale + 1.0f)) - (scale * 0.5f).xx;
    float2 param_2 = coords;
    float4 oColor = getInputColor(param_2);
    float2 uv = ((iTexCoord - 0.5f.xx) / lerp(1.0f, 0.5f, progress).xx) + 0.5f.xx;
    uv /= _74_U[5].x.xx;
    float4 wisps = 0.0f.xxxx;
    for (float i = 0.0f; i < 8.0f; i += 1.0f)
    {
        float2 param_3 = uv * 0.300000011920928955078125f;
        float param_4 = 60.0f;
        float2 param_5 = _74_U[4].xy * (i + 1.0f);
        float4 param_6 = wisps;
        float4 param_7 = getWisps(param_3, param_4, param_5);
        wisps = alphaOver(param_6, param_7);
    }
    float param_8 = lerp(0.00999999977648258209228515625f, 0.5f, progress);
    float mask = getRelativeEdgeMask(param_8);
    float wispsIn = smoothstep(0.0f, 1.0f, clamp(progress / 0.5f, 0.0f, 1.0f));
    float wispsOut = smoothstep(0.0f, 1.0f, clamp((progress - 0.5f) / 0.5f, 0.0f, 1.0f));
    float windowOut = smoothstep(0.0f, 1.0f, clamp(progress / 1.0f, 0.0f, 1.0f));
    float2 param_9 = (uv * _74_U[1].xy) / 250.0f.xx;
    float _818 = simplex2DFractal(param_9);
    float _noise = smoothstep(1.0f, 0.0f, abs((2.0f * _818) - 1.0f));
    float _826;
    if (windowOut < 0.5f)
    {
        _826 = lerp(0.0f, _noise, windowOut * 2.0f);
    }
    else
    {
        _826 = lerp(_noise, 1.0f, (windowOut * 2.0f) - 1.0f);
    }
    float windowMask = 1.0f - _826;
    oColor.w *= (windowMask * mask);
    wisps.w *= (min(wispsIn, 1.0f - wispsOut) * mask);
    float4 param_10 = oColor;
    float4 param_11 = wisps;
    oColor = alphaOver(param_10, param_11);
    float4 param_12 = oColor;
    setOutputColor(param_12);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
