# WezTerm Holo Calm Configuration Design

- Date: 2026-04-06
- Status: Drafted for review
- Target environment: Windows + WSL/SSH
- Design direction: Holo Calm with a small Neon HUD accent
- Deliverable in this workspace: `wezterm.lua` at the repository root

## 1. Summary

Build a single `wezterm.lua` configuration that gives WezTerm a polished cyberpunk-inspired look without sacrificing day-to-day usability. The visual target is "high-end holographic glass": dark, calm, readable, slightly futuristic, with abstract glow layers and restrained neon accents.

This configuration is optimized for mixed development and operations work on Windows with WSL and SSH. The result should feel stylish immediately, remain comfortable during long sessions, and avoid effects that interfere with reading logs, code, or remote shell output.

The configuration also includes a practical set of high-frequency key bindings so common terminal actions feel fast and predictable.

The implementation should produce a single self-contained config file in the workspace root. Users can later copy or adapt it into their personal WezTerm config location on Windows if desired.

## 2. Goals

### Visual goals
- Establish a dark "Holo Calm" atmosphere with layered abstract glow backgrounds.
- Use cool cyan/blue as the main accent, with limited magenta/purple highlights.
- Create a subtle glass-like feel through transparency, contrast, padding, and layering.
- Keep active/focused elements noticeably highlighted without making the full UI noisy.
- Support a lightweight sense of motion only if it is stable and non-distracting.

### Usability goals
- Preserve strong text readability for coding, log reading, and remote shell work.
- Keep the tab bar and status area informative but low-noise.
- Make SSH/WSL workflows feel intentional rather than generic.
- Provide practical key bindings for tabs, panes, search, clipboard, zoom, and command palette.
- Keep the config easy to tune by concentrating theme values in a small set of variables.

## 3. Non-goals

- No custom shader pipeline or source-level renderer modification.
- No heavy animation, high-frequency pulsing, or anything that draws attention away from text.
- No dependency on extra helper daemons or fragile external scripts for core behavior.
- No attempt to fully remap every possible key combination.
- No platform-specific tuning outside the primary Windows + WSL/SSH target, except where defaults remain harmless.

## 4. Constraints and assumptions

- The work product is a configuration file, not a patched WezTerm build.
- The configuration should remain useful if dynamic/animated ideas are later removed.
- Planning assumes a recent WezTerm build with support for layered `background` entries, right-status updates, tab formatting, and Windows opacity/material-style appearance options; exact local version can be verified during implementation validation.
- Windows-specific appearance features may vary by WezTerm version and system support; the design should degrade gracefully.
- The configuration should avoid overriding key combinations that commonly belong to terminal applications unless the value is clearly worth it.
- The current workspace has no existing WezTerm config to preserve, so the configuration can be designed from a clean slate.

## 5. Visual system

### 5.1 Palette
- Base background: deep blue-black / indigo-black
- Primary accent: cyan / electric teal
- Secondary accent: controlled magenta-violet
- Text: light neutral with a cool tint
- Muted UI text: desaturated blue-gray
- Warning/success colors: readable first, themed second

### 5.2 Layering model
The appearance is built from a few visual layers:
1. **Base darkness** for legibility and contrast.
2. **Abstract glow layer** to create mood.
3. **Glass-like window treatment** through transparency and spacing.
4. **Focused neon accents** on active UI elements only.

This ordering ensures the design stays readable even if one decorative layer is disabled.

### 5.3 Motion model
Preferred behavior is static by default, with room for only very light motion if it can be implemented natively and safely. If WezTerm configuration APIs do not support a given motion effect in a stable way, the design remains fully valid without it.

## 6. Configuration components

### 6.1 Window and background
Implement a layered `background` composition that favors abstract gradients and glow rather than photographic imagery.

Expected treatment:
- Dark primary background.
- One or more low-opacity glow layers.
- Slight color wash to reinforce the cyan-first palette.
- Sensible `window_padding` to make the terminal content feel framed.
- Moderate transparency / opacity tuning suitable for Windows.

This is the main expression of the theme and should carry most of the visual identity.

### 6.2 Tab bar
The tab bar should feel integrated with the theme but remain secondary to the terminal content.

Expected treatment:
- Low-noise inactive tabs.
- Clear active-tab emphasis.
- Slightly futuristic formatting, but no overcrowding.
- Good distinction between active, inactive, hovered, and new-tab states.

### 6.3 Right status / HUD
Use the right status area as a restrained HUD rather than a dashboard.

Expected content should be limited to high-value signals such as:
- current workspace or domain
- current directory or shortened path
- host indication when relevant
- time

The status line should visually support WSL/SSH use without turning into a dense telemetry strip.

### 6.4 Cursor and selection
Cursor and selection are ideal places for small amounts of cyberpunk flavor because they reinforce interaction instead of competing with content.

Expected treatment:
- cyan-led cursor highlight
- readable selection colors with themed tint
- no overly aggressive blinking strategy

### 6.5 Typography and spacing
Use clear, modern monospace typography with tuning that complements the glass-like design.

Expected treatment:
- sane default font stack
- comfortable line height
- slightly refined cell width or padding only if readability is preserved
- predictable fallback behavior for Unicode / powerline-style glyphs

## 7. Key bindings

The configuration should include a practical, opinionated set of high-frequency bindings. The goal is to reduce friction for mixed local, WSL, and SSH work without fighting common terminal application shortcuts.

### 7.1 Required key binding categories
- new tab
- close tab
- next/previous tab
- direct tab activation for a small fixed range
- split pane horizontally / vertically
- move focus between panes
- resize panes
- zoom or unzoom pane
- copy / paste
- search
- clear scrollback or clear viewport action
- font size increase / decrease / reset
- fullscreen toggle
- command palette / launcher

### 7.2 Binding design principles
- Prefer familiar Windows-friendly patterns where possible.
- Keep the set small enough to remember.
- Avoid large-scale remapping of application-level keys.
- Favor bindings that work naturally in terminal-centric workflows.
- Group related bindings into visually obvious sections in the config for easy editing.
- Default modifier strategy: prefer `CTRL|SHIFT` for global terminal actions, use directional bindings for pane navigation, and keep the scheme Windows-friendly before adding any exotic combinations.

## 8. Config structure

The produced `wezterm.lua` should be structured for readability and tuning.

Recommended sections:
1. imports / `wezterm` handle
2. environment and helper functions
3. theme variables and palette
4. appearance settings
5. font and layout settings
6. tab bar and status formatting
7. key bindings
8. return config

The config should centralize user-tunable values such as opacity, glow intensity, spacing, accent colors, and selected feature toggles.

## 9. Compatibility strategy

### Windows
- Prefer settings that complement the Windows desktop composition model.
- Avoid relying on effects that are known to look muddy with transparency.
- Keep fullscreen and maximized behavior sensible.

### WSL / SSH
- Make remote/local context easier to read through status and domain cues.
- Do not assume a specific shell beyond common terminal expectations.
- Keep clipboard and split-pane actions convenient.

## 10. Implementation priorities

### First priority
- attractive, stable base appearance
- readable palette
- practical key bindings
- lightweight tab/status customization

### Second priority
- small quality-of-life refinements for status content and visual polish
- optional lightweight motion only if native support is straightforward and low-risk

If a visual flourish conflicts with readability or maintainability, readability wins.

## 11. Acceptance criteria

The configuration is successful if all of the following are true:
- launching WezTerm immediately shows a distinct Holo Calm theme
- the background and window treatment feel cyberpunk-inspired but restrained
- code, logs, and remote shell output remain easy to read
- the active tab, cursor, and key interactive states have a tasteful neon accent
- a user working across Windows, WSL, and SSH can use common terminal actions from the included bindings
- the file is organized enough that future tweaks are easy

## 12. Out of scope for this implementation

- shipping multiple alternative themes in the same file
- external theme packaging or plugin distribution
- screenshots, automation, or installation scripts
- source code changes to WezTerm itself


## 13. Revision: Fusion Luxe v2.2

The original Holo Calm direction is revised to a richer "Fusion Luxe" execution for Windows.
This revision keeps the same single-file `wezterm.lua` deliverable but expands the requirements.

### Added visual requirements
- Reduce the "plain stock terminal" feel with a more integrated title/tab treatment.
- Prefer a fused top bar look that better blends the tab strip with the Windows window frame.
- Increase active tab presence with a glass-capsule style and stronger focus contrast.
- Increase active pane presence using a middle-strength focus treatment rather than an aggressive neon border.
- Keep the cyberpunk palette but allow a slightly more decorative look than the original restrained draft.

### Added pane-focus requirements
- Make inactive panes visibly dimmer than the active pane while preserving readability.
- Make split lines more prominent and cyan-led.
- Use magenta as a secondary accent in the overall active-focus system, even if the split line itself remains a single supported color.
- Keep the cursor as a strong focus anchor.

### Added background requirements
- Add a generated animated background asset suitable for WezTerm.
- The animation should be dark, abstract, slow, cyan/magenta-led, and safe for long sessions.
- Prefer a medium-intensity animation profile rather than the quietest or loudest option.

### Added interaction requirements
- Add right-click paste.
- Add `leader = Ctrl+a`.
- Add a small, practical leader-key system for pane/tab/workspace actions.
- When leader is active, surface a visible shortcut-help banner in the available status area.

### Added compatibility requirements
- Prefer Windows-bundled fonts first.
- Avoid hard dependency on JetBrains-family fonts.
- Reduce dependence on Nerd Font-only glyphs for core UI readability.

### Updated acceptance criteria
- The revised config feels noticeably more designed and less plain than the original version.
- The top area reads as more integrated with the window frame.
- The active pane is easier to identify at a glance.
- Right-click paste works in normal terminal contexts.
- A leader-driven shortcut layer exists and advertises itself when active.
- The animated background adds atmosphere without overwhelming terminal content.


## 14. Revision: Ribbon Noir v1

The previous Fusion Luxe direction is further revised to follow `image.png` in the repository root as the primary visual reference.

### Visual reference summary
- Dominant base: near-black / deep plum
- Primary accents: aubergine, wine red, ember orange, warm ivory highlights
- Composition: flowing ribbon-like bands through the center rather than uniform glow fog
- Mood: dark, artistic, premium, less overtly cyberpunk

### Updated palette requirements
- Shift the global palette away from cyan-first styling.
- Use warm dark tones for the majority of UI surfaces.
- Keep any cool accenting minimal, low-saturation, and strictly functional.
- Avoid making the interface feel icy or neon-blue dominant.

### Updated interaction-color requirements
- Cursor may retain a restrained cool accent for clarity.
- Active/focus indicators may use a very small amount of cool contrast, but only where necessary.
- Pane split/focus treatment should no longer read as strongly cyan-led.

### Updated background requirements
- Replace the previous cyan/magenta glow concept with a ribbon-inspired animated background.
- The background should work for both landscape and portrait windows.
- Favor a central flowing structure that survives cropping in either orientation.
- Keep the movement slow and readability-safe.

### Updated UI-surface requirements
- Tab/title treatments should adopt the warm noir palette.
- Leader banner and status bar should harmonize with the warm palette.
- Active pane should still be easier to identify, but by contrast and tone rather than a loud cool glow.

### Updated acceptance criteria
- The config visually reads as derived from `image.png`.
- The config feels darker, richer, and more artistic than the previous draft.
- Cool accents are minimal and subordinate.
- The animated background remains compositionally stable in both wide and tall window shapes.
