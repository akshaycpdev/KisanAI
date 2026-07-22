from dataclasses import dataclass
import torch


@dataclass
class TrainingConfig:

    # Dataset
    train_dir = "dataset/train"
    val_dir = "dataset/val"
    test_dir = "dataset/test"

    # Model
    num_classes = 108
    image_size = 224

    # Training
    epochs = 2          # <-- Change this
    batch_size = 32
    learning_rate = 1e-4
    weight_decay = 1e-4

    # DataLoader
    num_workers = 4

    # Device
    device = "cuda" if torch.cuda.is_available() else "cpu"

    # Mixed Precision
    use_amp = True

    # Checkpoints
    checkpoint_dir = "checkpoints"
    best_model_name = "best_model.pth"

    # Early Stopping
    patience = 5

    # Random Seed
    seed = 42