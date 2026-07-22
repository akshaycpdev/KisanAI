import os
import json


def save_class_mapping(class_to_idx, output_path):
    """
    Save class_to_idx mapping as JSON.
    """

    os.makedirs(os.path.dirname(output_path), exist_ok=True)

    with open(output_path, "w") as f:
        json.dump(class_to_idx, f, indent=4)

    print(f"✅ Saved class mapping to {output_path}")