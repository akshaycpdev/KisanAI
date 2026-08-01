"""
Reusable model-loading utility.

Encapsulates the "build architecture -> load checkpoint -> eval mode"
sequence so it isn't duplicated between inference.py and any future
training/evaluation scripts.
"""

import json
from pathlib import Path

import torch

from training.models.efficientnet import AgriAIModel


def load_class_map(classes_path: Path) -> dict:
    """Load the idx->class mapping from disk."""
    with open(classes_path, "r") as f:
        class_to_idx = json.load(f)
    return {v: k for k, v in class_to_idx.items()}


def load_model(
    checkpoint_path: Path,
    num_classes: int,
    device: str = "cpu",
) -> torch.nn.Module:
    """
    Build the AgriAI EfficientNet architecture and load trained weights
    from checkpoint_path onto the given device. Returns the model in
    eval mode, ready for inference.
    """
    model = AgriAIModel(num_classes=num_classes, pretrained=False).to(device)

    checkpoint = torch.load(checkpoint_path, map_location=device)
    model.load_state_dict(checkpoint["model_state_dict"])
    model.eval()

    return model
