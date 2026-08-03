import torch.nn as nn
from torchvision.models import (
    efficientnet_v2_s,
    EfficientNet_V2_S_Weights,
)


class KISANAIModel(nn.Module):
    def __init__(self, num_classes=108, pretrained=True):
        super().__init__()

        if pretrained:
            weights = EfficientNet_V2_S_Weights.DEFAULT
        else:
            weights = None

        self.model = efficientnet_v2_s(weights=weights)

        in_features = self.model.classifier[1].in_features

        self.model.classifier = nn.Sequential(
            nn.Dropout(p=0.3),
            nn.Linear(in_features, num_classes)
        )

    def forward(self, x):
        return self.model(x)