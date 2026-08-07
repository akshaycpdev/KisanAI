import torch
from PIL import Image
from torchvision import models, transforms

device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

# Load checkpoint
checkpoint = torch.load("plant_disease_model.pt", map_location=device)

classes = checkpoint["classes"]
arch = checkpoint["arch"]

if arch == "efficientnet_b0":
    model = models.efficientnet_b0(weights=None)
    model.classifier[1] = torch.nn.Linear(
        model.classifier[1].in_features,
        len(classes)
    )
else:
    model = models.resnet18(weights=None)
    model.fc = torch.nn.Linear(
        model.fc.in_features,
        len(classes)
    )

model.load_state_dict(checkpoint["model_state"])
model.to(device)
model.eval()

transform = transforms.Compose([
    transforms.Resize(256),
    transforms.CenterCrop(224),
    transforms.ToTensor(),
    transforms.Normalize(
        [0.485,0.456,0.406],
        [0.229,0.224,0.225]
    )
])

image_path = r"C:\Users\chout\Downloads\images_4.jpg"
image = Image.open(image_path).convert("RGB")
image = transform(image).unsqueeze(0).to(device)

with torch.no_grad():
    output = model(image)
    probs = torch.softmax(output, dim=1)

confidence, pred = torch.max(probs, 1)

print("Prediction:", classes[pred.item()])
print("Confidence:", confidence.item()*100)