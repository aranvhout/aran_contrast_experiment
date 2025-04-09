function lum = calcLum(contrast, brightness, bgColor)
    lum = (p.contrast * brightness) + ((1 - contrast) * bgColor);