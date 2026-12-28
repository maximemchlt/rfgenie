cbuffer Inputs : register(b0)
{
    float4 _93_U[32] : packoffset(c0);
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

static float PORTAL_OPEN_TIME;
static float PORTAL_CLOSE_TIME;
static float WINDOW_OPEN_TIME;

float easeOutBack(float x, float e)
{
    float p = x - 1.0f;
    return ((p * p) * (((e + 1.0f) * p) + e)) + 1.0f;
}

float getPortalScale()
{
    float scale = 1.0f;
    float closeTime = PORTAL_CLOSE_TIME / _93_U[0].w;
    float openTime = PORTAL_OPEN_TIME / _93_U[0].w;
    if (_93_U[0].z < openTime)
    {
        float param = _93_U[0].z / openTime;
        float param_1 = 1.5f;
        scale = easeOutBack(param, param_1);
    }
    else
    {
        if (_93_U[0].z > (1.0f - closeTime))
        {
            float param_2 = 1.0f - (((_93_U[0].z - 1.0f) + closeTime) / closeTime);
            float param_3 = 1.5f;
            scale = easeOutBack(param_2, param_3);
        }
    }
    return scale;
}

float easeInBack(float x, float e)
{
    return (x * x) * (((e + 1.0f) * x) - e);
}

float2 getPortalWobble(float2 coords)
{
    float _454;
    if (_93_U[0].x > 0.5f)
    {
        _454 = 1.0f - _93_U[0].z;
    }
    else
    {
        _454 = _93_U[0].z;
    }
    float progress = (_454 / WINDOW_OPEN_TIME) * _93_U[0].w;
    progress = clamp(1.0f - abs((progress - 1.0f) / 0.800000011920928955078125f), 0.0f, 1.0f);
    float param = progress;
    float param_1 = 1.7000000476837158203125f;
    progress = easeInBack(param, param_1);
    float dist = length(coords);
    return (((coords * (1.0f - dist)) * exp(-dist)) * progress) * 1.2000000476837158203125f;
}

float2 whirl(float2 coords, float warping, float rotation)
{
    float angle = (pow(1.0f - length(coords), 2.0f) * warping) + rotation;
    float s = sin(angle);
    float c = cos(angle);
    return float2(dot(coords, float2(c, -s)), dot(coords, float2(s, c)));
}

float2 getWhirledCoords(float2 coords, float speedMultiplier, float warpMultiplier)
{
    float rotation = ((_93_U[6].x * _93_U[0].z) * _93_U[0].w) * speedMultiplier;
    float warping = (_93_U[7].x * (6.0f + (1.5f * _93_U[0].z))) * warpMultiplier;
    float2 param = coords;
    float param_1 = warping;
    float param_2 = rotation;
    return whirl(param, param_1, param_2);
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

float2 getRandomDisplace(float2 seed, float scale)
{
    float2 param = (seed * scale) + _93_U[4].xy;
    float2 param_1 = ((seed * scale) + _93_U[4].xy) + float2(7.889999866485595703125f, 123.0f);
    return float2(simplex2D(param) - 0.5f, simplex2D(param_1) - 0.5f);
}

float3 darken(float3 color, float fac)
{
    return color * (1.0f - fac);
}

float4 alphaOver(float4 under, float4 over)
{
    bool _197 = under.w == 0.0f;
    bool _203;
    if (_197)
    {
        _203 = over.w == 0.0f;
    }
    else
    {
        _203 = _197;
    }
    if (_203)
    {
        return 0.0f.xxxx;
    }
    float alpha = lerp(under.w, 1.0f, over.w);
    return float4(lerp(under.xyz * under.w, over.xyz, over.w.xxx) / alpha.xxx, alpha);
}

float3 lighten(float3 color, float fac)
{
    return color + ((1.0f.xxx - color) * fac);
}

float4 getPortalColor()
{
    float2 coords = (iTexCoord - 0.5f.xx) * 2.0f;
    coords *= 1.5f;
    float scale = getPortalScale();
    coords /= max((scale * 0.5f) + 0.5f, 0.00999999977648258209228515625f).xx;
    float2 param = coords;
    float2 wobble = getPortalWobble(param);
    float detailScale = (10000.0f / (_93_U[1].x + _93_U[1].y)) / _93_U[8].x;
    float2 param_1 = coords - (wobble * 1.0f);
    float param_2 = 0.25f;
    float param_3 = 1.0f;
    float2 layerCoords = getWhirledCoords(param_1, param_2, param_3);
    float2 param_4 = layerCoords;
    float param_5 = 2.099999904632568359375f;
    float2 displace = getRandomDisplace(param_4, param_5);
    layerCoords += (displace * 0.100000001490116119384765625f);
    float dist = length(layerCoords);
    float alpha = (dist > 1.0f) ? 0.0f : 1.0f;
    float3 param_6 = _93_U[5].xyz;
    float param_7 = 0.800000011920928955078125f;
    float3 param_8 = _93_U[5].xyz;
    float param_9 = 0.20000000298023223876953125f;
    float4 color = float4(lerp(darken(param_6, param_7), darken(param_8, param_9), pow(dist, 5.0f).xxx), alpha);
    float rand = dot(displace, displace);
    float2 param_10 = (((layerCoords / detailScale.xx) * 1.0f) + float2(12.30000019073486328125f, 56.40000152587890625f)) + _93_U[4].xy;
    float _noise = simplex2D(param_10);
    float3 param_11 = _93_U[5].xyz;
    float param_12 = 0.300000011920928955078125f;
    float4 layer = float4(darken(param_11, param_12), (_noise > 0.60000002384185791015625f) ? alpha : 0.0f);
    float4 param_13 = color;
    float4 param_14 = layer;
    color = alphaOver(param_13, param_14);
    float2 param_15 = coords - (wobble * 1.5f);
    float param_16 = 0.75f;
    float param_17 = 0.5f;
    layerCoords = getWhirledCoords(param_15, param_16, param_17);
    float2 param_18 = layerCoords;
    float param_19 = 12.19999980926513671875f;
    displace = getRandomDisplace(param_18, param_19);
    layerCoords += (displace * 0.100000001490116119384765625f);
    float2 param_20 = ((layerCoords / detailScale.xx) * 1.2999999523162841796875f) + _93_U[4].xy;
    _noise = simplex2D(param_20);
    layer = float4(_93_U[5].xyz, (_noise > 0.60000002384185791015625f) ? alpha : 0.0f);
    float4 param_21 = color;
    float4 param_22 = layer;
    color = alphaOver(param_21, param_22);
    color = clamp(color, 0.0f.xxxx, 1.0f.xxxx);
    float edge = ((lerp(1.0f, 5.0f, rand) * 5.0f) * detailScale) - (150.0f * abs(dist - 1.0f));
    layer = float4(_93_U[5].xyz, clamp(edge, 0.0f, 1.0f));
    float4 param_23 = color;
    float4 param_24 = layer;
    color = alphaOver(param_23, param_24);
    float2 param_25 = coords - (wobble * 1.7999999523162841796875f);
    float param_26 = 1.25f;
    float param_27 = 0.0f;
    layerCoords = getWhirledCoords(param_25, param_26, param_27);
    float2 param_28 = ((layerCoords / detailScale.xx) * 3.0f) + _93_U[4].xy;
    _noise = simplex2D(param_28);
    float3 param_29 = _93_U[5].xyz;
    float param_30 = 0.800000011920928955078125f;
    float3 _848 = lighten(param_29, param_30) * clamp(pow((_noise * rand) + 0.89999997615814208984375f, 50.0f), 0.0f, 1.0f);
    layer.x = _848.x;
    layer.y = _848.y;
    layer.z = _848.z;
    float4 _857 = color;
    float3 _859 = _857.xyz + layer.xyz;
    color.x = _859.x;
    color.y = _859.y;
    color.z = _859.z;
    color.w *= pow(clamp(scale, 0.0f, 1.0f), 2.0f);
    return clamp(color, 0.0f.xxxx, 1.0f.xxxx);
}

float4 getInputColor(float2 coords)
{
    float2 p = ((coords * _93_U[1].xy) - _93_U[1].z.xx) / (_93_U[1].xy - (2.0f * _93_U[1].z).xx);
    float4 color = 0.0f.xxxx;
    bool _126 = p.x > (-0.00999999977648258209228515625f);
    bool _133;
    if (_126)
    {
        _133 = p.x < 1.0099999904632568359375f;
    }
    else
    {
        _133 = _126;
    }
    bool _140;
    if (_133)
    {
        _140 = p.y > (-0.00999999977648258209228515625f);
    }
    else
    {
        _140 = _133;
    }
    bool _146;
    if (_140)
    {
        _146 = p.y < 1.0099999904632568359375f;
    }
    else
    {
        _146 = _140;
    }
    if (_146)
    {
        color = uTexture.SampleLevel(_uTexture_sampler, p, 0.0f);
    }
    if (color.w > 0.0f)
    {
        float _163 = color.w;
        float4 _164 = color;
        float3 _167 = _164.xyz / _163.xxx;
        color.x = _167.x;
        color.y = _167.y;
        color.z = _167.z;
    }
    return color;
}

float4 getWindowColor()
{
    float _883;
    if (_93_U[0].x > 0.5f)
    {
        _883 = 1.0f - _93_U[0].z;
    }
    else
    {
        _883 = _93_U[0].z;
    }
    float progress = (_883 / WINDOW_OPEN_TIME) * _93_U[0].w;
    float param = clamp(progress, 0.0f, 1.0f);
    float param_1 = 1.2000000476837158203125f;
    progress = easeInBack(param, param_1);
    float2 coords = (iTexCoord * 2.0f) - 1.0f.xx;
    coords /= lerp(1.0f, 0.300000011920928955078125f, progress).xx;
    coords.y /= lerp(1.0f, 0.800000011920928955078125f, progress);
    coords.x /= lerp(1.0f, 1.0f - ((-0.100000001490116119384765625f) * coords.y), progress);
    coords = (coords * 0.5f) + 0.5f.xx;
    float2 param_2 = coords;
    float4 oColor = getInputColor(param_2);
    oColor.w *= clamp((1.0f - progress) * 3.0f, 0.0f, 1.0f);
    return oColor;
}

void setOutputColor(inout float4 c)
{
    c = clamp(c, 0.0f.xxxx, 1.0f.xxxx);
    outputColor = float4(c.xyz * c.w, c.w);
}

void frag_main()
{
    PORTAL_OPEN_TIME = 0.4000000059604644775390625f;
    PORTAL_CLOSE_TIME = 0.4000000059604644775390625f;
    WINDOW_OPEN_TIME = 0.3499999940395355224609375f;
    float4 portal = getPortalColor();
    float4 window = getWindowColor();
    float4 param = portal;
    float4 param_1 = window;
    float4 param_2 = alphaOver(param, param_1);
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
