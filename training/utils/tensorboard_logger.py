from pathlib import Path
from torch.utils.tensorboard import SummaryWriter


class TensorBoardLogger:

    def __init__(self, log_dir="runs"):

        Path(log_dir).mkdir(
            parents=True,
            exist_ok=True,
        )

        self.writer = SummaryWriter(log_dir)

    def log_epoch(
        self,
        epoch,
        train_metrics,
        val_metrics,
        learning_rate,
    ):

        self.writer.add_scalar(
            "Loss/Train",
            train_metrics["loss"],
            epoch,
        )

        self.writer.add_scalar(
            "Loss/Validation",
            val_metrics["loss"],
            epoch,
        )

        self.writer.add_scalar(
            "Accuracy/Train",
            train_metrics["accuracy"],
            epoch,
        )

        self.writer.add_scalar(
            "Accuracy/Validation",
            val_metrics["accuracy"],
            epoch,
        )

        self.writer.add_scalar(
            "LearningRate",
            learning_rate,
            epoch,
        )

    def close(self):
        self.writer.close()