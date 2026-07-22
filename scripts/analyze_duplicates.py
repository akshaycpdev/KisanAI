from pathlib import Path
import csv

INPUT_FILE = Path("outputs/duplicate_images.csv")

same_class = 0
cross_class = 0

same_examples = []
cross_examples = []

with open(INPUT_FILE, newline="", encoding="utf-8") as f:
    reader = csv.DictReader(f)

    for row in reader:
        original = Path(row["original"])
        duplicate = Path(row["duplicate"])

        # Expected structure:
        # dataset/raw/Crop/Disease/image.jpg
        orig_crop = original.parts[-3]
        orig_class = original.parts[-2]

        dup_crop = duplicate.parts[-3]
        dup_class = duplicate.parts[-2]

        if orig_crop == dup_crop and orig_class == dup_class:
            same_class += 1
            if len(same_examples) < 10:
                same_examples.append((original, duplicate))
        else:
            cross_class += 1
            if len(cross_examples) < 10:
                cross_examples.append((original, duplicate))

print("=" * 80)
print("DUPLICATE ANALYSIS")
print("=" * 80)

print(f"Same Class Duplicates : {same_class}")
print(f"Cross Class Duplicates: {cross_class}")

print("\nExamples (Cross Class):")

for o, d in cross_examples:
    print("-")
    print(o)
    print(d)