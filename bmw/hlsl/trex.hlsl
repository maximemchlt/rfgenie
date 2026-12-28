cbuffer Inputs : register(b0)
{
    float4 _50_U[32] : packoffset(c0);
};

Texture2D<float4> uTexture : register(t1);
SamplerState _uTexture_sampler : register(s1);
Texture2D<float4> uClawTexture : register(t2);
SamplerState _uClawTexture_sampler : register(s2);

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

float2 getClawUV(float2 texCoords, float gridScale, float2 seed)
{
    float2 param = seed;
    float2 coords = texCoords + hash22(param);
    float2 _267;
    if (_50_U[1].x < _50_U[1].y)
    {
        _267 = float2(1.0f, (1.0f * _50_U[1].y) / _50_U[1].x);
    }
    else
    {
        _267 = float2((1.0f * _50_U[1].x) / _50_U[1].y, 1.0f);
    }
    coords *= _267;
    coords *= gridScale;
    float2 cellUV = mod(coords, 1.0f.xx);
    float2 cellID = (coords - cellUV) + 362.45599365234375f.xx;
    float2 param_1 = (cellID * seed) * 134.4510040283203125f;
    float scale = lerp(0.800000011920928955078125f, 1.0f, hash12(param_1));
    float2 param_2 = (cellID * seed) * 54.412899017333984375f;
    float offsetX = lerp(0.0f, 1.0f - scale, hash12(param_2));
    float2 param_3 = (cellID * seed) * 25.3089008331298828125f;
    float offsetY = lerp(0.0f, 1.0f - scale, hash12(param_3));
    float2 param_4 = (cellID * seed) * 2.9983699321746826171875f;
    float rotation = lerp(0.0f, 6.282000064849853515625f, hash12(param_4));
    cellUV -= float2(offsetX, offsetY);
    cellUV /= scale.xx;
    cellUV -= 0.5f.xx;
    cellUV = float2((cellUV.x * cos(rotation)) - (cellUV.y * sin(rotation)), (cellUV.x * sin(rotation)) + (cellUV.y * cos(rotation)));
    cellUV += 0.5f.xx;
    return clamp(cellUV, 0.0f.xx, 1.0f.xx);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _50_U[1].xy) - _50_U[1].z.xx) / (_50_U[1].xy - (2.0f * _50_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _83 = p.x > (-0.00999999977648258209228515625f);
    bool _90;
    if (_83)
    {
        _90 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _90 = _83;
    }
    bool _97;
    if (_90)
    {
        _97 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _97 = _90;
    }
    bool _103;
    if (_97)
    {
        _103 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _103 = _97;
    }
    if (_103)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _120 = color.w;
        float4 _122 = color;
        float3 _125 = _122.xyz / _120.xxx;
        color.x = _125.x;
        color.y = _125.y;
        color.z = _125.z;
    }
    return color;
}

float4 alphaOver(float4 under, float4 over)
{
    bool _155 = under.w == 0.0f;
    bool _161;
    if (_155)
    {
        _161 = over.w == 0.0f;
    }
    else
    {
        _161 = _155;
    }
    if (_161)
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
    float _392;
    if (_50_U[0].x > 0.5f)
    {
        float param = _50_U[0].z;
        _392 = 1.0f - easeOutQuad(param);
    }
    else
    {
        float param_1 = _50_U[0].z;
        _392 = easeOutQuad(param_1);
    }
    float progress = _392;
    float2 coords = (iTexCoord * 2.0f) - 1.0f.xx;
    float dist = length(coords);
    coords = (((coords / dist.xx) * pow(dist, 1.0f + _50_U[8].x)) * 0.5f) + 0.5f.xx;
    coords = lerp(iTexCoord, coords, progress.xx);
    float scale = (0.5f * _50_U[8].x) * (1.0f - progress);
    coords = (coords * (scale + 1.0f)) - (scale * 0.5f).xx;
    float scratchMap = 1.0f;
    for (float i = 0.0f; i < _50_U[7].x; i += 1.0f)
    {
        float2 param_2 = coords;
        float param_3 = 1.0f / _50_U[6].x;
        float2 param_4 = _50_U[5].xy * (i + 1.0f);
        float2 uv = getClawUV(param_2, param_3, param_4);
        float delay = (i / _50_U[7].x) * 0.60000002384185791015625f;
        scratchMap = min(scratchMap, clamp(uClawTexture.SampleLevel(_uClawTexture_sampler, uv, 0.0f).x + delay, 0.0f, 1.0f));
    }
    float2 offset = 0.0f.xx;
    offset = (float2(ddx(scratchMap), ddy(scratchMap)) * progress) * 0.5f;
    float2 param_5 = coords + offset;
    float4 oColor = getInputColor(param_5);
    float flashIntensity = (10.0f * (scratchMap - progress)) + 1.0f;
    if ((flashIntensity < 0.0f) || (flashIntensity >= 1.0f))
    {
        flashIntensity = 0.0f;
    }
    float4 flash = _50_U[4];
    flash.w *= ((flashIntensity * oColor.w) * (1.0f - progress));
    oColor.w *= float(scratchMap > progress);
    float4 param_6 = oColor;
    float4 param_7 = flash;
    oColor = alphaOver(param_6, param_7);
    float fadeProgress = smoothstep(0.0f, 1.0f, ((progress - 1.0f) + 0.60000002384185791015625f) / 0.60000002384185791015625f);
    oColor.w *= sqrt(1.0f - (fadeProgress * fadeProgress));
    float4 param_8 = oColor;
    setOutputColor(param_8);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
