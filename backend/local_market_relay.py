"""
v2 - uses curl (via subprocess) to talk to Agmarknet, since curl
consistently succeeds where httpx/requests get silently blocked
(likely WAF/bot-protection fingerprinting the HTTP client itself,
not the IP - curl and Python's HTTP libraries present differently
at the network level).

Run from your own PC on a schedule (Task Scheduler) to keep KisanAI's
market prices live.

Usage:
    pip install httpx
    python local_market_relay.py
"""
import json
import subprocess
import sys
import urllib.parse

import httpx

# --- Configuration ---
AGMARKNET_API_KEY = "579b464db66ec23bdd0000018a41e89929014b50748a014dd096cf17"
INGEST_SECRET = "pi8a2xdnekcou0t3r9l17y5vfb6m4qghjzsw"
BACKEND_URL = "https://kisanai-adno.onrender.com"
# ----------------------

AGMARKNET_URL = "https://api.data.gov.in/resource/9ef84268-d588-465a-a308-a864a43d0070"
CROPS = ["Rice", "Wheat", "Onion", "Potato", "Tomato", "Maize", "Sugarcane"]


def fetch_via_curl(crop: str) -> list[dict]:
    """Fetch records for one crop by shelling out to curl (bypasses
    whatever is silently blocking Python's own HTTP clients)."""
    params = {
        "api-key": AGMARKNET_API_KEY,
        "format": "json",
        "limit": 100,
        "filters[commodity]": crop,
    }
    url = f"{AGMARKNET_URL}?{urllib.parse.urlencode(params)}"

    result = subprocess.run(
        ["curl", "-s", "--max-time", "20", url],
        capture_output=True,
        text=True,
    )
    if result.returncode != 0:
        raise RuntimeError(f"curl exited {result.returncode}: {result.stderr.strip()}")

    data = json.loads(result.stdout)
    return data.get("records", [])


def main():
    failures = 0

    with httpx.Client(timeout=20.0) as client:
        for crop in CROPS:
            try:
                records = fetch_via_curl(crop)
            except Exception as e:
                print(f"[{crop}] curl fetch from Agmarknet failed: {type(e).__name__}: {e}")
                failures += 1
                continue

            try:
                push = client.post(
                    f"{BACKEND_URL}/market/ingest",
                    json={"crop": crop, "records": records},
                    headers={"X-Ingest-Secret": INGEST_SECRET},
                )
                if push.status_code == 200:
                    print(f"[{crop}] pushed {len(records)} records -> backend responded 200")
                else:
                    print(f"[{crop}] backend rejected push: HTTP {push.status_code} {push.text[:200]}")
                    failures += 1
            except Exception as e:
                print(f"[{crop}] push to backend failed: {type(e).__name__}: {e}")
                failures += 1

    if failures:
        print(f"\n{failures} crop(s) failed - see above.")
        sys.exit(1)
    print("\nAll crops updated successfully.")


if __name__ == "__main__":
    main()