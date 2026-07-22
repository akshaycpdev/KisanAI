import os
import numpy as np
import matplotlib.pyplot as plt

from sklearn.metrics import confusion_matrix, ConfusionMatrixDisplay


def save_confusion_matrix(
    y_true,
    y_pred,
    class_names,
    save_path,
):
    os.makedirs(os.path.dirname(save_path), exist_ok=True)

    cm = confusion_matrix(
        y_true,
        y_pred,
        labels=range(len(class_names)),
    )

    fig, ax = plt.subplots(figsize=(18, 18))

    disp = ConfusionMatrixDisplay(
        confusion_matrix=cm,
        display_labels=class_names,
    )

    disp.plot(
        ax=ax,
        xticks_rotation=90,
        colorbar=False,
    )

    plt.tight_layout()
    plt.savefig(save_path, dpi=300)
    plt.close()

    return cm