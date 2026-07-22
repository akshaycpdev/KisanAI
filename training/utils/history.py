import os
import csv


class HistoryLogger:

    def __init__(self, filename="outputs/history.csv"):

        self.filename = filename

        os.makedirs(os.path.dirname(filename), exist_ok=True)

        with open(self.filename, "w", newline="") as f:

            writer = csv.writer(f)

            writer.writerow([
                "epoch",
                "train_loss",
                "train_accuracy",
                "val_loss",
                "val_accuracy",
                "learning_rate",
            ])

    def log(
        self,
        epoch,
        train_metrics,
        val_metrics,
        learning_rate,
    ):

        with open(self.filename, "a", newline="") as f:

            writer = csv.writer(f)

            writer.writerow([
                epoch,
                train_metrics["loss"],
                train_metrics["accuracy"],
                val_metrics["loss"],
                val_metrics["accuracy"],
                learning_rate,
            ])