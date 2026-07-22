from pathlib import Path
import hashlib
import csv
from tqdm import tqdm

DATASET_PATH = Path("dataset/raw")
OUTPUT_FILE = Path("outputs/duplicate_images.csv")

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

hash_map = {}
duplicates = []

print("=" * 80)
print("Searching for duplicate images...")
print("=" * 80)

image_files = [
    f for f in DATASET_PATH.rglob("*")
    if f.is_file() and f.suffix.lower() in IMAGE_EXTENSIONS
]

for image_path in tqdm(image_files):

    hasher = hashlib.md5()

    with open(image_path, "rb") as f:
        while chunk := f.read(8192):
            hasher.update(chunk)

    file_hash = hasher.hexdigest()

    if file_hash in hash_map:
        duplicates.append({
            "original": hash_map[file_hash],
            "duplicate": str(image_path)
        })
    else:
        hash_map[file_hash] = str(image_path)

OUTPUT_FILE.parent.mkdir(exist_ok=True)

with open(OUTPUT_FILE, "w", newline="", encoding="utf-8") as csvfile:
    writer = csv.DictWriter(csvfile,
                            fieldnames=["original", "duplicate"])
    writer.writeheader()
    writer.writerows(duplicates)

print("\n" + "=" * 80)
print(f"Total Images      : {len(image_files)}")
print(f"Duplicate Images  : {len(duplicates)}")
print(f"Report Saved To   : {OUTPUT_FILE}")
print("=" * 80)