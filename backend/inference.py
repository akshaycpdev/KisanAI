import sys
from pathlib import Path

import torch
import torch.nn.functional as F
from PIL import Image

# Cap torch's internal (BLAS/intra-op) thread pool. On a small,
# memory-constrained instance like Render's lower tiers, torch defaults to
# spawning one thread per visible CPU core, each with its own stack and
# buffers - overhead that isn't worth it for a model this size serving one
# request at a time.
torch.set_num_threads(1)

ROOT = Path(__file__).resolve().parent
if str(ROOT) not in sys.path:
    sys.path.insert(0, str(ROOT))

from model_loader import load_class_map, load_model
from transforms import get_val_transforms, preprocess_for_inference


def split_class_name(name: str):
    """
    Split a raw class label into (crop, disease).

    Training folder-name conventions vary a lot between plant-disease
    datasets, so we try the common separators in order of specificity:
      - "Crop/Disease"          (this project's old convention)
      - "Crop___Disease"        (PlantVillage-style triple underscore)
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
    ):
        if model_path is None:
            model_path = ROOT / "models" / "plant_disease_model.pt"
        elif not Path(model_path).is_absolute():
            model_path = ROOT / model_path

        if classes_path is None:
            classes_path = ROOT / "models" / "class_to_idx.json"
        elif not Path(classes_path).is_absolute():
            classes_path = ROOT / classes_path

        self.image_size = image_size
        self.idx_to_class = load_class_map(classes_path)
        self.device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        self.model = load_model(model_path, num_classes=len(self.idx_to_class))
        self.transform = get_val_transforms(image_size)

    def predict(self, image: Image.Image, top_k: int = 3):
        """
        Return top-k predictions with their crops, diseases, and confidence scores.
        """

        # Preprocess to handle different lighting conditions
        image = preprocess_for_inference(image, self.image_size)
        tensor = self.transform(image).unsqueeze(0).to(self.device)

        with torch.no_grad():
            logits = self.model(tensor)
            probabilities = F.softmax(logits, dim=1)[0]

        # Get top-k predictions
        top_probs, top_indices = torch.topk(probabilities, k=top_k)

        predictions = []
        for prob, idx in zip(top_probs, top_indices):
            confidence = float(prob.item()) * 100
            class_name = self.idx_to_class.get(int(idx), f"Unknown_{idx}")
            crop, disease = split_class_name(class_name)
            predictions.append({
                "crop": crop,
                "disease": disease,
                "confidence": round(confidence, 2),
            })

        return predictions