# Run this as: python extract_classes.py
import torch, json

checkpoint = torch.load("plant_disease_model.pt", map_location="cpu")
classes = checkpoint["classes"]  # list of class names

class_to_idx = {name: idx for idx, name in enumerate(classes)}

with open("class_to_idx.json", "w") as f:
    json.dump(class_to_idx, f, indent=2)

print(f"Saved {len(class_to_idx)} classes to class_to_idx.json")
print(list(class_to_idx.items())[:5])  # preview first 5