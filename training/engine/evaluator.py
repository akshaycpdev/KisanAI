import torch

from training.engine.metrics import calculate_metrics


class Evaluator:

    def __init__(self, model, criterion, device):
        self.model = model
        self.criterion = criterion
        self.device = device

    @torch.no_grad()
    def evaluate(self, loader):

        self.model.eval()

        running_loss = 0.0

        all_labels = []
        all_predictions = []

        for batch in loader:

            images = batch["image"].to(self.device)
            labels = batch["label"].to(self.device)

            outputs = self.model(images)

            loss = self.criterion(outputs, labels)

            running_loss += loss.item()

            predictions = outputs.argmax(dim=1)

            all_labels.extend(labels.cpu().numpy())
            all_predictions.extend(predictions.cpu().numpy())

        metrics = calculate_metrics(
            all_labels,
            all_predictions,
        )

        metrics["loss"] = running_loss / len(loader)

        # Add these two lines
        metrics["labels"] = all_labels
        metrics["predictions"] = all_predictions

        return metrics