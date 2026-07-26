import json
import os


class MarketService:

    BASE_DIR = os.path.dirname(os.path.dirname(__file__))
    FILE = os.path.join(BASE_DIR, "data", "market_prices.json")

    @staticmethod
    def get_prices(crop: str, state: str = None):

        with open(MarketService.FILE, encoding="utf-8") as f:
            data = json.load(f)

        records = data["records"]

        filtered = [
            r for r in records
            if crop.lower() in r["commodity"].lower()
        ]

        if state:
            filtered = [
                r for r in filtered
                if state.lower() == r["state"].lower()
            ]

        if not filtered:
            return {
                "message": "No market data found."
            }

        prices = [r["modal_price"] for r in filtered]

        return {
            "commodity": crop,
            "state": state,
            "average_price": round(sum(prices) / len(prices), 2),
            "highest_price": max(prices),
            "lowest_price": min(prices),
            "markets": filtered[:10]
        }