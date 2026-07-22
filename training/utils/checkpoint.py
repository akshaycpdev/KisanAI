from pathlib import Path
import torch


class CheckpointManager:
    def __init__(self, save_dir="checkpoints"):
        self.save_dir = Path(save_dir)
        self.save_dir.mkdir(parents=True, exist_ok=True)

    def save(
        self,
        model,
        optimizer,
        scheduler,
        scaler,
        epoch,
        best_accuracy,
        filename,
    ):
        checkpoint = {
            "epoch": epoch,
            "best_accuracy": best_accuracy,
            "model_state_dict": model.state_dict(),
            "optimizer_state_dict": optimizer.state_dict(),
            "scheduler_state_dict": (
                scheduler.state_dict()
                if scheduler is not None
                else None
            ),
            "scaler_state_dict": (
                scaler.state_dict()
                if scaler is not None
                else None
            ),
        }

        torch.save(
            checkpoint,
            self.save_dir / filename,
        )

    def load(
        self,
        path,
        model,
        optimizer=None,
        scheduler=None,
        scaler=None,
    ):
        checkpoint = torch.load(
            path,
            map_location="cpu",
        )

        model.load_state_dict(
            checkpoint["model_state_dict"]
        )

        if optimizer is not None:
            optimizer.load_state_dict(
                checkpoint["optimizer_state_dict"]
            )

        if (
            scheduler is not None
            and checkpoint["scheduler_state_dict"] is not None
        ):
            scheduler.load_state_dict(
                checkpoint["scheduler_state_dict"]
            )

        if (
            scaler is not None
            and checkpoint["scaler_state_dict"] is not None
        ):
            scaler.load_state_dict(
                checkpoint["scaler_state_dict"]
            )

        return checkpoint