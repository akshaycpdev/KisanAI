import torch.nn as nn
from torchvision import models


class KISANAIModel(nn.Module):
    def __init__(self, num_classes: int, pretrained: bool = False):
        super().__init__()
        weights = models.EfficientNet_B0_Weights.DEFAULT if pretrained else None
        base = models.efficientnet_b0(weights=weights)
        base.classifier[1] = nn.Linear(base.classifier[1].in_features, num_classes)
        # Copy layers directly so state_dict keys match the checkpoint
        self.features = base.features
        self.avgpool = base.avgpool
        self.classifier = base.classifier

    def forward(self, x):
        x = self.features(x)
        x = self.avgpool(x)
        x = x.flatten(1)
        return self.classifier(x)