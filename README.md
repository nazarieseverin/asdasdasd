# Phone (iOS 27 Mock Dialer)

A native SwiftUI mock replica of the iOS 26 / iOS 27 **Phone** app built with Apple's **Liquid Glass** APIs (`glassEffect`, `GlassEffectContainer`, floating `TabView` + detached `Tab(role: .search)`), live **ITU-T Q.23 DTMF** dual-tone synthesis, haptic feedback, and authentic iOS dialer code overlays.

## What's Implemented 1:1
- **Liquid Glass Keypad:**
  - Responsive circular glass keys (`GlassEffectContainer` + `.glassEffect(...interactive())`), immediate touch-down tone & haptic, smooth optical release glow fade, long-press `0` → `+`, `*` → `,`, `#` → `;`, hold-to-accelerate backspace, and live US/international number formatting.
  - **T9 + Number Contact Lookup** above the keypad plus **Add Number** contact creation sheet.
  - Press **Call** on an empty keypad to recall the last dialed number (matching iOS).
- **Dialer Codes:**
  - `*#06#` — Triggers **immediately on typing `#`** (no Call press) to display the **Device Info** sheet (`EID`, `IMEI`, `IMEI2`, `MEID`) with real scannable **Code 128 barcodes**.
  - `*3001#12345#*` + Call — Launches **Field Test Mode** (`Dashboard`, `5G`, `LTE`, `All Metrics` with live-updating `RSRP`, `RSRQ`, `SINR`, `PCI`, `Band`, `TAC`).
  - `*#21#`, `*#67#`, `*#62#`, `*#61#`, `*#43#`, `*#33#`, `*#31#`, `*#30#`, `*#76#`, `*#5005*25371#` + Call — Authentic `"Please wait…"` spinner followed by iOS MMI interrogation dialog.
  - `*#0*#` + Call — Shows iOS's `"Error performing request / Unknown Error"` MMI dialog by default (or an interactive hardware/LCD/touch/sensor diagnostic grid if toggled on in settings).
  - `*#0000#` + Call (or long-press the number display / open via the top-right Calls menu) — Opens **Dialer Configuration** to customize Liquid Glass clarity (`Ultra Clear` ↔ `Tinted`), Unified/Classic layout, mock IMEI/EID/Carrier, or import real iPhone Contacts.
- **Unified & Classic Layouts:**
  - Switch live between **Unified** (`Calls`, `Contacts`, `Keypad`, detached `Search`) and **Classic** (`Favorites`, `Recents`, `Contacts`, `Keypad`, `Voicemail`) from the top-right menu in Calls/Favorites/Recents.
- **1:1 Active Call Screen:**
  - Pressing Call on a normal number launches an in-app Liquid Glass active call screen (`Audio`, `FaceTime`, `Mute`, `Add`, red `End`, `Keypad` with live in-call DTMF) or can optionally hand off via `tel://`.

---

## How to Build the `.ipa` from Windows (No Mac Required)

Because Apple's iOS SDK (`iPhoneOS.sdk`) and Swift toolchain are required to compile and link SwiftUI `.ipa` binaries, the included GitHub Actions workflow builds the `.ipa` on a free GitHub-hosted macOS runner (`macos-26` or `xcode-27`).

1. **Create a GitHub repository** (public repositories get free macOS runner minutes) and push this folder from PowerShell:
   ```powershell
   git init
   git add .
   git commit -m "Initial iOS 27 mock dialer"
   git branch -M main
   git remote add origin https://github.com/<YOUR_USER>/<YOUR_REPO>.git
   git push -u origin main
   ```
2. Open your repository on GitHub → **Actions** tab → wait ~2–4 minutes for **Build Unsigned IPA** to finish.
   - *(Optional)* You can also manually run the workflow via **Run workflow** and choose `xcode-27` instead of `macos-26`.
3. Under **Artifacts** at the bottom of the workflow run, download **`Phone-iOS27-unsigned-ipa`** and unzip `Phone-iOS27-unsigned.ipa`.
4. **Sideload onto your iPhone from Windows:**
   - Use **Sideloadly**, **AltStore / AltServer**, or **SideStore** on Windows to sign `Phone-iOS27-unsigned.ipa` with your Apple ID and install it onto your iPhone.
   - Enable **Developer Mode** (*Settings → Privacy & Security → Developer Mode*) and trust your developer profile (*Settings → General → VPN & Device Management*).
