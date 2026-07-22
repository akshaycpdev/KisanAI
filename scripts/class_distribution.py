from pathlib import Path
import csv

DATASET_PATH = Path("dataset/raw")
OUTPUT_FILE = Path("outputs/class_distribution.csv")

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

rows = []

print("=" * 90)
print("AGRIAI CLASS DISTRIBUTION")
print("=" * 90)

for crop in sorted(DATASET_PATH.iterdir()):
    if not crop.is_dir():
        continue

    for disease in sorted(crop.iterdir()):
        if not disease.is_dir():
            continue

        image_count = sum(
            1
            for f in disease.rglob("*")
            if f.is_file() and f.suffix.lower() in IMAGE_EXTENSIONS
        )

        rows.append({
            "crop": crop.name,
            "class": disease.name,
            "images": image_count
        })

# Sort by number of images
rows.sort(key=lambda x: x["images"])

OUTPUT_FILE.parent.mkdir(exist_ok=True)

with open(OUTPUT_FILE, "w", newline="", encoding="utf-8") as csvfile:
    writer = csv.DictWriter(
        csvfile,
        fieldnames=["crop", "class", "images"]
    )
    writer.writeheader()
    writer.writerows(rows)

print("\n10 Smallest Classes")
print("-" * 90)

for row in rows[:10]:
    print(f"{row['crop']:<15} {row['class']:<35} {row['images']:>6}")

print("\n10 Largest Classes")
print("-" * 90)

for row in rows[-10:]:
    print(f"{row['crop']:<15} {row['class']:<35} {row['images']:>6}")

low_classes = [r for r in rows if r["images"] < 100]

print("\n" + "=" * 90)
print(f"Total Classes           : {len(rows)}")
print(f"Classes with <100 imgs  : {len(low_classes)}")
print(f"CSV Report              : {OUTPUT_FILE}")
print("=" * 90)