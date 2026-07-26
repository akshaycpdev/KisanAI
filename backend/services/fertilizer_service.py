import json
import os

class FertilizerService:

    BASE_DIR = os.path.dirname(os.path.dirname(__file__))

    FILE = os.path.join(
        BASE_DIR,
        "data",
        "fertilizers.json"
    )

    @staticmethod
    def recommend(crop, disease, soil):

        with open(
            FertilizerService.FILE,
            encoding="utf-8"
        ) as f:

            fertilizers = json.load(f)

        for item in fertilizers:

            if (
                item["crop"].lower() == crop.lower()
                and item["disease"].lower() == disease.lower()
                and item["soil"].lower() == soil.lower()
            ):
                return item

        return {
            "message": "No fertilizer recommendation found."
        }