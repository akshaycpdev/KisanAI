import requests

from config import settings

BASE_URL = "http://api.agromonitoring.com/agro/1.0"


class SatelliteService:

    @staticmethod
    def list_polygons():
        response = requests.get(
            f"{BASE_URL}/polygons",
            params={"appid": settings.AGRO_API_KEY},
            timeout=10,
        )
        response.raise_for_status()
        return response.json()

    @staticmethod
    def create_polygon(name: str, geo_json: dict):
        payload = {
            "name": name,
            "geo_json": {
                "type": "Feature",
                "properties": {},
                "geometry": geo_json,
            },
        }
        response = requests.post(
            f"{BASE_URL}/polygons",
            params={"appid": settings.AGRO_API_KEY, "duplicated": "true"},
            json=payload,
            timeout=10,
        )
        response.raise_for_status()
        return response.json()

    @staticmethod
    def get_imagery(polygon_id: str, start: int, end: int):
        response = requests.get(
            f"{BASE_URL}/image/search",
            params={
                "start": start,
                "end": end,
                "polyid": polygon_id,
                "appid": settings.AGRO_API_KEY,
            },
            timeout=15,
        )

        if response.status_code != 200:
            return {
                "status": "ERROR",
                "status_code": response.status_code,
                "message": response.text,
                "images": [],
            }

        data = response.json()

        images = [
            {
                "date": item.get("dt"),
                "cloud_cover_pct": item.get("cl"),
                "true_color_url": item.get("image", {}).get("truecolor"),
                "false_color_url": item.get("image", {}).get("falsecolor"),
                "ndvi_url": item.get("image", {}).get("ndvi"),
                "stats_url": item.get("stats", {}).get("ndvi"),
            }
            for item in data
        ]

        return {
            "status": "OK",
            "images": images,
        }