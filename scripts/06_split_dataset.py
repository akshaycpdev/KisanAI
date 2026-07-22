from pathlib import Path
from sklearn.model_selection import train_test_split
import shutil
import csv

# -----------------------------
# Configuration
# -----------------------------
RAW_DATASET = Path("dataset/raw")
TRAIN_DIR = Path("dataset/train")
VAL_DIR = Path("dataset/val")
TEST_DIR = Path("dataset/test")

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

RANDOM_STATE = 42

# -----------------------------
# Clean old split
# -----------------------------
for folder in [TRAIN_DIR, VAL_DIR, TEST_DIR]:
    if folder.exists():
        shutil.rmtree(folder)
    folder.mkdir(parents=True, exist_ok=True)

report = []

print("=" * 80)
print("Splitting Dataset...")
print("=" * 80)

for crop in sorted(RAW_DATASET.iterdir()):

    if not crop.is_dir():
        continue

    for disease in sorted(crop.iterdir()):

        if not disease.is_dir():
            continue

        images = [
        f
        for f in disease.rglob("*")
        if f.is_file() and f.suffix.lower() in IMAGE_EXTENSIONS
        ]

        if len(images) < 3:
            print(f"Skipping {crop.name}/{disease.name} (Not enough images)")
            continue

        train_imgs, temp_imgs = train_test_split(
            images,
            test_size=0.20,
            random_state=RANDOM_STATE,
            shuffle=True
        )

        val_imgs, test_imgs = train_test_split(
            temp_imgs,
            test_size=0.50,
            random_state=RANDOM_STATE,
            shuffle=True
        )

        destinations = [
            (train_imgs, TRAIN_DIR),
            (val_imgs, VAL_DIR),
            (test_imgs, TEST_DIR),
        ]

        for img_list, base in destinations:

            out_dir = base / crop.name / disease.name
            out_dir.mkdir(parents=True, exist_ok=True)

            for img in img_list:
                shutil.copy2(img, out_dir / img.name)

        report.append({
            "Crop": crop.name,
            "Disease": disease.name,
            "Train": len(train_imgs),
            "Validation": len(val_imgs),
            "Test": len(test_imgs)
        })

print("\nDataset Split Complete!")

report_path = Path("outputs/split_report.csv")

with open(report_path, "w", newline="", encoding="utf-8") as f:
    writer = csv.DictWriter(
        f,
        fieldnames=["Crop", "Disease", "Train", "Validation", "Test"]
    )

    writer.writeheader()
    writer.writerows(report)

print(f"Report saved to: {report_path}")