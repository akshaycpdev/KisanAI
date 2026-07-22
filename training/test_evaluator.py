import torch
import torch.nn as nn
from torch.utils.data import DataLoader

from training.datasets.dataset import AgriAIDataset
from training.datasets.transforms import get_val_transforms
from training.models.efficientnet import AgriAIModel
from training.engine.evaluator import Evaluator


def main():

    device = "cuda" if torch.cuda.is_available() else "cpu"

    dataset = AgriAIDataset(
        root_dir="dataset/val",
        transform=get_val_transforms()
    )

    loader = DataLoader(
        dataset,
        batch_size=16,
        shuffle=False,
        num_workers=0
    )

    model = AgriAIModel(
        num_classes=108,
        pretrained=False
    ).to(device)

    criterion = nn.CrossEntropyLoss()

    evaluator = Evaluator(
        model=model,
        criterion=criterion,
        device=device
    )

    metrics = evaluator.evaluate(loader)

    print(metrics)


if __name__ == "__main__":
    main()