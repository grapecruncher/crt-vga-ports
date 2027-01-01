#version 450

layout(push_constant) uniform Push
{
    vec4 SourceSize;
    vec4 OutputSize;
    float SCANTHICK;
    float INTENSITY;
    float BRIGHTBOOST;
    float shadowmask;
    float msk_size;
    float CGWG;
    float BLUR;
    float GAMMA;
    float SATURATION;
} params;

#pragma parameter SCANTHICK "SCANLINE THICKNESS" 2.0 2.0 4.0 1.0
#pragma parameter INTENSITY "SCANLINE INTENSITY" 0.6 0.0 1.0 0.02
#pragma parameter BRIGHTBOOST "LUMINANCE BOOST" 0.25 0.0 1.0 0.01
#pragma parameter shadowmask "MASK TYPE 0:CGWG, 1:LOTTES" 0.0 -1.0 1.0 1.0
#pragma parameter msk_size "MASK SIZE" 1.0 1.0 2.0 1.0
#pragma parameter CGWG "MASK STRENGTH" 0.3 0.0 1.0 0.1
#pragma parameter BLUR "BLUR STRENGTH" 0.6 0.0 1.0 0.1
#pragma parameter GAMMA "GAMMA" 0.45 0.0 0.80 0.01
#pragma parameter SATURATION "SATURATION" 1.0 0.0 2.0 0.05

layout(std140, set = 0, binding = 0) uniform UBO
{
    mat4 MVP;
} global;

#pragma stage vertex
layout(location = 0) in vec4 Position;
layout(location = 1) in vec2 TexCoord;
layout(location = 0) out vec2 vTexCoord;

void main()
{
    gl_Position = global.MVP * Position;
    vTexCoord = TexCoord * 1.00001;
}

#pragma stage fragment
layout(location = 0) in vec2 vTexCoord;
layout(location = 0) out vec4 FragColor;
layout(set = 0, binding = 2) uniform sampler2D Source;

vec3 mask(float pixelX)
{
    float p = floor(pixelX / params.msk_size);
    vec3 Mask = vec3(1.0);
    float m = 1.0 - params.CGWG;

    if (params.shadowmask == 0.0)
    {
        float pos = fract(p * 0.5);
        if (pos < 0.5)
            Mask = vec3(1.0, m, 1.0);
        else
            Mask = vec3(m, 1.0, m);
    }

    if (params.shadowmask == 1.0)
    {
        float pos = fract(p * 0.3333);
        if (pos < 0.333)
            Mask = vec3(1.0, m, m);
        else if (pos < 0.666)
            Mask = vec3(m, 1.0, m);
        else
            Mask = vec3(m, m, 1.0);
    }

    return Mask;
}

vec3 saturation(vec3 textureColor)
{
    vec3 luminanceWeighting = vec3(0.3, 0.6, 0.1);
    float luminance = dot(textureColor, luminanceWeighting);
    return mix(vec3(luminance), textureColor, params.SATURATION);
}

void main()
{
    // Preserve the original GLSL TextureSize / inverse-dimensions sampling.
    vec2 pos = vTexCoord;
    vec2 textureSize = params.SourceSize.xy;
    vec2 invDims = params.SourceSize.zw;
    vec2 p = pos * textureSize;
    vec2 i = floor(p) * 1.0001 + 0.5;
    vec2 f = p - i;
    p = (i + 4.0 * f * f * f) * invDims;
    p.x = mix(p.x, pos.x, params.BLUR);

    vec3 texel = texture(Source, p).rgb;
    vec3 pixelHigh = ((1.0 + params.BRIGHTBOOST) - (0.2 * texel)) * texel;
    vec3 pixelLow  = ((1.0 - params.INTENSITY) + (0.1 * texel)) * texel;

    float selectY = mod(vTexCoord.y * params.SCANTHICK * textureSize.y, 2.0);
    float selectHigh = step(1.0, selectY);
    float selectLow = 1.0 - selectHigh;

    vec3 pixelColor = (selectLow * pixelLow) + (selectHigh * pixelHigh);
    pixelColor *= pixelColor;

    // The original uses gl_FragCoord.x for the mask; retain screen-space X.
    pixelColor *= mask(gl_FragCoord.x);

    pixelColor = pow(pixelColor, vec3(params.GAMMA));
    pixelColor = saturation(pixelColor);
    FragColor = vec4(pixelColor, 1.0);
}
