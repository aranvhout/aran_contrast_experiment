function lum = calcLum(contrast, brightness, bgColor)
    lum = (contrast * brightness) + ((1 - contrast) * bgColor);