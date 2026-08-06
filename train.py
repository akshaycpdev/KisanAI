"""
train.py — Train the KISANAI leaf-disease classifier on the new dataset.

This REPLACES the old 108-class multi-crop model (Arecanut, Banana, Chilli,
Coconut, Cotton, Mango, Onion, Papaya, Pomegranate, Rice, Sugarcane, Wheat, ...)
with a model trained on your new PlantVillage-style "kisanai_datasets" folder
(Apple, Blueberry, Cherry, Corn, Grape, Orange, Peach, Pepper, Potato,
Raspberry, Soybean, Squash, Strawberry, Tomato — 38 classes incl. background).

Expected dataset layout (what you already have):

    kisanai_datasets/
        Apple___Apple_scab/
            img1.jpg
            img2.jpg
            ...
        Apple___Black_rot/
            ...
        Tomato___healthy/
            ...
        ...

Each sub-folder name IS the class label — you do NOT need to pre-split
train/val yourself, this script does a stratified split automatically.

USAGE
-----
    python train.py --data_dir "C:\\AgriAI\\kisanai\\kisanai_datasets" --epochs 15

Run `python train.py --help` for all options.

OUTPUT
------
    backend/backend/models/best_model.pth        <- new model weights
    backend/backend/models/class_to_idx.json      <- {class_name: idx} map
    backend/backend/models/training_history.json  <- loss/acc per epoch

These overwrite the old 108-class files, so the backend will automatically
pick up the new leaf-disease model on next restart.
"""

import argparse
import copy
import json
import time
from pathlib import Path

import torch
import torch.nn as nn
from torch.utils.data import DataLoader, Subset
from torchvision import datasets, transforms
from torchvision.models import EfficientNet_V2_S_Weights, efficientnet_v2_s


# --------------------------------------------------------------------------
# Model — same architecture as backend/backend/models/effecientnet.py, but
# num_classes is set dynamically from the dataset instead of hardcoded 108.
# --------------------------------------------------------------------------
class KISANAIModel(nn.Module):
    def __init__(self, num_classes: int, pretrained: bool = True):
        super().__init__()
        weights = EfficientNet_V2_S_Weights.DEFAULT if pretrained else None
        self.model = efficientnet_v2_s(weights=weights)
        in_features = self.model.classifier[1].in_features
        self.model.classifier = nn.Sequential(
            nn.Dropout(p=0.3),
            nn.Linear(in_features, num_classes),
        )

    def forward(self, x):
        return self.model(x)


# --------------------------------------------------------------------------
# Transforms — matches backend/backend/transforms.py
# --------------------------------------------------------------------------
def get_train_transforms(image_size: int):
    return transforms.Compose([
        transforms.Resize((image_size, image_size)),
        transforms.RandomHorizontalFlip(p=0.5),
        transforms.RandomRotation(15),
        transforms.ColorJitter(brightness=0.2, contrast=0.2, saturation=0.2, hue=0.1),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
    ])


def get_val_transforms(image_size: int):
    return transforms.Compose([
        transforms.Resize((image_size, image_size)),
        transforms.ToTensor(),
        transforms.Normalize(mean=[0.485, 0.456, 0.406], std=[0.229, 0.224, 0.225]),
    ])


# --------------------------------------------------------------------------
# Stratified train/val split (keeps class balance in both splits)
# --------------------------------------------------------------------------
def stratified_split(dataset: datasets.ImageFolder, val_fraction: float, seed: int):
    from collections import defaultdict
    import random

    rng = random.Random(seed)
    class_indices = defaultdict(list)
    for idx, (_, label) in enumerate(dataset.samples):
        class_indices[label].append(idx)

    train_idx, val_idx = [], []
    for label, indices in class_indices.items():
        rng.shuffle(indices)
        n_val = max(1, int(len(indices) * val_fraction))
        val_idx.extend(indices[:n_val])
        train_idx.extend(indices[n_val:])

    return train_idx, val_idx


def main():
    parser = argparse.ArgumentParser(description="Train KISANAI leaf-disease classifier")
    parser.add_argument("--data_dir", type=str, required=True,
                         help=r'Path to kisanai_datasets folder, e.g. "C:\AgriAI\kisanai\kisanai_datasets"')
    parser.add_argument("--output_dir", type=str, default="backend/backend/models",
                         help="Where to save best_model.pth / class_to_idx.json")
    parser.add_argument("--epochs", type=int, default=15)
    parser.add_argument("--batch_size", type=int, default=32)
    parser.add_argument("--lr", type=float, default=3e-4)
    parser.add_argument("--image_size", type=int, default=224)
    parser.add_argument("--val_fraction", type=float, default=0.15)
    parser.add_argument("--num_workers", type=int, default=4)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--freeze_backbone_epochs", type=int, default=2,
                         help="Train only the classifier head for this many epochs first, "
                              "then unfreeze the whole network. Set 0 to disable.")
    parser.add_argument("--patience", type=int, default=5,
                         help="Stop early if val accuracy doesn't improve for this many epochs")
    args = parser.parse_args()

    torch.manual_seed(args.seed)

    data_dir = Path(args.data_dir)
    if not data_dir.exists():
        raise FileNotFoundError(f"Dataset folder not found: {data_dir}")

    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
    print(f"[train] device = {device}")

    # ---- Datasets ----
    # ImageFolder needs one transform, so we build it twice (train view / val
    # view) over the same folder and select indices from each.
    base_train_ds = datasets.ImageFolder(str(data_dir), transform=get_train_transforms(args.image_size))
    base_val_ds = datasets.ImageFolder(str(data_dir), transform=get_val_transforms(args.image_size))

    class_to_idx = base_train_ds.class_to_idx
    num_classes = len(class_to_idx)
    print(f"[train] found {num_classes} classes, {len(base_train_ds.samples)} images total")

    train_idx, val_idx = stratified_split(base_train_ds, args.val_fraction, args.seed)
    train_ds = Subset(base_train_ds, train_idx)
    val_ds = Subset(base_val_ds, val_idx)
    print(f"[train] split -> train: {len(train_ds)}  val: {len(val_ds)}")

    train_loader = DataLoader(train_ds, batch_size=args.batch_size, shuffle=True,
                               num_workers=args.num_workers, pin_memory=(device.type == "cuda"))
    val_loader = DataLoader(val_ds, batch_size=args.batch_size, shuffle=False,
                             num_workers=args.num_workers, pin_memory=(device.type == "cuda"))

    # ---- Model ----
    model = KISANAIModel(num_classes=num_classes, pretrained=True).to(device)

    def set_backbone_trainable(trainable: bool):
        for name, param in model.model.named_parameters():
            if not name.startswith("classifier"):
                param.requires_grad = trainable

    if args.freeze_backbone_epochs > 0:
        set_backbone_trainable(False)
        print("[train] backbone frozen for warmup epochs")

    criterion = nn.CrossEntropyLoss()
    optimizer = torch.optim.AdamW(filter(lambda p: p.requires_grad, model.parameters()), lr=args.lr)
    scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=args.epochs)
    scaler = torch.cuda.amp.GradScaler(enabled=(device.type == "cuda"))

    best_acc = 0.0
    best_state = None
    epochs_without_improvement = 0
    history = []

    for epoch in range(1, args.epochs + 1):
        if args.freeze_backbone_epochs > 0 and epoch == args.freeze_backbone_epochs + 1:
            set_backbone_trainable(True)
            optimizer = torch.optim.AdamW(model.parameters(), lr=args.lr / 10)
            scheduler = torch.optim.lr_scheduler.CosineAnnealingLR(
                optimizer, T_max=args.epochs - args.freeze_backbone_epochs
            )
            print("[train] backbone unfrozen, fine-tuning full network")

        # ---- train ----
        model.train()
        running_loss, running_correct, seen = 0.0, 0, 0
        t0 = time.time()

        for images, labels in train_loader:
            images, labels = images.to(device), labels.to(device)
            optimizer.zero_grad()

            with torch.cuda.amp.autocast(enabled=(device.type == "cuda")):
                outputs = model(images)
                loss = criterion(outputs, labels)

            scaler.scale(loss).backward()
            scaler.step(optimizer)
            scaler.update()

            running_loss += loss.item() * images.size(0)
            running_correct += (outputs.argmax(1) == labels).sum().item()
            seen += images.size(0)

        scheduler.step()
        train_loss = running_loss / seen
        train_acc = running_correct / seen

        # ---- validate ----
        model.eval()
        val_loss, val_correct, val_seen = 0.0, 0, 0
        with torch.no_grad():
            for images, labels in val_loader:
                images, labels = images.to(device), labels.to(device)
                outputs = model(images)
                loss = criterion(outputs, labels)
                val_loss += loss.item() * images.size(0)
                val_correct += (outputs.argmax(1) == labels).sum().item()
                val_seen += images.size(0)

        val_loss /= val_seen
        val_acc = val_correct / val_seen
        dt = time.time() - t0

        print(f"[epoch {epoch}/{args.epochs}] "
              f"train_loss={train_loss:.4f} train_acc={train_acc:.4f} "
              f"val_loss={val_loss:.4f} val_acc={val_acc:.4f} ({dt:.1f}s)")

        history.append({
            "epoch": epoch, "train_loss": train_loss, "train_acc": train_acc,
            "val_loss": val_loss, "val_acc": val_acc,
        })

        if val_acc > best_acc:
            best_acc = val_acc
            best_state = copy.deepcopy(model.state_dict())
            epochs_without_improvement = 0
            print(f"  -> new best val_acc={best_acc:.4f}, checkpointing")
        else:
            epochs_without_improvement += 1
            if epochs_without_improvement >= args.patience:
                print(f"[train] no improvement for {args.patience} epochs, stopping early")
                break

    # ---- save outputs (overwrites the old 108-class files) ----
    if best_state is not None:
        model_path = output_dir / "best_model.pth"
        torch.save(best_state, model_path)
        print(f"[train] saved best model ({best_acc:.4f} val acc) -> {model_path}")

    class_map_path = output_dir / "class_to_idx.json"
    with open(class_map_path, "w") as f:
        json.dump(class_to_idx, f, indent=2)
    print(f"[train] saved class map ({num_classes} classes) -> {class_map_path}")

    history_path = output_dir / "training_history.json"
    with open(history_path, "w") as f:
        json.dump(history, f, indent=2)
    print(f"[train] saved training history -> {history_path}")


if __name__ == "__main__":
    main()