"""
train_model.py
---------------
Trains an image classifier on your deduplicated + augmented dataset using
your RTX 4060 (8GB or 16GB VRAM variant, both fine).

Assumes dataset layout:
    dataset/
        train/
            class_a/*.jpg
            class_b/*.jpg
        val/
            class_a/*.jpg
            class_b/*.jpg

If you only have one folder per class (no train/val split yet), run with
--dataset ./dataset --autosplit 0.2 and it will split for you.

Usage:
    python train_model.py --dataset ./dataset --epochs 20 --batch-size 32 --arch resnet18
"""

import argparse
import copy
import random
import shutil
import time
from pathlib import Path

import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader
from torchvision import datasets, models, transforms

DEVICE = torch.device("cuda" if torch.cuda.is_available() else "cpu")

MEAN = [0.485, 0.456, 0.406]
STD = [0.229, 0.224, 0.225]


def maybe_autosplit(dataset_root: Path, val_fraction: float):
    train_dir = dataset_root / "train"
    val_dir = dataset_root / "val"
    if train_dir.exists() and val_dir.exists():
        return train_dir, val_dir

    print(f"No train/val split found — auto-splitting {dataset_root} ({val_fraction:.0%} to val)...")
    class_dirs = [p for p in dataset_root.iterdir() if p.is_dir() and p.name not in ("train", "val")]
    train_dir.mkdir(exist_ok=True)
    val_dir.mkdir(exist_ok=True)

    for class_dir in class_dirs:
        images = list(class_dir.glob("*"))
        random.shuffle(images)
        n_val = max(1, int(len(images) * val_fraction))
        val_imgs, train_imgs = images[:n_val], images[n_val:]

        (train_dir / class_dir.name).mkdir(exist_ok=True)
        (val_dir / class_dir.name).mkdir(exist_ok=True)
        for img in train_imgs:
            shutil.copy(img, train_dir / class_dir.name / img.name)
        for img in val_imgs:
            shutil.copy(img, val_dir / class_dir.name / img.name)

    return train_dir, val_dir


def build_model(arch: str, num_classes: int):
    if arch == "resnet18":
        model = models.resnet18(weights=models.ResNet18_Weights.DEFAULT)
        model.fc = nn.Linear(model.fc.in_features, num_classes)
    elif arch == "efficientnet_b0":
        model = models.efficientnet_b0(weights=models.EfficientNet_B0_Weights.DEFAULT)
        model.classifier[1] = nn.Linear(model.classifier[1].in_features, num_classes)
    else:
        raise ValueError(f"Unsupported arch: {arch}")
    return model


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--dataset", required=True)
    ap.add_argument("--epochs", type=int, default=20)
    ap.add_argument("--batch-size", type=int, default=32)
    ap.add_argument("--lr", type=float, default=1e-4)
    ap.add_argument("--arch", choices=["resnet18", "efficientnet_b0"], default="resnet18")
    ap.add_argument("--autosplit", type=float, default=0.2)
    ap.add_argument("--img-size", type=int, default=224)
    ap.add_argument("--out", default="best_model.pt")
    args = ap.parse_args()

    print(f"Device: {DEVICE}")
    if DEVICE.type == "cuda":
        print(f"GPU: {torch.cuda.get_device_name(0)}")

    dataset_root = Path(args.dataset)
    train_dir, val_dir = maybe_autosplit(dataset_root, args.autosplit)

    train_tfms = transforms.Compose([
        transforms.RandomResizedCrop(args.img_size),
        transforms.RandomHorizontalFlip(),
        transforms.ToTensor(),
        transforms.Normalize(MEAN, STD),
    ])
    val_tfms = transforms.Compose([
        transforms.Resize(int(args.img_size * 1.14)),
        transforms.CenterCrop(args.img_size),
        transforms.ToTensor(),
        transforms.Normalize(MEAN, STD),
    ])

    train_ds = datasets.ImageFolder(train_dir, transform=train_tfms)
    val_ds = datasets.ImageFolder(val_dir, transform=val_tfms)
    class_names = train_ds.classes
    print(f"Classes ({len(class_names)}): {class_names}")
    print(f"Train images: {len(train_ds)} | Val images: {len(val_ds)}")

    # num_workers>0 + pin_memory speeds up host->GPU transfer on Windows/Linux alike
    train_loader = DataLoader(train_ds, batch_size=args.batch_size, shuffle=True,
                               num_workers=4, pin_memory=True)
    val_loader = DataLoader(val_ds, batch_size=args.batch_size, shuffle=False,
                             num_workers=4, pin_memory=True)

    model = build_model(args.arch, len(class_names)).to(DEVICE)
    criterion = nn.CrossEntropyLoss()
    optimizer = optim.AdamW(model.parameters(), lr=args.lr)
    scheduler = optim.lr_scheduler.CosineAnnealingLR(optimizer, T_max=args.epochs)

    # Mixed precision keeps memory use low on 8GB VRAM and speeds up training on Ada Lovelace tensor cores
    scaler = torch.cuda.amp.GradScaler(enabled=DEVICE.type == "cuda")

    best_acc = 0.0
    best_weights = copy.deepcopy(model.state_dict())

    for epoch in range(args.epochs):
        t0 = time.time()
        model.train()
        running_loss, running_correct, total = 0.0, 0, 0

        for imgs, labels in train_loader:
            imgs, labels = imgs.to(DEVICE, non_blocking=True), labels.to(DEVICE, non_blocking=True)
            optimizer.zero_grad(set_to_none=True)

            with torch.cuda.amp.autocast(enabled=DEVICE.type == "cuda"):
                outputs = model(imgs)
                loss = criterion(outputs, labels)

            scaler.scale(loss).backward()
            scaler.step(optimizer)
            scaler.update()

            running_loss += loss.item() * imgs.size(0)
            running_correct += (outputs.argmax(1) == labels).sum().item()
            total += imgs.size(0)

        train_loss = running_loss / total
        train_acc = running_correct / total

        model.eval()
        val_correct, val_total = 0, 0
        with torch.no_grad():
            for imgs, labels in val_loader:
                imgs, labels = imgs.to(DEVICE, non_blocking=True), labels.to(DEVICE, non_blocking=True)
                with torch.cuda.amp.autocast(enabled=DEVICE.type == "cuda"):
                    outputs = model(imgs)
                val_correct += (outputs.argmax(1) == labels).sum().item()
                val_total += imgs.size(0)
        val_acc = val_correct / val_total

        scheduler.step()
        dt = time.time() - t0
        print(f"Epoch {epoch+1}/{args.epochs} | train_loss={train_loss:.4f} "
              f"train_acc={train_acc:.3f} val_acc={val_acc:.3f} | {dt:.1f}s")

        if val_acc > best_acc:
            best_acc = val_acc
            best_weights = copy.deepcopy(model.state_dict())

    model.load_state_dict(best_weights)
    torch.save({"model_state": model.state_dict(), "classes": class_names, "arch": args.arch}, args.out)
    print(f"\nBest val accuracy: {best_acc:.3f}")
    print(f"Saved model to: {args.out}")


if __name__ == "__main__":
    main()