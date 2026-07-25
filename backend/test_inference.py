import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from backend.inference import Predictor

predictor = Predictor()

image_path = ROOT / "dataset/raw/Apple/Black_rot/Black_rot (1).JPG"
if not image_path.exists():
    raise FileNotFoundError(f"Image not found: {image_path}")

image = Image.open(image_path)

result = predictor.predict(image)

print(result)