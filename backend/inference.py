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
from utils.leaf_check import (
    auto_crop_leaf,
    check_foliar_presence,
    check_non_plant_artifacts,
    compute_chlorophyll_ratio,
)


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
        self.model = load_model(model_path, num_classes=len(self.idx_to_class)).to(self.device)
        self.model.eval()
        self.transform = get_val_transforms(image_size)

        # Precompute class index to crop mapping for crop-level consensus
        self.idx_to_crop = {}
        for idx, cname in self.idx_to_class.items():
            crop, _ = split_class_name(cname)
            self.idx_to_crop[idx] = crop

    def predict_detailed(self, image: Image.Image, top_k: int = 3):
        """
        Comprehensive two-stage evaluation:
        1. Foliar Saliency Auto-Crop: automatically isolates the leaf blade from
           browser windows, monitor borders, or table backgrounds.
        2. Biological & foliar presence verification (rules out cars, bikes, metal, asphalt).
        3. Neural feature space OOD & energy evaluation (rules out non-plant objects).
        4. Crop-level hierarchical consensus aggregation.
        """
        # Step 0: Check raw non-plant artifacts to catch vehicles/roads before cropping
        raw_non_plant_frac = check_non_plant_artifacts(image)

        # Step 1: Auto-crop to the leaf region if surrounded by margins/toolbars/monitor frame
        eval_image, was_cropped = auto_crop_leaf(image)

        # Step 2: Biological foliar presence check on the leaf region
        plant_frac = check_foliar_presence(eval_image)
        non_plant_frac = check_non_plant_artifacts(eval_image)
        green_ratio = compute_chlorophyll_ratio(eval_image)

        # Step 3: Extract deep neural representations
        preprocessed = preprocess_for_inference(eval_image, self.image_size)
        tensor = self.transform(preprocessed).unsqueeze(0).to(self.device)

        with torch.no_grad():
            feats = self.model.features(tensor)
            pooled = self.model.avgpool(feats).flatten(1)
            feat_norm = float(torch.norm(pooled, dim=1).item())
            logits = self.model.classifier(pooled)[0]

        max_logit = float(torch.max(logits).item())
        energy = -float(torch.logsumexp(logits, dim=0).item())
        probabilities = F.softmax(logits, dim=0)

        # Step 4: Crop-level probability aggregation
        crop_probs = {}
        for idx, prob in enumerate(probabilities):
            crop = self.idx_to_crop.get(idx, "Unknown")
            crop_probs[crop] = crop_probs.get(crop, 0.0) + float(prob.item())

        sorted_crops = sorted(crop_probs.items(), key=lambda x: x[1], reverse=True)
        top_crop, top_crop_prob = sorted_crops[0] if sorted_crops else ("Unknown", 0.0)

        # Top-k individual disease predictions
        top_probs, top_indices = torch.topk(probabilities, k=min(top_k, len(probabilities)))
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

        # Step 5: Dual-branch calibrated leaf validation:
        # Branch A: Real vegetative green leaf (field camera, mobile screen, or Google image)
        is_green_leaf = (
            green_ratio >= 0.035
            and non_plant_frac < 0.50
            and raw_non_plant_frac < 0.55
            and feat_norm >= 14.0
            and max_logit >= 2.2
            and top_crop_prob >= 0.35
        )

        # Branch B: Diseased/chlorotic/necrotic leaf (blight/rust/scorch) with high-confidence neural foliar activations
        is_diseased_leaf = (
            plant_frac >= 0.05
            and non_plant_frac < 0.55
            and raw_non_plant_frac < 0.55
            and feat_norm >= 16.0
            and max_logit >= 3.5
            and energy <= -3.5
            and top_crop_prob >= 0.40
        )

        is_valid_crop = is_green_leaf or is_diseased_leaf

        rejection_reason = None
        if not is_valid_crop:
            if raw_non_plant_frac >= 0.55 or non_plant_frac >= 0.50:
                rejection_reason = "Dominated by synthetic, metallic, vehicle, or asphalt artifacts"
            elif green_ratio < 0.035 and plant_frac < 0.05:
                rejection_reason = "No biological plant foliage or chlorophyll detected"
            elif feat_norm < 14.0 or max_logit < 2.2:
                rejection_reason = "Image features do not match agricultural plant leaves"
            else:
                rejection_reason = "Unrecognized or non-crop object"

        return {
            "is_valid_crop": is_valid_crop,
            "was_cropped": was_cropped,
            "top_crop": top_crop,
            "top_crop_prob": round(top_crop_prob * 100, 2),
            "top_predictions": predictions,
            "feat_norm": round(feat_norm, 2),
            "max_logit": round(max_logit, 2),
            "energy": round(energy, 2),
            "plant_fraction": round(plant_frac, 3),
            "non_plant_fraction": round(non_plant_frac, 3),
            "chlorophyll_ratio": round(green_ratio, 3),
            "rejection_reason": rejection_reason,
        }

    def predict(self, image: Image.Image, top_k: int = 3):
        """
        Backwards-compatible wrapper returning list of top-k predictions.
        """
        details = self.predict_detailed(image, top_k=top_k)
        return details["top_predictions"]