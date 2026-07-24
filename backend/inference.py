import json
import torch
from PIL import Image

from training.models.efficientnet import AgriAIModel
from training.datasets.transforms import get_val_transforms


class Predictor:

    def __init__(
        self,
        checkpoint_path="checkpoints/best_model.pth",
        classes_path="outputs/class_to_idx.json",
        device=None,
    ):

        self.device = (
            device
            if device
            else ("cuda" if torch.cuda.is_available() else "cpu")
        )

        with open(classes_path, "r") as f:
            class_to_idx = json.load(f)

        self.idx_to_class = {
            v: k for k, v in class_to_idx.items()
        }

        self.model = AgriAIModel(
            num_classes=len(class_to_idx),
            pretrained=False,
        ).to(self.device)

        checkpoint = torch.load(
            checkpoint_path,
            map_location=self.device,
        )

        self.model.load_state_dict(checkpoint["model_state_dict"])

        self.model.eval()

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