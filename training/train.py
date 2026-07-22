import os
import argparse
import torch
import torch.nn as nn

from torch.optim import AdamW
from torch.optim.lr_scheduler import CosineAnnealingLR
from torch.utils.data import DataLoader
from training.utils.confusion_matrix import save_confusion_matrix
from training.utils.per_class_accuracy import compute_per_class_accuracy
from training.configs.config import TrainingConfig
from training.datasets.dataset import AgriAIDataset
from training.utils.history import HistoryLogger
from training.datasets.transforms import (
    get_train_transforms,
    get_val_transforms,
)
from training.engine.trainer import Trainer
from training.engine.evaluator import Evaluator
from training.models.efficientnet import AgriAIModel
from training.utils.class_weights import compute_class_weights
from training.utils.checkpoint import CheckpointManager
from training.utils.tensorboard_logger import TensorBoardLogger
from training.utils.early_stopping import EarlyStopping
from training.utils.save_class_mapping import save_class_mapping

def main():

    parser = argparse.ArgumentParser()

    parser.add_argument(
        "--resume",
        type=str,
        default=None,
        help="Resume training from checkpoint",
    )

    args = parser.parse_args()

    config = TrainingConfig()

    os.makedirs(config.checkpoint_dir, exist_ok=True)

    print("=" * 60)
    print("Loading datasets...")
    print("=" * 60)

    train_dataset = AgriAIDataset(
        root_dir=config.train_dir,
        transform=get_train_transforms(),
    )


    save_class_mapping(
        train_dataset.class_to_idx,
        "outputs/class_to_idx.json",
    )

    val_dataset = AgriAIDataset(
        root_dir=config.val_dir,
        transform=get_val_transforms(),
    )

    train_loader = DataLoader(
        train_dataset,
        batch_size=config.batch_size,
        shuffle=True,
        num_workers=config.num_workers,
        pin_memory=True,
    )

    val_loader = DataLoader(
        val_dataset,
        batch_size=config.batch_size,
        shuffle=False,
        num_workers=config.num_workers,
        pin_memory=True,
    )

    print("Creating model...")

    model = AgriAIModel(
        num_classes=config.num_classes,
        pretrained=True,
    ).to(config.device)

    print("Computing class weights...")

    class_weights = compute_class_weights(train_dataset).to(config.device)

    criterion = nn.CrossEntropyLoss(
        weight=class_weights,
    )

    optimizer = AdamW(
        model.parameters(),
        lr=config.learning_rate,
        weight_decay=config.weight_decay,
    )

    scheduler = CosineAnnealingLR(
        optimizer,
        T_max=config.epochs,
    )

    trainer = Trainer(
        model=model,
        optimizer=optimizer,
        criterion=criterion,
        device=config.device,
        scheduler=scheduler,
        use_amp=config.use_amp,
    )

    evaluator = Evaluator(
        model=model,
        criterion=criterion,
        device=config.device,
    )

    checkpoint_manager = CheckpointManager(config.checkpoint_dir)

    tb_logger = TensorBoardLogger()
    history_logger = HistoryLogger()
    early_stopping = EarlyStopping(
        patience=5,
        min_delta=0.001,
    )

    start_epoch = 0
    best_accuracy = 0.0

    if args.resume:

        checkpoint = checkpoint_manager.load(
            args.resume,
            model,
            optimizer,
            scheduler,
            trainer.scaler,
        )

        start_epoch = checkpoint["epoch"] + 1
        best_accuracy = checkpoint["best_accuracy"]

        print(f"\n✅ Resuming from epoch {start_epoch}")

    print("=" * 60)
    print("Starting Training")
    print("=" * 60)

    for epoch in range(start_epoch, config.epochs):

        print(f"\nEpoch {epoch + 1}/{config.epochs}")

        train_metrics = trainer.train_one_epoch(train_loader)

        val_metrics = evaluator.evaluate(val_loader)

        print(
            f"Train Loss: {train_metrics['loss']:.4f} | "
            f"Train Acc: {train_metrics['accuracy']:.4f}"
        )

        print(
            f"Val Loss: {val_metrics['loss']:.4f} | "
            f"Val Acc: {val_metrics['accuracy']:.4f}"
        )
        
        early_stopping(val_metrics["accuracy"])

        if early_stopping.early_stop:
            print("\n🛑 Early stopping triggered.")
            break

        tb_logger.log_epoch(
            epoch=epoch + 1,
            train_metrics=train_metrics,
            val_metrics=val_metrics,
            learning_rate=optimizer.param_groups[0]["lr"],
        )

        history_logger.log(
            epoch=epoch + 1,
            train_metrics=train_metrics,
            val_metrics=val_metrics,
            learning_rate=optimizer.param_groups[0]["lr"],
        )
        
        
        checkpoint_manager.save(
            model=model,
            optimizer=optimizer,
            scheduler=scheduler,
            scaler=trainer.scaler,
            epoch=epoch,
            best_accuracy=best_accuracy,
            filename="last_model.pth",
        )

        if val_metrics["accuracy"] > best_accuracy:

            best_accuracy = val_metrics["accuracy"]

            checkpoint_manager.save(
                model=model,
                optimizer=optimizer,
                scheduler=scheduler,
                scaler=trainer.scaler,
                epoch=epoch,
                best_accuracy=best_accuracy,
                filename="best_model.pth",
            )

            print("✅ Best model saved.")

    tb_logger.close()

    print("\nTraining Complete!")
    print(f"Best Validation Accuracy: {best_accuracy:.4f}")


    class_names = list(val_dataset.class_to_idx.keys())

    cm = save_confusion_matrix(
        val_metrics["labels"],
        val_metrics["predictions"],
        class_names,
        f"outputs/confusion_matrix_epoch_{epoch+1}.png",
    )

    df = compute_per_class_accuracy(
        cm,
        class_names,
    )

    df.to_csv(
        f"outputs/per_class_accuracy_epoch_{epoch+1}.csv",
        index=False,
    )
if __name__ == "__main__":
    main()