import json
import sys
from pathlib import Path

import torch
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from training.datasets.transforms import get_val_transforms
from model_loader import load_class_map, load_model


class Predictor:

    def __init__(
        self,
        checkpoint_path=None,
        classes_path=None,
        device=None,
    ):

        self.device = (
            device
            if device
            else ("cuda" if torch.cuda.is_available() else "cpu")
        )

        if checkpoint_path is None:
            checkpoint_path = ROOT / "backend" / "models" / "best_model.pth"
        elif not Path(checkpoint_path).is_absolute():
            checkpoint_path = ROOT / checkpoint_path

        if classes_path is None:
            classes_path = ROOT / "backend" / "models" / "class_to_idx.json"
        elif not Path(classes_path).is_absolute():
            classes_path = ROOT / classes_path

        self.idx_to_class = load_class_map(classes_path)

        self.model = load_model(
            checkpoint_path=checkpoint_path,
            num_classes=len(self.idx_to_class),
            device=self.device,
        )

        self.transform = get_val_transforms()

    @torch.no_grad()
    def predict(self, image: Image.Image):

        image = image.convert("RGB")

        image = self.transform(image)

        image = image.unsqueeze(0).to(self.device)

        outputs = self.model(image)

        probabilities = torch.softmax(outputs, dim=1)

        confidence, prediction = torch.max(
            probabilities,
            dim=1,
        )

        class_name = self.idx_to_class[
            prediction.item()
        ]

        crop, disease = class_name.split("/", 1)

        return {
            "crop": crop,
            "disease": disease,
            "confidence": round(
                confidence.item() * 100,
                2,
            ),
        }