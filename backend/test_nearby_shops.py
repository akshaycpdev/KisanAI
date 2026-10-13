import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))

from services.maps_service import MapsService

print("Testing nearby shops for Moodabidri, Karnataka...")
result = MapsService.nearby_shops(13.0688, 74.9936, 5000, "fertilizer")

print(f"Status: {result['status']}")
print(f"Shops found: {len(result.get('shops', []))}")

shops = result.get("shops", [])
for i, shop in enumerate(shops[:5], 1):
    print(f"\nShop {i}:")
    print(f"  Name: {shop.get('name')}")
    print(f"  Category: {shop.get('category')}")
    print(f"  Location: ({shop.get('latitude'):.4f}, {shop.get('longitude'):.4f})")
    print(f"  Address: {shop.get('address', 'N/A')}")

if result.get("error_message"):
    print(f"\nError message: {result['error_message']}")
