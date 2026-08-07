"""
Reusable model-loading utility.

Loads the KISANAI plant-disease classifier, which is a PyTorch
EfficientNetV2-S checkpoint (best_model.pth, state_dict only), plus the
idx -> class-name mapping used to interpret its output.
"""

import json
from pathlib import Path

import torch

from models.effecientnet import KISANAIModel


def load_class_map(classes_path: Path) -> dict:
    """
    Load the idx -> class-name mapping from disk.

    Supports two JSON shapes, so it works whether you paste in the
    training-time `class_to_idx` (name -> idx) or a manually-written
    idx -> name map:

      1) {"class_name": 0, "other_class": 1, ...}   (name -> idx)
      2) {"0": "class_name", "1": "other_class", ...}  (idx -> name)
    """
    with open(classes_path, "r") as f:
        raw = json.load(f)

    if not raw:
        raise ValueError(f"Class map at {classes_path} is empty.")

    sample_value = next(iter(raw.values()))

    if isinstance(sample_value, int):
        # {class_name: idx} -> invert to {idx: class_name}
        return {v: k for k, v in raw.items()}

    # Already {idx (as str): class_name} -> just normalize keys to int
    return {int(k): v for k, v in raw.items()}


def load_model(model_path: Path, num_classes: int) -> torch.nn.Module:
    """
    Build the KISANAI EfficientNetV2-S architecture and load the trained
    weights (state_dict) from the .pth checkpoint. Runs on CPU by default,
    which is what any low-cost cloud instance will have.
    """
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

    model = KISANAIModel(num_classes=num_classes, pretrained=False)

    state_dict = torch.load(model_path, map_location=device)
    if isinstance(state_dict, dict):
        if "model_state" in state_dict:
            state_dict = state_dict["model_state"]
        elif "state_dict" in state_dict:
            state_dict = state_dict["state_dict"]

    model.load_state_dict(state_dict)
    model.to(device)
    model.eval()

    return model