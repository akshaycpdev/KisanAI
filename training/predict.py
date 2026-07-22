import argparse
import json

import torch
from PIL import Image

from training.configs.config import TrainingConfig
from training.datasets.transforms import get_val_transforms
from training.models.efficientnet import AgriAIModel


def load_class_names(json_path):
    with open(json_path, "r") as f:
        class_to_idx = json.load(f)

    idx_to_class = {v: k for k, v in class_to_idx.items()}
    return idx_to_class


def main():

    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--image",
        type=str,
        required=True,
        help="Path to image",
    )

    parser.add_argument(
        "--checkpoint",
        type=str,
        default="checkpoints/best_model.pth",
    )

    parser.add_argument(
        "--classes",
        type=str,
        default="outputs/class_to_idx.json",
    )

    args = parser.parse_args()

    config = TrainingConfig()

    device = torch.device(config.device)

    idx_to_class = load_class_names(args.classes)

    model = AgriAIModel(
        num_classes=config.num_classes,
        pretrained=False,
    ).to(device)

    checkpoint = torch.load(
        args.checkpoint,
        map_location=device,
    )

    model.load_state_dict(checkpoint["model_state_dict"])

    model.eval()

    image = Image.open(args.image).convert("RGB")

    transform = get_val_transforms()

    image = transform(image).unsqueeze(0).to(device)

    with torch.no_grad():

        outputs = model(image)

        probabilities = torch.softmax(outputs, dim=1)

        confidence, prediction = torch.max(probabilities, dim=1)

    class_name = idx_to_class[prediction.item()]

    print(f"Prediction : {class_name}")
    print(f"Confidence : {confidence.item()*100:.2f}%")

if __name__ == "__main__":
    main()