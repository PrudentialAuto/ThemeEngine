#!/usr/bin/env python3
"""
fetch_font.py
Downloads Lexend Light (weight 300) from the Google Fonts API and copies it
into the Android assets directory so Gradle can include it in the APK.

Usage:
    python3 scripts/fetch_font.py [--api-key YOUR_GOOGLE_FONTS_KEY]

If no API key is provided the script falls back to a direct download from
the google/fonts GitHub mirror — no account required.
"""

import argparse
import io
import os
import sys
import urllib.request
import zipfile

DEST_DIR = os.path.join(
    os.path.dirname(__file__), "..", "app", "src", "main", "assets", "fonts"
)
DEST_FILE = os.path.join(DEST_DIR, "LexendLight.ttf")

# ── Source 1: Google Fonts Developer API (requires free API key) ──────────────
GFONTS_API_URL = (
    "https://www.googleapis.com/webfonts/v1/webfonts"
    "?family=Lexend&subset=latin&key={api_key}"
)

# ── Source 2: google/fonts GitHub mirror (no key needed) ─────────────────────
# The static "Light" TTF lives at this path in the repo's zip archive.
GITHUB_ZIP_URL = (
    "https://github.com/google/fonts/archive/refs/heads/main.zip"
)
# Path inside the zip to the Light static TTF
FONT_PATH_IN_ZIP = "fonts-main/ofl/lexend/static/Lexend-Light.ttf"

# ── Source 3: Direct raw URL (most reliable fallback) ────────────────────────
DIRECT_RAW_URL = (
    "https://raw.githubusercontent.com/google/fonts/main/"
    "ofl/lexend/static/Lexend-Light.ttf"
)


def ensure_dest():
    os.makedirs(DEST_DIR, exist_ok=True)


def download_via_api(api_key: str) -> bool:
    """Use the Google Fonts API to locate then download Lexend Light."""
    print(f"[1/2] Querying Google Fonts API for Lexend …")
    url = GFONTS_API_URL.format(api_key=api_key)
    try:
        with urllib.request.urlopen(url, timeout=30) as resp:
            import json
            data = json.loads(resp.read())
        for item in data.get("items", []):
            if item.get("family", "").lower() == "lexend":
                files = item.get("files", {})
                ttf_url = files.get("300") or files.get("regular")
                if ttf_url:
                    print(f"[2/2] Downloading {ttf_url} …")
                    urllib.request.urlretrieve(ttf_url, DEST_FILE)
                    return True
    except Exception as exc:
        print(f"    API attempt failed: {exc}")
    return False


def download_via_direct_raw() -> bool:
    """Pull the TTF directly from the google/fonts GitHub raw URL."""
    print(f"Downloading Lexend-Light.ttf from GitHub raw …")
    try:
        urllib.request.urlretrieve(DIRECT_RAW_URL, DEST_FILE)
        return True
    except Exception as exc:
        print(f"    Direct download failed: {exc}")
    return False


def download_via_zip() -> bool:
    """Download the full google/fonts ZIP and extract just the Light TTF."""
    print("Downloading google/fonts ZIP archive (this may take a minute) …")
    try:
        with urllib.request.urlopen(GITHUB_ZIP_URL, timeout=120) as resp:
            data = resp.read()
        with zipfile.ZipFile(io.BytesIO(data)) as zf:
            if FONT_PATH_IN_ZIP in zf.namelist():
                with zf.open(FONT_PATH_IN_ZIP) as src, open(DEST_FILE, "wb") as dst:
                    dst.write(src.read())
                return True
            else:
                # List available Lexend files to help debug path changes
                matches = [n for n in zf.namelist() if "lexend" in n.lower() and n.endswith(".ttf")]
                print(f"    Expected path not found. Lexend TTFs in archive: {matches}")
    except Exception as exc:
        print(f"    ZIP download failed: {exc}")
    return False


def main():
    parser = argparse.ArgumentParser(description="Fetch Lexend Light for the Samsung font APK")
    parser.add_argument("--api-key", default="", help="Google Fonts API key (optional)")
    args = parser.parse_args()

    ensure_dest()

    if os.path.exists(DEST_FILE):
        size = os.path.getsize(DEST_FILE)
        print(f"Font already present at {DEST_FILE} ({size:,} bytes). Delete it to re-download.")
        return

    # Try sources in order of preference
    success = False
    if args.api_key:
        success = download_via_api(args.api_key)
    if not success:
        success = download_via_direct_raw()
    if not success:
        success = download_via_zip()

    if success:
        size = os.path.getsize(DEST_FILE)
        print(f"\nSuccess! Saved to {DEST_FILE} ({size:,} bytes)")
    else:
        print("\nAll download sources failed.")
        print("Manual fallback:")
        print("  1. Go to https://fonts.google.com/specimen/Lexend")
        print("  2. Click 'Download family'")
        print("  3. Unzip and copy  static/Lexend-Light.ttf  to:")
        print(f"     {DEST_FILE}")
        sys.exit(1)


if __name__ == "__main__":
    main()
