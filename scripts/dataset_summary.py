from pathlib import Path

DATASET_PATH = Path("dataset/raw")

IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}

total_crops = 0
total_classes = 0
total_images = 0

print("=" * 90)
print("AGRIAI DATASET SUMMARY")
print("=" * 90)

for crop in sorted(DATASET_PATH.iterdir()):
    if not crop.is_dir():
        continue

    total_crops += 1
    print(f"\n🌱 Crop: {crop.name}")

    crop_total = 0
    class_total = 0

    for disease in sorted(crop.iterdir()):
        if not disease.is_dir():
            continue

        class_total += 1
        total_classes += 1

        image_count = sum(
            1
            for file in disease.rglob("*")
            if file.suffix.lower() in IMAGE_EXTENSIONS
        )

        crop_total += image_count
        total_images += image_count

        print(f"   ├── {disease.name:<35} {image_count:>6} images")

    print(f"   Classes : {class_total}")
    print(f"   Images  : {crop_total}")

print("\n" + "=" * 90)
print(f"Total Crops   : {total_crops}")
print(f"Total Classes : {total_classes}")
print(f"Total Images  : {total_images}")
print("=" * 90)