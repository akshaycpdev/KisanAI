from pathlib import Path
from PIL import Image

import json
from torch.utils.data import Dataset


IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".webp"}


class AgriAIDataset(Dataset):
    """
    Dataset structure:

    dataset/
        train/
            Apple/
                Black_rot/
                Cedar_rust/
            Tomato/
                Healthy/
                Early_blight/
    """

    def __init__(self, root_dir, transform=None):

        self.root_dir = Path(root_dir)
        self.transform = transform

        self.samples = []

        self.class_to_idx = {}
        self.idx_to_class = {}

        class_index = 0

        for crop in sorted(self.root_dir.iterdir()):

            if not crop.is_dir():
                continue

            for disease in sorted(crop.iterdir()):

                if not disease.is_dir():
                    continue

                class_name = f"{crop.name}/{disease.name}"

                self.class_to_idx[class_name] = class_index

                self.idx_to_class[class_index] = {
                    "crop": crop.name,
                    "disease": disease.name
                }

                for image in disease.rglob("*"):

                    if (
                        image.is_file()
                        and image.suffix.lower() in IMAGE_EXTENSIONS
                    ):

                        self.samples.append(
                            (
                                image,
                                class_index
                            )
                        )

                class_index += 1

        print(f"Loaded {len(self.samples)} images")
        print(f"Loaded {len(self.class_to_idx)} classes")

    def __len__(self):
        return len(self.samples)

    def __getitem__(self, index):

        image_path, label = self.samples[index]

        image = Image.open(image_path).convert("RGB")

        if self.transform:
            image = self.transform(image)

        return {
            "image": image,
            "label": label,
            "path": str(image_path)
        }

    def save_class_mapping(self, output_file):

        with open(output_file, "w") as f:

            json.dump(
                self.idx_to_class,
                f,
                indent=4
            )