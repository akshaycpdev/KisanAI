import requests

# Try the official Overpass server
OVERPASS_URL = "https://overpass-api.de/api/interpreter"
HEADERS = {
    "User-Agent": "KISANAI/1.0 (test script)",
    "Accept": "application/json"
}

# Test query for fertilizer shops near Moodabidri, Karnataka
query = """
[out:json][timeout:30];
(
  node["shop"]
around:50000,13.0688,74.9936);
  way["shop"]
around:50000,13.0688,74.9936);
);
out center tags;
"""

try:
    response = requests.post(OVERPASS_URL, data={"data": query}, timeout=45)
    print(f"Status Code: {response.status_code}")
    data = response.json()
    elements = data.get("elements", [])
    print(f"Found {len(elements)} elements")
    for i, elem in enumerate(elements[:5]):
        print(f"  {i+1}. {elem.get('tags', {}).get('name', 'Unknown')}")
except Exception as e:
    print(f"Error: {e}")