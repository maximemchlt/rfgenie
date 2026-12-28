cbuffer Inputs : register(b0)
{
    float4 _37_U[32] : packoffset(c0);
};

Texture2D<float4> uTexture : register(t1);
SamplerState _uTexture_sampler : register(s1);
Texture2D<float4> uShardTexture : register(t2);
SamplerState _uShardTexture_sampler : register(s2);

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

float4 getHexagons(float2 p)
{
    float edgeLength = 1.1547005176544189453125f;
    float2 scale = float2(3.0f * edgeLength, 2.0f);
    float2 a = mod(p, scale) - (scale * 0.5f);
    float2 aAbs = abs(a);
    float2 b = mod(p + (scale * 0.5f), scale) - (scale * 0.5f);
    float2 bAbs = abs(b);
    float distA = max((aAbs.x / edgeLength) + (aAbs.y * 0.5f), aAbs.y);
    float distB = max((bAbs.x / edgeLength) + (bAbs.y * 0.5f), bAbs.y);
    float dist = 1.0f - min(distA, distB);
    float glow = min(dot(a, a), dot(b, b)) / 1.5f;
    bool2 _218 = (distA < distB).xx;
    float2 cellCoords = float2(_218.x ? a.x : b.x, _218.y ? a.y : b.y);
    return float4(cellCoords, dist, glow);
}

float hash12(float2 p)
{
    float3 p3 = frac(p.xyx * 0.103100001811981201171875f);
    p3 += dot(p3, p3.yzx + 33.3300018310546875f.xxx).xxx;
    return frac((p3.x + p3.y) * p3.z);
}

float2 getShard(inout float2 coords)
{
    if (_37_U[6].x < 0.5f)
    {
        return uShardTexture.SampleLevel(_uShardTexture_sampler, coords, 0.0f).xy;
    }
    coords *= 20.0f;
    float2 param = coords;
    float4 hex = getHexagons(param);
    float2 cell = floor(((coords - hex.xy) / float2(1.73205077648162841796875f, 1.0f)) + 0.5f.xx);
    float2 param_1 = cell;
    return float2(hex.z, hash12(param_1));
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _37_U[1].xy) - _37_U[1].z.xx) / (_37_U[1].xy - (2.0f * _37_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _71 = p.x > (-0.00999999977648258209228515625f);
    bool _78;
    if (_71)
    {
        _78 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _78 = _71;
    }
    bool _85;
    if (_78)
    {
        _85 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _85 = _78;
    }
    bool _91;
    if (_85)
    {
        _91 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _91 = _85;
    }
    if (_91)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _108 = color.w;
        float4 _110 = color;
        float3 _113 = _110.xyz / _108.xxx;
        color.x = _113.x;
        color.y = _113.y;
        color.z = _113.z;
    }
    return color;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    float4 oColor = 0.0f.xxxx;
    float _299;
    if (_37_U[0].x > 0.5f)
    {
        _299 = 1.0f - _37_U[0].z;
    }
    else
    {
        _299 = _37_U[0].z;
    }
    float progress = _299;
    for (float i = 0.0f; i < 5.0f; i += 1.0f)
    {
        float2 coords = (iTexCoord * 2.0f) - 0.5f.xx;
        coords -= _37_U[5].xy;
        coords /= lerp(1.0f, 1.0f + ((_37_U[8].x * (i + 2.0f)) / 5.0f), progress).xx;
        float rotation = ((mod(i, 2.0f) - 0.5f) * 0.20000000298023223876953125f) * progress;
        coords = float2((coords.x * cos(rotation)) - (coords.y * sin(rotation)), (coords.x * sin(rotation)) + (coords.y * cos(rotation)));
        float gravity = ((((((_37_U[0].x > 0.5f) ? (-1.0f) : 1.0f) * _37_U[9].x) * 0.100000001490116119384765625f) * (i + 1.0f)) * progress) * progress;
        coords += float2(0.0f, gravity);
        coords += _37_U[5].xy;
        float2 shardCoords = (((coords + _37_U[4].xy) * _37_U[1].xy) / _37_U[7].x.xx) / 500.0f.xx;
        float2 param = shardCoords;
        float2 _425 = getShard(param);
        float2 shardMap = _425;
        float shardGroup = floor((shardMap.y * 5.0f) * 0.999000012874603271484375f);
        bool _435 = shardGroup == i;
        bool _445;
        if (_435)
        {
            _445 = (shardMap.x - pow(progress + 0.100000001490116119384765625f, 2.0f)) > 0.0f;
        }
        else
        {
            _445 = _435;
        }
        if (_445)
        {
            float2 param_1 = coords;
            oColor = getInputColor(param_1);
        }
    }
    float4 param_2 = oColor;
    setOutputColor(param_2);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
