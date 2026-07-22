import torch

from training.models.efficientnet import AgriAIModel

device = "cuda" if torch.cuda.is_available() else "cpu"

model = AgriAIModel(
    num_classes=108,
    pretrained=True
).to(device)

dummy = torch.randn(4, 3, 224, 224).to(device)

output = model(dummy)

print("Output Shape:", output.shape)

total_params = sum(p.numel() for p in model.parameters())
trainable_params = sum(
    p.numel() for p in model.parameters() if p.requires_grad
)

print(f"Total Parameters: {total_params:,}")
print(f"Trainable Parameters: {trainable_params:,}")
print(f"Device: {device}")