// ignore_for_file: unused_element

/// UX checklist for the cover (external) display on foldables (e.g. Moto Razr 2025).
///
/// Use this when implementing or reviewing [CoverView] and related UI.
///
/// ## Navigation and hierarchy
/// - [ ] No deep navigation stacks; cover should be a single glanceable screen.
/// - [ ] Avoid modals/dialogs that require multiple taps to dismiss.
/// - [ ] "Open phone to add dice" only when [DisplayMode.cover]; never show on internal.
///
/// ## Touch and readability
/// - [ ] Large tap targets (e.g. min 48 dp); Roll and preset buttons easy to hit.
/// - [ ] Avoid text input on cover; use presets or "open phone" for configuration.
/// - [ ] Last roll result and total in large, high-contrast text.
///
/// ## Content on cover
/// - [ ] Show last roll result + prominent "Roll" button.
/// - [ ] Quick dice presets (e.g. 1d6, 2d6, 1d20) if space allows.
/// - [ ] Show "Open phone to add dice" when selection is empty; "Roll from main screen" when selection exists but user shouldn't configure on cover.
///
/// ## State
/// - [ ] State shared with internal (same [DiceState]); no reset on hinge close/open.
/// - [ ] Laptop/tent mode: cover shows result-only; controls stay on internal.
library;
