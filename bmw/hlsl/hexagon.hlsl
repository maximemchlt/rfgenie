cbuffer Inputs : register(b0)
{
    float4 _37_U[32] : packoffset(c0);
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
    float _376;
    if (_37_U[0].x > 0.5f)
    {
        _376 = 1.0f - _37_U[0].z;
    }
    else
    {
        _376 = _37_U[0].z;
    }
    float progress = _376;
    float2 param = iTexCoord + _37_U[5].xy;
    float _noise = simplex2D(param);
    progress = clamp(lerp(_noise - 1.0f, _noise + 1.0f, progress), 0.0f, 1.0f);
    float glowProgress = smoothstep(0.0f, 1.0f, clamp(progress / 0.5f, 0.0f, 1.0f));
    float tileProgress = smoothstep(0.0f, 1.0f, clamp((progress - 0.5f) / 0.5f, 0.0f, 1.0f));
    float2 texScale = (_37_U[1].xy * 0.100000001490116119384765625f) / _37_U[6].x.xx;
    float2 param_1 = iTexCoord * texScale;
    float4 hex = getHexagons(param_1);
    float4 oColor = 0.0f.xxxx;
    if (tileProgress < hex.z)
    {
        float2 lookupOffset = ((hex.xy * tileProgress) / texScale) / (1.0f - tileProgress).xx;
        float2 param_2 = iTexCoord + lookupOffset;
        oColor = getInputColor(param_2);
        float4 glow = _37_U[8];
        float4 _line = _37_U[9];
        glow.w *= (((pow(hex.w, 20.0f) * 10.0f) + (pow(hex.w, 10.0f) * 5.0f)) + (pow(hex.w, 2.0f) * 0.5f));
        _line.w *= (1.0f - smoothstep((_37_U[7].x * 0.0199999995529651641845703125f) * 0.5f, _37_U[7].x * 0.0199999995529651641845703125f, hex.z));
        glow.w *= glowProgress;
        _line.w *= glowProgress;
        glow *= oColor.w;
        _line *= oColor.w;
        if (_37_U[4].x > 0.5f)
        {
            float4 _530 = oColor;
            float3 _532 = _530.xyz + (glow.xyz * glow.w);
            oColor.x = _532.x;
            oColor.y = _532.y;
            oColor.z = _532.z;
            float4 _544 = oColor;
            float3 _546 = _544.xyz + (_line.xyz * _line.w);
            oColor.x = _546.x;
            oColor.y = _546.y;
            oColor.z = _546.z;
        }
        else
        {
            float4 _554 = oColor;
            float3 _561 = lerp(_554.xyz, glow.xyz, glow.w.xxx);
            oColor.x = _561.x;
            oColor.y = _561.y;
            oColor.z = _561.z;
            float4 _568 = oColor;
            float3 _575 = lerp(_568.xyz, _line.xyz, _line.w.xxx);
            oColor.x = _575.x;
            oColor.y = _575.y;
            oColor.z = _575.z;
        }
    }
    float4 param_3 = oColor;
    setOutputColor(param_3);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
