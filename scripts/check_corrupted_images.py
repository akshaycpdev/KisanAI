from pathlib import Path
from PIL import Image
import csv
from tqdm import tqdm

# Dataset location
DATASET_PATH = Path("dataset/raw")

# Supported image extensions
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

# Output file
OUTPUT_FILE = Path("outputs/corrupted_images.csv")
OUTPUT_FILE.parent.mkdir(exist_ok=True)

corrupted_files = []
total_images = 0

print("=" * 80)
print("Checking dataset for corrupted images...")
print("=" * 80)

image_files = [
    f for f in DATASET_PATH.rglob("*")
    if f.is_file() and f.suffix.lower() in IMAGE_EXTENSIONS
]

for image_path in tqdm(image_files):
    total_images += 1

    try:
        if image_path.stat().st_size == 0:
            raise ValueError("Zero-byte file")

        with Image.open(image_path) as img:
            img.verify()

    except Exception as e:
        corrupted_files.append({
            "file": str(image_path),
            "error": str(e)
        })

with open(OUTPUT_FILE, "w", newline="", encoding="utf-8") as csvfile:
    writer = csv.DictWriter(csvfile, fieldnames=["file", "error"])
    writer.writeheader()
    writer.writerows(corrupted_files)

print("\n" + "=" * 80)
print(f"Total Images Checked : {total_images}")
print(f"Corrupted Images     : {len(corrupted_files)}")
print(f"Report Saved To      : {OUTPUT_FILE}")
print("=" * 80)