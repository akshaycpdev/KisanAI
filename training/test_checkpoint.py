import torch
import torch.nn as nn

from training.utils.checkpoint import CheckpointManager


model = nn.Linear(10, 2)

optimizer = torch.optim.Adam(model.parameters())

manager = CheckpointManager()

manager.save(
    model=model,
    optimizer=optimizer,
    scheduler=None,
    scaler=None,
    epoch=5,
    best_accuracy=0.95,
    filename="test_checkpoint.pth",
)

ckpt = manager.load(
    "checkpoints/test_checkpoint.pth",
    model,
)

print(ckpt["epoch"])
print(ckpt["best_accuracy"])