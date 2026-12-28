cbuffer Inputs : register(b0)
{
    float4 _34_U[32] : packoffset(c0);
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

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _34_U[1].xy) - _34_U[1].z.xx) / (_34_U[1].xy - (2.0f * _34_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _68 = p.x > (-0.00999999977648258209228515625f);
    bool _75;
    if (_68)
    {
        _75 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _75 = _68;
    }
    bool _82;
    if (_75)
    {
        _82 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _82 = _75;
    }
    bool _88;
    if (_82)
    {
        _88 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _88 = _82;
    }
    if (_88)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _105 = color.w;
        float4 _107 = color;
        float3 _110 = _107.xyz / _105.xxx;
        color.x = _110.x;
        color.y = _110.y;
        color.z = _110.z;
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
    float _287;
    if (_34_U[0].x > 0.5f)
    {
        _287 = 1.0f - _34_U[0].z;
    }
    else
    {
        _287 = _34_U[0].z;
    }
    float prog = _287;
    float2 coords = float2(iTexCoord.x, ((iTexCoord.y - 0.5f) * _34_U[6].x) + 0.5f);
    float maxFall = 0.5f * (_34_U[6].x - 1.0f);
    float index = floor(coords.x * _34_U[4].x);
    float random = frac(sin((index * 91.6999969482421875f) + 13.1000003814697265625f) * 4375.5f);
    float spread = min(0.5f * _34_U[5].x, 0.949999988079071044921875f);
    float t = clamp((prog - (random * spread)) / (1.0f - spread), 0.0f, 1.0f);
    float fall = (t * t) * maxFall;
    float sway = ((sin((t * 6.0f) + index) * 0.07999999821186065673828125f) * t) / _34_U[4].x;
    float local = frac((coords.x - sway) * _34_U[4].x) - 0.5f;
    float width = lerp(1.0f, 0.800000011920928955078125f, smoothstep(0.0f, 0.25f, t));
    float limit = 0.5f * width;
    if (_34_U[7].x > 0.5f)
    {
        float2 seed = float2((coords.y - fall) * 55.0f, (index * 7.30000019073486328125f) + (step(0.0f, local) * 3.099999904632568359375f));
        float2 param = seed;
        limit -= (((simplex2D(param) - 0.5f) * 0.1599999964237213134765625f) * smoothstep(0.0f, 0.25f, t));
    }
    float edge = 1.0f - smoothstep(limit - 0.039999999105930328369140625f, limit, abs(local));
    float cover = lerp(1.0f, edge, smoothstep(0.0f, 0.02999999932944774627685546875f, t));
    float2 source = float2(coords.x - sway, coords.y - fall);
    float2 param_1 = source;
    float4 oColor = getInputColor(param_1);
    bool _455 = source.x < 0.0f;
    bool _462;
    if (!_455)
    {
        _462 = source.x > 1.0f;
    }
    else
    {
        _462 = _455;
    }
    bool _469;
    if (!_462)
    {
        _469 = source.y < 0.0f;
    }
    else
    {
        _469 = _462;
    }
    bool _476;
    if (!_469)
    {
        _476 = source.y > 1.0f;
    }
    else
    {
        _476 = _469;
    }
    if (_476)
    {
        oColor.w = 0.0f;
    }
    float4 _484 = oColor;
    float3 _486 = _484.xyz * (1.0f - (0.300000011920928955078125f * t));
    oColor.x = _486.x;
    oColor.y = _486.y;
    oColor.z = _486.z;
    oColor.w *= (cover * (1.0f - smoothstep(0.4000000059604644775390625f, 1.0f, t)));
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
