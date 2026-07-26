import json
import os


class SchemeService:

    BASE_DIR = os.path.dirname(os.path.dirname(__file__))
    SCHEME_FILE = os.path.join(BASE_DIR, "data", "schemes.json")

    @staticmethod
    def get_all():
        with open(
            SchemeService.SCHEME_FILE,
            "r",
            encoding="utf-8",
        ) as file:
            return json.load(file)

    @staticmethod
    def search(search: str):
        schemes = SchemeService.get_all()

        return [
            scheme
            for scheme in schemes
            if search.lower() in scheme["name"].lower()
            or search.lower() in scheme["description"].lower()
        ]

    @staticmethod
    def recommend(crop: str, state: str):

        schemes = SchemeService.get_all()

        recommendations = []

        for scheme in schemes:

            crop_match = (
                "All" in scheme["crop"] or
                crop.lower() in [c.lower() for c in scheme["crop"]]
            )

            state_match = (
                "All" in scheme["state"] or
                state.lower() in [s.lower() for s in scheme["state"]]
            )

            if crop_match and state_match:
                recommendations.append({
                    "name": scheme["name"],
                    "description": scheme["description"],
                    "benefits": scheme["benefits"],
                    "website": scheme["website"],
                    "reason": f"Recommended for {crop} farmers in {state}."
                })

        return recommendations