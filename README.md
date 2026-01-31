# razr_dice

Dice roller for Moto Razr: main screen and **external (cover) display** support.

## Moto Razr external display

The app can run on **both displays at once**: the main (internal) screen shows the full UI (add dice, roll, settings), and the cover (external) screen shows a compact view so sighted friends can see what you roll.

- **Phone open:** Main screen = full UI; cover screen = compact view (last result, Roll, previous rolls). Both stay in sync; rolling on either screen updates both.
- **Phone closed (transition):** If the app transitions to the cover display when you close the phone, you get the same compact view there.

**If nothing appears on the external display:**

1. **Allow the app on the cover (user-controlled):**  
   On Razr, **Settings → External display → App behavior** → enable **Razr Dice** and choose **Auto transition** or **Manual transition**. Without this, the app will not show on the cover even if it supports it.

2. **Dual display:** The app uses Android’s secondary-display (Presentation) support so that when a second display is available (e.g. the Razr cover when the phone is open), the cover view is shown there automatically. No extra setting needed beyond enabling the app on the external display.

3. Rebuild and reinstall after pulling the latest code (cover breakpoint and manifest were updated so the cover display is correctly detected).

## Display mode and testing

Display is classified as **internal** (full UI) or **cover** (compact) using [DisplayModeClassifier](lib/display/display_mode.dart): shortestSide bands (Razr 2025 internal ~360 dp, cover ~409 dp) plus aspect-ratio tie-breaker. No Motorola-specific SDKs.

- **Debug banner**: In debug builds, a small banner at the top shows `Display: internal|cover` and size in dp (e.g. `360×800 dp`). Use it to confirm classification on device or emulator.
- **Simulating cover/internal**: In the Android emulator, resize the window or use a foldable device profile so the logical size changes: ~360×800 (portrait) → internal; ~409×413 → cover. You can also override dimensions in the emulator’s Extended controls if available.
- **Unit tests**: Run classifier tests with `flutter test test/display_mode_test.dart`. Tests cover Razr 2025 internal/cover sizes, ambiguous zone (aspect ratio), and rotation.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
