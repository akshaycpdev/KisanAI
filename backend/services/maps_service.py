import requests

from config import settings

GEOCODE_URL = "https://maps.googleapis.com/maps/api/geocode/json"
PLACES_NEARBY_URL = "https://maps.googleapis.com/maps/api/place/nearbysearch/json"


class MapsService:

    @staticmethod
    def geocode(address: str):
        """Convert a free-text address into latitude/longitude."""
        params = {
            "address": address,
            "key": settings.GOOGLE_MAPS_API_KEY,
        }
        response = requests.get(GEOCODE_URL, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()

        if data.get("status") != "OK" or not data.get("results"):
            return {
                "status": data.get("status", "ERROR"),
                "error_message": data.get("error_message"),
                "results": [],
            }

        top_result = data["results"][0]
        location = top_result["geometry"]["location"]

        return {
            "status": "OK",
            "formatted_address": top_result.get("formatted_address"),
            "latitude": location["lat"],
            "longitude": location["lng"],
        }

    @staticmethod
    def nearby_shops(
        latitude: float,
        longitude: float,
        radius_m: int = 5000,
        keyword: str = "fertilizer shop",
    ):
        """Find nearby agri/fertilizer shops around a lat/lng point."""
        params = {
            "location": f"{latitude},{longitude}",
            "radius": radius_m,
            "keyword": keyword,
            "key": settings.GOOGLE_MAPS_API_KEY,
        }
        response = requests.get(PLACES_NEARBY_URL, params=params, timeout=10)
        response.raise_for_status()
        data = response.json()

        if data.get("status") not in ("OK", "ZERO_RESULTS"):
            return {
                "status": data.get("status", "ERROR"),
                "error_message": data.get("error_message"),
                "shops": [],
            }

        shops = [
            {
                "name": place.get("name"),
                "address": place.get("vicinity"),
                "rating": place.get("rating"),
                "latitude": place["geometry"]["location"]["lat"],
                "longitude": place["geometry"]["location"]["lng"],
                "place_id": place.get("place_id"),
                "open_now": place.get("opening_hours", {}).get("open_now"),
            }
            for place in data.get("results", [])
        ]

        return {
            "status": "OK",
            "shops": shops,
        }