from datasets.dataset import AgriAIDataset

dataset = AgriAIDataset(
    root_dir="dataset/train"
)

dataset.save_class_mapping(
    "models/class_mapping.json"
)

print(len(dataset))

print(dataset.class_to_idx)