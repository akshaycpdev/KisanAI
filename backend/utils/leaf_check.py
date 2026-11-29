import numpy as np
from PIL import Image


def compute_chlorophyll_ratio(image: Image.Image) -> float:
    """
    Returns the fraction of pixels [0.0 - 1.0] matching live vegetative chlorophyll:
    - Excess green index where Green > Red and Green > Blue with sufficient brightness.
    """
    img = image.convert("RGB").resize((128, 128))
    arr = np.asarray(img).astype("float32") / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    is_chlorophyll = (g > r * 0.98) & (g > b * 1.05) & (g > 0.12)
    return float(is_chlorophyll.mean())


def check_foliar_presence(image: Image.Image) -> float:
    """
    Returns the fraction of pixels [0.0 - 1.0] matching biological plant tissue:
    - Chlorophyll green (healthy vegetative tissue)
    - Chlorotic yellow / orange / amber (yellowing, viral mottling, senescence)
    - Necrotic brown / tan / dark red (foliar blights, leaf spots, rusts, scorch)
    """
    img = image.convert("RGB").resize((128, 128))
    arr = np.asarray(img).astype("float32") / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]

    maxc = arr.max(axis=-1)
    minc = arr.min(axis=-1)
    delta = maxc - minc
    has_color = delta > 1e-5

    hue = np.zeros_like(maxc)
    r_is_max = has_color & (maxc == r)
    g_is_max = has_color & (maxc == g) & ~r_is_max

    safe_delta = np.where(has_color, delta, 1.0)
    hue[r_is_max] = (60 * ((g[r_is_max] - b[r_is_max]) / safe_delta[r_is_max]) + 360) % 360
    hue[g_is_max] = (60 * ((b[g_is_max] - r[g_is_max]) / safe_delta[g_is_max]) + 120) % 360
    hue[has_color & ~r_is_max & ~g_is_max] = (60 * ((r[has_color & ~r_is_max & ~g_is_max] - g[has_color & ~r_is_max & ~g_is_max]) / safe_delta[has_color & ~r_is_max & ~g_is_max]) + 240) % 360

    sat = np.where(maxc > 1e-5, delta / np.clip(maxc, 1e-5, None), 0)
    val = maxc

    # Plant foliage color spectrum:
    # 1. Green chlorophyll: H in [32, 165], Sat >= 0.10, Val >= 0.08
    # 2. Chlorosis/Necrosis: H in [18, 32], Sat >= 0.12, Val >= 0.10
    plant_pixels = (
        (hue >= 18) & (hue <= 165) &
        (sat >= 0.10) &
        (val >= 0.08) & (val <= 0.98)
    )

    return float(plant_pixels.mean())


def auto_crop_leaf(image: Image.Image, padding: float = 0.08):
    """
    Finds the bounding box of dominant plant/leaf tissue in the image
    and crops tightly to it, eliminating browser borders, monitor bezels,
    toolbars, or tabletop backgrounds.
    Returns (cropped_image, was_cropped).
    """
    w, h = image.size
    small = image.convert("RGB").resize((160, 160))
    arr = np.asarray(small).astype("float32") / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]

    # Foliar mask (green or chlorotic/necrotic plant tissue)
    is_green = (g > r * 0.96) & (g > b * 1.02) & (g > 0.08)
    is_warm_plant = (r > b * 1.15) & (g > b * 1.05) & (g > 0.12) & (r > 0.15) & (r < 0.95)
    foliar_mask = is_green | is_warm_plant

    mean_foliar = float(foliar_mask.mean())
    if 0.03 <= mean_foliar <= 0.85:
        rows = np.any(foliar_mask, axis=1)
        cols = np.any(foliar_mask, axis=0)
        rmin, rmax = np.where(rows)[0][[0, -1]]
        cmin, cmax = np.where(cols)[0][[0, -1]]

        scale_y = h / 160.0
        scale_x = w / 160.0

        y1 = max(0, int((rmin - padding * 160) * scale_y))
        y2 = min(h, int((rmax + padding * 160) * scale_y))
        x1 = max(0, int((cmin - padding * 160) * scale_x))
        x2 = min(w, int((cmax + padding * 160) * scale_x))

        if (x2 - x1) >= 64 and (y2 - y1) >= 64:
            return image.crop((x1, y1, x2, y2)), True

    return image, False


def check_non_plant_artifacts(image: Image.Image) -> float:
    """
    Returns the fraction of pixels [0.0 - 1.0] matching synthetic or vehicular artifacts:
    - High-saturation cobalt blue (sky, vehicle paint, blue tarps, denim)
    - Saturated magenta / neon pink
    - Desaturated metallic gray / asphalt / chrome / rubber black
    """
    img = image.convert("RGB").resize((128, 128))
    arr = np.asarray(img).astype("float32") / 255.0
    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]

    maxc = arr.max(axis=-1)
    minc = arr.min(axis=-1)
    delta = maxc - minc
    has_color = delta > 1e-5

    hue = np.zeros_like(maxc)
    r_is_max = has_color & (maxc == r)
    g_is_max = has_color & (maxc == g) & ~r_is_max
    safe_delta = np.where(has_color, delta, 1.0)
    hue[r_is_max] = (60 * ((g[r_is_max] - b[r_is_max]) / safe_delta[r_is_max]) + 360) % 360
    hue[g_is_max] = (60 * ((b[g_is_max] - r[g_is_max]) / safe_delta[g_is_max]) + 120) % 360
    hue[has_color & ~r_is_max & ~g_is_max] = (60 * ((r[has_color & ~r_is_max & ~g_is_max] - g[has_color & ~r_is_max & ~g_is_max]) / safe_delta[has_color & ~r_is_max & ~g_is_max]) + 240) % 360

    sat = np.where(maxc > 1e-5, delta / np.clip(maxc, 1e-5, None), 0)
    val = maxc

    # Non-plant synthetic colors
    is_blue_sky_car = (hue >= 190) & (hue <= 265) & (sat >= 0.22) & (val >= 0.15)
    is_magenta = ((hue >= 280) & (hue <= 350) | (hue >= 166) & (hue < 190)) & (sat >= 0.30)
    is_metallic_road = (sat < 0.08) & (val > 0.08) & (val < 0.90)
    is_tire_black = (val <= 0.07)

    non_plant = is_blue_sky_car | is_magenta | is_metallic_road | is_tire_black
    return float(non_plant.mean())


def looks_like_plant(image: Image.Image, debug: bool = False) -> bool:
    """
    Combined color-based foliar sanity check.
    """
    plant_frac = check_foliar_presence(image)
    non_plant_frac = check_non_plant_artifacts(image)
    plausible = (plant_frac >= 0.05) and (non_plant_frac < 0.70)
    if debug:
        print(f"DEBUG: plant_frac={plant_frac:.3f}, non_plant_frac={non_plant_frac:.3f} -> plausible={plausible}")
    return plausible
