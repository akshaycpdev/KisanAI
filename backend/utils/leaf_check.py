"""
Lightweight sanity check to catch obviously non-plant images (cars, faces,
screenshots, random objects, etc.) before running them through the disease
classifier.

Why this exists: `models/plant_disease_model.pt` is a closed-set classifier
over 38 crop/disease classes and nothing else - it was never trained with a
"not a leaf" class, so softmax always normalizes over those 38 buckets and
forces every image into one of them, sometimes with deceptively high
confidence. This is expected behaviour for that kind of model, not a bug in
the inference code, and the proper long-term fix is training/adding a real
"is this a leaf" class or a dedicated OOD detector. Until then, this module
is a cheap, fast, heuristic stand-in: real leaf photos (healthy or
diseased) are overwhelmingly green/yellow-green/brown, so we reject images
that don't have enough of that colour profile. It intentionally errs on
the side of letting borderline/unusual leaf photos through, since a false
rejection is more annoying to a genuine user than an occasional bad guess.
"""

import numpy as np
from PIL import Image

# Fraction of pixels that need to fall in the "vegetation-like" hue/sat/value
# band below for an image to be treated as plausibly a plant leaf. Tuned
# to reject non-plant images (cars, bikes, etc.) while allowing leaf photos.
MIN_VEGETATION_FRACTION = 0.15


def looks_like_plant(image: Image.Image, debug: bool = False) -> bool:
    img = image.convert("RGB").resize((128, 128))
    arr = np.asarray(img).astype("float32") / 255.0

    r, g, b = arr[..., 0], arr[..., 1], arr[..., 2]
    maxc = arr.max(axis=-1)
    minc = arr.min(axis=-1)
    delta = maxc - minc

    hue = np.zeros_like(maxc)
    has_color = delta > 1e-6

    r_is_max = has_color & (maxc == r)
    g_is_max = has_color & (maxc == g) & ~r_is_max
    b_is_max = has_color & ~r_is_max & ~g_is_max

    safe_delta = np.where(has_color, delta, 1.0)  # avoid div-by-zero
    hue[r_is_max] = (60 * ((g[r_is_max] - b[r_is_max]) / safe_delta[r_is_max]) + 360) % 360
    hue[g_is_max] = (60 * ((b[g_is_max] - r[g_is_max]) / safe_delta[g_is_max]) + 120) % 360
    hue[b_is_max] = (60 * ((r[b_is_max] - g[b_is_max]) / safe_delta[b_is_max]) + 240) % 360

    saturation = np.where(maxc > 1e-6, delta / np.clip(maxc, 1e-6, None), 0)
    value = maxc

    # Greens through yellow-greens through browns, with enough saturation
    # and brightness to rule out shadows / near-white backgrounds.
    vegetation = (
        (hue >= 25) & (hue <= 170) &
        (saturation >= 0.15) &
        (value >= 0.10) & (value <= 0.95)
    )

    fraction = float(vegetation.mean())
    if debug:
        print(f"DEBUG: Vegetation fraction = {fraction:.3f} (threshold = {MIN_VEGETATION_FRACTION})")
    return fraction >= MIN_VEGETATION_FRACTION
