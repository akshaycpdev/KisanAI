import requests

# Try multiple Overpass servers
OVERPASS_URLS = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.zgops.org/api/interpreter",
    "https://api.openstreetmap.fr/api/interpreter",
]
HEADERS = {
    "User-Agent": "KisanAI/1.0 (contact: test@example.com)",
    "Content-Type": "application/x-www-form-urlencoded"
}

# Test query for fertilizer shops near Moodabidri, Karnataka
# Using explicit bounding box instead of around() for reliability
query = """
[out:json][timeout:30];
(
  node["shop"]
74.0,12.5,75.5,13.5);
  way["shop"]
74.0,12.5,75.5,13.5);
);
out center tags;
"""

try:
    print("Sending query to Overpass API...")
    response = requests.post(OVERPASS_URL, data={"data": query}, headers=HEADERS, timeout=45)
    print(f"Status: {response.status_code}")
    if response.status_code == 200:
        data = response.json()
        elements = data.get("elements", [])
        print(f"Elements: {len(elements)}")
    elif response.status_code == 406:
        print("ERROR: Rate limited (406). Wait a few minutes and try again.")
    else:
        print(f"Error: {response.text[:200]}")
except Exception as e:
    print(f"Exception: {e}")