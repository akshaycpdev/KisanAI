import pandas as pd
import numpy as np


def compute_per_class_accuracy(
    cm,
    class_names,
):
    accuracy = []

    for i in range(len(class_names)):
        total = cm[i].sum()

        if total == 0:
            acc = 0.0
        else:
            acc = cm[i, i] / total

        accuracy.append(acc)

    df = pd.DataFrame(
        {
            "Class": class_names,
            "Accuracy": accuracy,
        }
    )

    return df.sort_values(
        "Accuracy"
    )