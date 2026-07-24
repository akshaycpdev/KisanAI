from PIL import Image

from backend.inference import Predictor

predictor = Predictor()

image = Image.open(
    "dataset/raw/Apple/Black_rot/Black_rot (1).JPG"
)

result = predictor.predict(image)

print(result)