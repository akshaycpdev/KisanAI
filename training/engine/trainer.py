import torch
from torch.amp import autocast, GradScaler
from tqdm import tqdm


class Trainer:

    def __init__(
        self,
        model,
        optimizer,
        criterion,
        device,
        scheduler=None,
        use_amp=True,
    ):
        self.model = model
        self.optimizer = optimizer
        self.criterion = criterion
        self.device = device
        self.scheduler = scheduler

        self.scaler = GradScaler(
            device="cuda",
            enabled=use_amp,
        )

    def train_one_epoch(self, loader):

        self.model.train()

        running_loss = 0.0
        correct = 0
        total = 0

        progress = tqdm(loader, desc="Training", leave=False)

        for batch in progress:

            images = batch["image"].to(self.device)
            labels = batch["label"].to(self.device)

            self.optimizer.zero_grad()

            with autocast(
                device_type="cuda",
                enabled=self.device == "cuda",
            ):

                outputs = self.model(images)
                loss = self.criterion(outputs, labels)

            self.scaler.scale(loss).backward()
            self.scaler.step(self.optimizer)
            self.scaler.update()

            running_loss += loss.item()

            predictions = outputs.argmax(dim=1)

            correct += (predictions == labels).sum().item()
            total += labels.size(0)

            progress.set_postfix(
                loss=f"{loss.item():.4f}",
                acc=f"{100 * correct / total:.2f}%"
            )

        if self.scheduler is not None:
            self.scheduler.step()

        return {
            "loss": running_loss / len(loader),
            "accuracy": correct / total,
        }