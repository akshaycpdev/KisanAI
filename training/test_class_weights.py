from training.datasets.dataset import AgriAIDataset
from training.utils.class_weights import compute_class_weights


def main():
    dataset = AgriAIDataset("dataset/train")

    weights = compute_class_weights(dataset)

    print("Shape:", weights.shape)
    print(weights[:10])


if __name__ == "__main__":
    main()