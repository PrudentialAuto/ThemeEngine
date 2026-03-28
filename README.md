# Lexend Light — Samsung Galaxy Font Installer

Installs **Lexend Light** (weight 300) as a system font on a Samsung Galaxy
S25 Ultra (One UI 7) using Samsung's stock font-switching mechanism —
**no root required**.

---

## How it works

Samsung's One UI Settings app (Settings → Display → Font size and style →
Font style) discovers custom fonts by scanning installed APKs for two
`<meta-data>` keys in their `AndroidManifest.xml`:

| Key | Value |
|-----|-------|
| `com.samsung.android.intent.key.START_FONT_TYPE` | `FONT` |
| `com.samsung.android.intent.key.START_FONT_LIST` | `@xml/font_list` |

The `font_list.xml` resource tells the font engine which TTF file to load
from the APK's `assets/fonts/` directory. This is the same mechanism used
by every font in Samsung's official Themes store.

---

## Build

### Option A — Android Studio (recommended)

1. **Download the font:**
   ```bash
   python3 scripts/fetch_font.py
   ```
2. Open the project root in **Android Studio Hedgehog** (or newer).
3. Run **Build → Build APK(s)** for the `:app` module.
4. The APK appears at `app/build/outputs/apk/debug/app-debug.apk`.

### Option B — Command line (Android SDK required)

```bash
# Set SDK path
export ANDROID_HOME=/path/to/your/android-sdk

# Download font + compile + sign in one step
bash scripts/build.sh
# Output: dist/LexendLight-samsung.apk
```

**SDK components required** (install via `sdkmanager`):
- `platforms;android-35`
- `build-tools;34.0.0` (or newer 34/35 build-tools)
- JDK 17+

---

## Install on the S25 Ultra

### Step 1 — Enable sideloading (one-time)

On the phone:
1. **Settings → About phone → Software information** — tap **Build number**
   seven times to enable Developer options.
2. **Settings → Developer options** → enable **USB debugging**.

### Step 2 — Sideload the APK

Connect the phone via USB, then run:

```bash
adb install dist/LexendLight-samsung.apk
```

Accept the "Allow USB debugging" prompt on the phone if asked.

> **Alternative (no computer):** Transfer the APK to the phone via
> Bluetooth, email, or cloud storage, then open it with **My Files** to
> install.  Make sure *Install unknown apps* is allowed for My Files
> (Settings → Apps → My Files → Install unknown apps).

### Step 3 — Apply the font

1. **Settings → Display → Font size and style → Font style**
2. Scroll down — **Lexend Light** appears in the list.
3. Tap it → **Apply**.

The system UI and most Samsung apps will immediately switch to Lexend Light.
Third-party apps use their own font assets and are unaffected.

---

## Project structure

```
.
├── app/
│   └── src/main/
│       ├── AndroidManifest.xml   # Samsung font package metadata
│       ├── assets/fonts/         # LexendLight.ttf (fetched by script)
│       └── res/
│           ├── values/strings.xml
│           └── xml/font_list.xml # Maps TTF → weight/style slots
├── scripts/
│   ├── fetch_font.py             # Downloads Lexend Light from Google Fonts
│   └── build.sh                  # CLI build pipeline (no IDE needed)
├── build.gradle
├── settings.gradle
└── gradle/wrapper/
    └── gradle-wrapper.properties
```

---

## Notes

- **One APK per font** — Samsung's font engine expects one APK per font
  family. This APK provides only the Light (300) weight; all four
  weight/style slots in `font_list.xml` are intentionally mapped to the
  same TTF so there are no missing-glyph fallback artefacts.
- **Uninstalling** — to revert to the default Samsung font, go back to
  Settings → Font style, choose any other font, then uninstall this APK.
- **Tested on:** One UI 7.0 (Galaxy S25 Ultra, Android 15).
  Should also work on One UI 5/6 devices (API 31+).
