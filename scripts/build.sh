#!/usr/bin/env bash
# build.sh — One-shot build script for the Lexend Light Samsung font APK.
#
# Prerequisites:
#   • JDK 17+              (java, javac)
#   • Android SDK          (ANDROID_HOME or ANDROID_SDK_ROOT must be set)
#     – build-tools 34.x   (aapt2, d8, apksigner)
#     – platform android-35
#   • Python 3             (for fetch_font.py)
#
# After running this script you will have:
#   dist/LexendLight-samsung.apk   — ready to sideload

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
DIST_DIR="$PROJECT_ROOT/dist"
BUILD_DIR="$PROJECT_ROOT/build/manual"

# ── 1. Resolve Android SDK paths ─────────────────────────────────────────────
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [[ -z "$SDK" ]]; then
    echo "ERROR: Set ANDROID_HOME or ANDROID_SDK_ROOT to your Android SDK directory."
    exit 1
fi

# Find newest build-tools
BUILD_TOOLS=$(ls -1d "$SDK/build-tools"/3?.* 2>/dev/null | sort -V | tail -1)
if [[ -z "$BUILD_TOOLS" ]]; then
    echo "ERROR: No build-tools found under $SDK/build-tools"
    exit 1
fi
echo "Using build-tools: $BUILD_TOOLS"

AAPT2="$BUILD_TOOLS/aapt2"
APKSIGNER="$BUILD_TOOLS/apksigner"
PLATFORM="$SDK/platforms/android-35"
ANDROID_JAR="$PLATFORM/android.jar"

if [[ ! -f "$ANDROID_JAR" ]]; then
    echo "ERROR: $ANDROID_JAR not found. Install 'Android 15 (API 35)' platform in SDK Manager."
    exit 1
fi

# ── 2. Fetch the font ─────────────────────────────────────────────────────────
echo ""
echo "==> Fetching Lexend Light …"
python3 "$SCRIPT_DIR/fetch_font.py"

FONT_SRC="$PROJECT_ROOT/app/src/main/assets/fonts/LexendLight.ttf"
if [[ ! -f "$FONT_SRC" ]]; then
    echo "ERROR: Font file missing at $FONT_SRC"
    exit 1
fi

# ── 3. Set up build directories ───────────────────────────────────────────────
mkdir -p "$BUILD_DIR"/{compiled_res,gen,apk_contents/assets/fonts}
mkdir -p "$DIST_DIR"

# Copy font into apk staging area
cp "$FONT_SRC" "$BUILD_DIR/apk_contents/assets/fonts/LexendLight.ttf"

# ── 4. Compile resources with aapt2 ──────────────────────────────────────────
echo ""
echo "==> Compiling resources …"
"$AAPT2" compile \
    --dir "$PROJECT_ROOT/app/src/main/res" \
    -o "$BUILD_DIR/compiled_res/"

echo "==> Linking resources …"
"$AAPT2" link \
    --proto-format \
    -o "$BUILD_DIR/linked.apk" \
    -I "$ANDROID_JAR" \
    --manifest "$PROJECT_ROOT/app/src/main/AndroidManifest.xml" \
    --java "$BUILD_DIR/gen" \
    "$BUILD_DIR/compiled_res/"*.flat

# Extract AndroidManifest.xml and resources.arsc from the linked APK
cd "$BUILD_DIR/apk_contents"
unzip -o "$BUILD_DIR/linked.apk" AndroidManifest.xml resources.pb 2>/dev/null || true
# Use binary-format link for the final APK (aapt2 link without --proto-format)
cd "$PROJECT_ROOT"

echo "==> Re-linking to binary APK format …"
"$AAPT2" link \
    -o "$BUILD_DIR/unsigned.apk" \
    -I "$ANDROID_JAR" \
    --manifest "$PROJECT_ROOT/app/src/main/AndroidManifest.xml" \
    --java "$BUILD_DIR/gen" \
    --asset "$PROJECT_ROOT/app/src/main/assets" \
    "$BUILD_DIR/compiled_res/"*.flat

# ── 5. Sign the APK with a debug keystore ────────────────────────────────────
KEYSTORE="$BUILD_DIR/debug.keystore"
if [[ ! -f "$KEYSTORE" ]]; then
    echo ""
    echo "==> Generating debug signing key …"
    keytool -genkeypair \
        -keystore "$KEYSTORE" \
        -alias androiddebugkey \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -storepass android -keypass android \
        -dname "CN=Android Debug,O=Android,C=US" \
        -noprompt
fi

echo ""
echo "==> Signing APK …"
"$APKSIGNER" sign \
    --ks "$KEYSTORE" \
    --ks-pass pass:android \
    --key-pass pass:android \
    --ks-key-alias androiddebugkey \
    --out "$DIST_DIR/LexendLight-samsung.apk" \
    "$BUILD_DIR/unsigned.apk"

echo ""
echo "========================================================"
echo " Build complete!"
echo " APK: $DIST_DIR/LexendLight-samsung.apk"
echo "========================================================"
echo ""
echo "Install instructions — see README.md for full details."
