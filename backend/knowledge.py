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

        key = f"{crop}/{disease}"

        return self.data.get(
            key,
            {
                "description": "",
                "symptoms": [],
                "treatment": [],
                "prevention": [],
            },
        )