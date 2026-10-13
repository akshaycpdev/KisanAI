import json
import os


class DiseaseKnowledge:

    def __init__(self):

        path = os.path.join(
            os.path.dirname(os.path.abspath(__file__)),
            "knowledge",
            "diseases.json",
        )

        with open(path, "r", encoding="utf-8") as f:
            self.data = json.load(f)

    def get(self, crop, disease):

        # Try both separators used in training data
        for sep in ("/", "___"):
            key = f"{crop}{sep}{disease}"
            if key in self.data:
                return self.data[key]

        return {
            "description": "",
            "symptoms": [],
            "treatment": [],
            "prevention": [],
        }