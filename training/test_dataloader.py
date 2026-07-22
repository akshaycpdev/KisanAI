from torch.utils.data import DataLoader

from training.datasets.dataset import AgriAIDataset
from training.datasets.transforms import get_train_transforms


def main():

    dataset = AgriAIDataset(
        root_dir="dataset/train",
        transform=get_train_transforms()
    )

    loader = DataLoader(
        dataset,
        batch_size=32,
        shuffle=True,
        num_workers=4,
        pin_memory=True,
    )

    batch = next(iter(loader))

    print(batch["image"].shape)
    print(batch["label"].shape)
    print(batch["path"][0])


if __name__ == "__main__":
    main()