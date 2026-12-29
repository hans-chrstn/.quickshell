.pragma library

function normalizeHex(value) {
    const text = String(value || "").trim().toLowerCase();
    if (/^#[0-9a-f]{6}$/.test(text))
        return text;
    if (/^#[0-9a-f]{3}$/.test(text))
        return "#" + text[1] + text[1] + text[2] + text[2] + text[3] + text[3];
    return "";
}

function rgbFromHex(value) {
    const hex = normalizeHex(value);
    if (!hex)
        return null;
    return {
        r: parseInt(hex.slice(1, 3), 16),
        g: parseInt(hex.slice(3, 5), 16),
        b: parseInt(hex.slice(5, 7), 16)
    };
}

function hsvFromHex(value) {
    const rgb = rgbFromHex(value);
    if (!rgb)
        return {
            h: 0,
            s: 0,
            v: 0
        };
    const red = rgb.r / 255;
    const green = rgb.g / 255;
    const blue = rgb.b / 255;
    const maximum = Math.max(red, green, blue);
    const minimum = Math.min(red, green, blue);
    const difference = maximum - minimum;
    let hue = 0;
    if (difference > 0) {
        if (maximum === red)
            hue = ((green - blue) / difference) % 6;
        else if (maximum === green)
            hue = (blue - red) / difference + 2;
        else
            hue = (red - green) / difference + 4;
        hue = ((hue / 6) + 1) % 1;
    }
    return {
        h: hue,
        s: maximum ? difference / maximum : 0,
        v: maximum
    };
}

function hexFromRgb(red, green, blue) {
    const channel = value => Math.round(Math.max(0, Math.min(255, value))).toString(16).padStart(2, "0");
    return "#" + channel(red) + channel(green) + channel(blue);
}

function hexFromHsv(hue, saturation, value) {
    const rgb = rgbFromHsv(hue, saturation, value);
    return hexFromRgb(rgb.r, rgb.g, rgb.b);
}

function rgbFromHsv(hue, saturation, value) {
    const numericHue = Number(hue);
    const numericSaturation = Number(saturation);
    const numericValue = Number(value);
    const h = ((Number.isFinite(numericHue) ? numericHue : 0) % 1 + 1) % 1;
    const s = Math.max(0, Math.min(1, Number.isFinite(numericSaturation) ? numericSaturation : 0));
    const v = Math.max(0, Math.min(1, Number.isFinite(numericValue) ? numericValue : 0));
    const chroma = v * s;
    const sector = h * 6;
    const secondary = chroma * (1 - Math.abs(sector % 2 - 1));
    const match = v - chroma;
    const parts = sector < 1 ? [chroma, secondary, 0] : sector < 2 ? [secondary, chroma, 0] : sector < 3 ? [0, chroma, secondary] : sector < 4 ? [0, secondary, chroma] : sector < 5 ? [secondary, 0, chroma] : [chroma, 0, secondary];
    return {
        r: Math.round((parts[0] + match) * 255),
        g: Math.round((parts[1] + match) * 255),
        b: Math.round((parts[2] + match) * 255)
    };
}

function formats(value, opacity = 1) {
    const hex = normalizeHex(value);
    const rgb = rgbFromHex(hex);
    if (!rgb)
        return null;
    const hsv = hsvFromHex(hex);
    const red = rgb.r / 255;
    const green = rgb.g / 255;
    const blue = rgb.b / 255;
    const maximum = Math.max(red, green, blue);
    const minimum = Math.min(red, green, blue);
    const lightness = (maximum + minimum) / 2;
    const difference = maximum - minimum;
    const hslSaturation = difference === 0 ? 0 : difference / (1 - Math.abs(2 * lightness - 1));
    const alpha = Math.round(Math.max(0, Math.min(1, Number(opacity) || 0)) * 100) / 100;
    return {
        hex: hex,
        rgb: `rgb(${rgb.r}, ${rgb.g}, ${rgb.b})`,
        rgba: `rgba(${rgb.r}, ${rgb.g}, ${rgb.b}, ${alpha})`,
        hsl: `hsl(${Math.round(hsv.h * 360)}, ${Math.round(hslSaturation * 100)}%, ${Math.round(lightness * 100)}%)`,
        hsv: `hsv(${Math.round(hsv.h * 360)}, ${Math.round(hsv.s * 100)}%, ${Math.round(hsv.v * 100)}%)`
    };
}
