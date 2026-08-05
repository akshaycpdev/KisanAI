import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from inference import Predictor

predictor = Predictor()

if len(sys.argv) < 2:
    raise SystemExit(
        "Usage: python test_inference.py <path-to-leaf-image>"
    )

image_path = Path(sys.argv[1])
if not image_path.exists():
    raise FileNotFoundError(f"Image not found: {image_path}")

image = Image.open(image_path)

result = predictor.predict(image)

print(result)