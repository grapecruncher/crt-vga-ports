/*
CRT VGA - DuckStation GLSL
Revision 6: finer one-pixel horizontal scanline cadence.
The X-axis RGB mask remains disabled to avoid the unwanted vertical stripe pattern.
*/

/*
[configuration]

[OptionRangeFloat]
GUIName = Scanline Thickness
OptionName = SCANTHICK
MinValue = 1.0
MaxValue = 4.0
StepAmount = 1.0
DefaultValue = 1.0
[/OptionRangeFloat]

[OptionRangeFloat]
GUIName = Scanline Intensity
OptionName = INTENSITY
MinValue = 0.0
MaxValue = 1.0
StepAmount = 0.02
DefaultValue = 0.15
[/OptionRangeFloat]

[OptionRangeFloat]
GUIName = Luminance Boost
OptionName = BRIGHTBOOST
MinValue = 0.0
MaxValue = 1.0
StepAmount = 0.01
DefaultValue = 0.15
[/OptionRangeFloat]

[OptionRangeInteger]
GUIName = Mask Type (disabled in this port)
OptionName = shadowmask
MinValue = 0
MaxValue = 1
StepAmount = 1
DefaultValue = 0
[/OptionRangeInteger]

[OptionRangeFloat]
GUIName = Mask Size (disabled in this port)
OptionName = msk_size
MinValue = 1.0
MaxValue = 2.0
StepAmount = 1.0
DefaultValue = 1.0
[/OptionRangeFloat]

[OptionRangeFloat]
GUIName = Mask Strength (disabled in this port)
OptionName = CGWG
MinValue = 0.0
MaxValue = 1.0
StepAmount = 0.1
DefaultValue = 0.3
[/OptionRangeFloat]

[OptionRangeFloat]
GUIName = Blur Strength
OptionName = BLUR
MinValue = 0.0
MaxValue = 1.0
StepAmount = 0.1
DefaultValue = 0.6
[/OptionRangeFloat]

[OptionRangeFloat]
GUIName = Gamma
OptionName = GAMMA
MinValue = 0.0
MaxValue = 0.8
StepAmount = 0.01
DefaultValue = 0.45
[/OptionRangeFloat]

[OptionRangeFloat]
GUIName = Saturation
OptionName = SATURATION
MinValue = 0.0
MaxValue = 2.0
StepAmount = 0.05
DefaultValue = 1.0
[/OptionRangeFloat]

[/configuration]
*/

vec3 saturation(vec3 textureColor)
{
    vec3 luminanceWeighting = vec3(0.3, 0.6, 0.1);
    float luminance = dot(textureColor, luminanceWeighting);
    return mix(vec3(luminance), textureColor, SATURATION);
}

void main()
{
    vec2 pos = GetCoordinates();
    vec2 textureSize = GetWindowSize();
    vec2 invDims = GetInvWindowSize();

    vec2 p = pos * textureSize;
    vec2 i = floor(p) * 1.0001 + 0.5;
    vec2 f = p - i;
    p = (i + 4.0 * f * f * f) * invDims;
    p.x = mix(p.x, pos.x, BLUR);

    vec3 texel = SampleLocation(p).rgb;
    vec3 pixelHigh = ((1.0 + BRIGHTBOOST) - (0.2 * texel)) * texel;
    vec3 pixelLow  = ((1.0 - INTENSITY) + (0.1 * texel)) * texel;

    // Use framebuffer pixel rows, not normalized texture coordinates.
    // Default thickness 1.0 alternates every output pixel row; increase only
    // if a stronger, chunkier scanline pattern is explicitly desired.
    float rowBand = mod(floor(GetFragCoord().y / max(SCANTHICK, 1.0)), 2.0);
    float selectHigh = step(1.0, rowBand);
    float selectLow = 1.0 - selectHigh;

    vec3 pixelColor = (selectLow * pixelLow) + (selectHigh * pixelHigh);
    pixelColor *= pixelColor;
    pixelColor = pow(pixelColor, vec3(GAMMA));
    pixelColor = saturation(pixelColor);

    SetOutput(vec4(pixelColor, 1.0));
}
