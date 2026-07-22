import numpy as np
import torch


def compute_class_weights(dataset):
    labels = [sample[1] for sample in dataset.samples]

    counts = np.bincount(labels)

    weights = 1.0 / counts

    weights = weights / weights.sum()

    return torch.tensor(weights, dtype=torch.float32)