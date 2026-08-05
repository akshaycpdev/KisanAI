import json
import sys
from pathlib import Path

import torch
import torch.nn.functional as F
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from model_loader import load_class_map, load_model
from transforms import get_val_transforms


def split_class_name(name: str):
    """
    Split a raw class label into (crop, disease).

    Training folder-name conventions vary a lot between plant-disease
    datasets, so we try the common separators in order of specificity:
      - "Crop/Disease"          (old dataset convention)
      - "Crop___Disease"        (PlantVillage-style triple underscore, current dataset)
      - "Crop__Disease"         (double underscore)
      - "Crop_Disease"          (single underscore, first occurrence)
    Falls back to the full name as "crop" with "Unknown" disease if none
    of these separators are present.
    """
    for sep in ("/", "___", "__", "_"):
        if sep in name:
            crop, disease = name.split(sep, 1)
            return crop, disease
    return name, "Unknown"


class Predictor:

    def __init__(
        self,
        model_path=None,
        classes_path=None,
        image_size=224,
        device=None,
    ):
        if model_path is None:
            model_path = ROOT / "backend" / "models" / "best_model.pth"
        elif not Path(model_path).is_absolute():
            model_path = ROOT / model_path

        if classes_path is None:
            classes_path = ROOT / "backend" / "models" / "class_to_idx.json"
        elif not Path(classes_path).is_absolute():
            classes_path = ROOT / classes_path

        self.image_size = image_size
        self.device = device or ("cuda" if torch.cuda.is_available() else "cpu")
        self.idx_to_class = load_class_map(classes_path)
        self.transform = get_val_transforms(image_size)
        self.model = load_model(model_path, num_classes=len(self.idx_to_class), device=self.device)

    def predict(self, image: Image.Image):
        image = image.convert("RGB")
        tensor = self.transform(image).unsqueeze(0).to(self.device)

        with torch.no_grad():
            logits = self.model(tensor)
            probs = F.softmax(logits, dim=1)[0]

        idx = int(torch.argmax(probs).item())
        confidence = float(probs[idx].item()) * 100

        class_name = self.idx_to_class.get(idx, f"Unknown_{idx}")

        crop, disease = split_class_name(class_name)

        return {
            "crop": crop,
            "disease": disease,
            "confidence": round(confidence, 2),
        }