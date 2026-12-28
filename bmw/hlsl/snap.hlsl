cbuffer Inputs : register(b0)
{
    float4 _51_U[32] : packoffset(c0);
};

Texture2D<float4> uTexture : register(t1);
SamplerState _uTexture_sampler : register(s1);
Texture2D<float4> uDustTexture : register(t2);
SamplerState _uDustTexture_sampler : register(s2);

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

float2 rotate(float2 a, float angle)
{
    return float2((a.x * cos(angle)) - (a.y * sin(angle)), (a.x * sin(angle)) + (a.y * cos(angle)));
}

float getWinding(float2 a, float2 b)
{
    return cross(float3(a, 0.0f), float3(b, 0.0f)).z;
}

float distToLine(float2 origin, float2 direction, float2 _point)
{
    float2 perpendicular = float2(direction.y, -direction.x);
    return abs(dot(normalize(perpendicular), origin - _point));
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _51_U[1].xy) - _51_U[1].z.xx) / (_51_U[1].xy - (2.0f * _51_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _84 = p.x > (-0.00999999977648258209228515625f);
    bool _91;
    if (_84)
    {
        _91 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _91 = _84;
    }
    bool _98;
    if (_91)
    {
        _98 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _98 = _91;
    }
    bool _104;
    if (_98)
    {
        _104 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _104 = _98;
    }
    if (_104)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _121 = color.w;
        float4 _123 = color;
        float3 _126 = _123.xyz / _121.xxx;
        color.x = _126.x;
        color.y = _126.y;
        color.z = _126.z;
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
    float _356;
    if (_51_U[0].x > 0.5f)
    {
        _356 = _51_U[0].z;
    }
    else
    {
        _356 = 1.0f - _51_U[0].z;
    }
    float progress = _356;
    float gradient = (iTexCoord.y * 1.2000000476837158203125f) - 0.100000001490116119384765625f;
    progress = (2.0f - gradient) - (2.0f * progress);
    float2 param = (iTexCoord + _51_U[5].xy) * 2.0f;
    progress = (progress + 0.25f) - (0.5f * simplex2D(param));
    progress = pow(max(0.0f, progress), 2.0f);
    float4 oColor = 0.0f.xxxx;
    float _410;
    for (float i = 0.0f; i < 4.0f; i += 1.0f)
    {
        if (false)
        {
            _410 = 0.0f;
        }
        else
        {
            _410 = i / 3.0f;
        }
        float factor = _410;
        float angle = 123.1230010986328125f * (_51_U[5].x + factor);
        float2 direction = float2(1.0f, 0.0f);
        float2 param_1 = direction;
        float param_2 = angle;
        direction = rotate(param_1, param_2);
        float2 coords = ((iTexCoord * 1.2000000476837158203125f) - 0.100000001490116119384765625f.xx) - 0.5f.xx;
        float2 param_3 = direction;
        float2 param_4 = coords;
        if (getWinding(param_3, param_4) > 0.0f)
        {
            direction *= (-1.0f);
        }
        if (factor > 0.5f)
        {
            direction *= (-1.0f);
        }
        float2 param_5 = 0.0f.xx;
        float2 param_6 = direction;
        float2 param_7 = coords;
        float dist = distToLine(param_5, param_6, param_7);
        float2 grow = (direction * dist) * lerp(0.0f, 0.0500000007450580596923828125f, progress);
        float2 shrink = (float2(direction.y, -direction.x) * dist) * lerp(0.0f, 0.0500000007450580596923828125f, progress);
        float scale = lerp(1.0f, 1.0499999523162841796875f, factor * progress);
        coords = ((coords + grow) + shrink) / scale.xx;
        coords.x += ((0.0500000007450580596923828125f * progress) * ((_51_U[0].x > 0.5f) ? 1.0f : (-1.0f)));
        float2 dustCoords = (((coords + _51_U[5].xy) * _51_U[1].xy) / _51_U[6].x.xx) / 100.0f.xx;
        float2 dustMap = uDustTexture.SampleLevel(_uDustTexture_sampler, dustCoords, 0.0f).xy;
        float dustGroup = floor((dustMap.y * 4.0f) * 0.999000012874603271484375f);
        if (dustGroup == i)
        {
            float2 param_8 = coords + 0.5f.xx;
            float4 windowColor = getInputColor(param_8);
            float3 dustColor = lerp(windowColor.xyz, _51_U[4].xyz, _51_U[4].w.xxx);
            float4 _561 = windowColor;
            float3 _566 = lerp(_561.xyz, dustColor, progress.xxx);
            windowColor.x = _566.x;
            windowColor.y = _566.y;
            windowColor.z = _566.z;
            if ((dustMap.x - progress) > 0.0f)
            {
                oColor = windowColor;
            }
        }
    }
    float4 param_9 = oColor;
    setOutputColor(param_9);
}

SPIRV_Cross_Output main(SPIRV_Cross_Input stage_input)
{
    iTexCoord = stage_input.iTexCoord;
    frag_main();
    SPIRV_Cross_Output stage_output;
    stage_output.outputColor = outputColor;
    return stage_output;
}
