# WezTerm Holo Calm Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a single self-contained `wezterm.lua` at the repository root that delivers the approved Holo Calm look and practical Windows + WSL/SSH key bindings.

**Architecture:** Keep everything in one strict-mode WezTerm config file with a centralized theme table, a couple of focused helper functions, one tab-title formatter, one status updater, and a compact key alias layer that preserves WezTerm's default bindings. Validate with official WezTerm CLI commands that force the config to load, then do a short manual GUI smoke check on Windows.

**Tech Stack:** Lua, WezTerm configuration API, WezTerm CLI on Windows, PowerShell for validation commands

---

## File Map

- `wezterm.lua`
  - Single source of truth for palette, appearance, tab formatting, status formatting, and key aliases.
- `docs/superpowers/specs/2026-04-06-wezterm-holo-calm-design.md`
  - Approved design spec; treat as the implementation contract.

## Preconditions

- Target minimum WezTerm version: `20230712-072601-f4abf8fd` or newer.
  - Reason: this covers `background`, `config_builder`, `show-keys`, `update-status`, `ActivateCommandPalette`, and `win32_system_backdrop`.
- Run CLI validation on the Windows machine that actually has `wezterm.exe` installed.
- This workspace is not currently a git repo, so omit commit steps unless the implementation session first initializes or attaches to git.

## Official References

- Config file structure: `https://wezterm.org/config/files.html`
- `wezterm.config_builder()`: `https://wezterm.org/config/lua/wezterm/config_builder.html`
- `background`: `https://wezterm.org/config/lua/config/background.html`
- Window opacity: `https://wezterm.org/config/appearance.html`
- `win32_system_backdrop`: `https://wezterm.org/config/lua/config/win32_system_backdrop.html`
- `format-tab-title`: `https://wezterm.org/config/lua/window-events/format-tab-title.html`
- `update-status`: `https://wezterm.org/config/lua/window-events/update-status.html`
- Default keys: `https://wezterm.org/config/default-keys.html`
- `wezterm show-keys`: `https://wezterm.org/cli/show-keys.html`
- Key binding guide: `https://wezterm.org/config/keys.html`

### Task 1: Scaffold the strict-mode config and theme constants

**Files:**
- Create: `wezterm.lua`
- Reference: `docs/superpowers/specs/2026-04-06-wezterm-holo-calm-design.md`
- Test: `wezterm.exe --config-file .\wezterm.lua show-keys --lua | Out-Null`

- [ ] **Step 1: Create the base config skeleton**

```lua
local wezterm = require 'wezterm'
local act = wezterm.action

local config = wezterm.config_builder and wezterm.config_builder() or {}
if config.set_strict_mode then
  config:set_strict_mode(true)
end

local theme = {
  font_size = 12.5,
  line_height = 1.08,
  cell_width = 1.0,
  window_opacity = 0.90,
  text_background_opacity = 1.0,
  status_interval = 1000,
  tab_max_width = 32,
  padding = { left = 14, right = 14, top = 10, bottom = 8 },
  colors = {
    bg = '#070b14',
    bg_alt = '#0d1322',
    fg = '#d8e7ff',
    muted = '#7a8aa5',
    cyan = '#56d4ff',
    teal = '#5cf2d6',
    violet = '#8f7dff',
    magenta = '#ff6bd6',
    selection = '#21415f',
    cursor = '#7df9ff',
    border = '#20314b',
  },
}
```

- [ ] **Step 2: Add safe baseline settings before any fancy formatting**

```lua
config.check_for_updates = false
config.automatically_reload_config = true
config.use_fancy_tab_bar = false
config.hide_tab_bar_if_only_one_tab = false
config.tab_max_width = theme.tab_max_width
config.status_update_interval = theme.status_interval
config.window_padding = theme.padding
config.enable_scroll_bar = false
```

- [ ] **Step 3: Add a couple of tiny helpers that later tasks will reuse**

```lua
local function basename(path)
  if not path or path == '' then
    return '~'
  end
  return path:gsub('\\', '/'):match('([^/]+)$') or path
end

local function maybe_truncate(text, max_len)
  if #text <= max_len then
    return text
  end
  return text:sub(1, max_len - 1) .. '…'
end
```

- [ ] **Step 4: Run config-load validation**

Run in PowerShell:

```powershell
wezterm.exe --config-file .\wezterm.lua show-keys --lua | Out-Null
```

Expected: exit code `0` and no configuration error output.

### Task 2: Build the Holo Calm appearance layer

**Files:**
- Modify: `wezterm.lua`
- Reference: `docs/superpowers/specs/2026-04-06-wezterm-holo-calm-design.md`
- Test: `wezterm.exe --config-file .\wezterm.lua show-keys --lua | Out-Null`

- [ ] **Step 1: Add font fallback, sizing, and layout settings**

```lua
config.font = wezterm.font_with_fallback {
  'JetBrainsMono Nerd Font',
  'CaskaydiaCove Nerd Font',
  'Cascadia Mono',
  'Consolas',
  'Symbols Nerd Font Mono',
}
config.font_size = theme.font_size
config.line_height = theme.line_height
config.cell_width = theme.cell_width
config.initial_cols = 120
config.initial_rows = 32
config.adjust_window_size_when_changing_font_size = false
```

- [ ] **Step 2: Add the terminal palette, cursor, and selection colors**

```lua
config.colors = {
  foreground = theme.colors.fg,
  background = theme.colors.bg,
  cursor_bg = theme.colors.cursor,
  cursor_border = theme.colors.cursor,
  cursor_fg = theme.colors.bg,
  selection_bg = theme.colors.selection,
  selection_fg = theme.colors.fg,
  scrollbar_thumb = theme.colors.border,
  split = theme.colors.border,
  ansi = {
    '#111826', '#ff6b8b', '#33d17a', '#ffd866',
    '#6aa9ff', '#c678dd', '#56d4ff', '#d8e7ff',
  },
  brights = {
    '#3b4b66', '#ff8aa5', '#4af2a1', '#ffe082',
    '#8ac1ff', '#d9a7ff', '#7df9ff', '#ffffff',
  },
}
```

- [ ] **Step 3: Build the layered background with gradients only**

```lua
config.window_background_opacity = theme.window_opacity
config.text_background_opacity = theme.text_background_opacity
config.win32_system_backdrop = 'Acrylic'
config.background = {
  {
    source = { Color = theme.colors.bg },
    width = '100%',
    height = '100%',
  },
  {
    source = {
      Gradient = {
        colors = { '#0a1020', '#0c1f35', '#102946' },
        orientation = { Radial = { cx = 0.22, cy = 0.18, radius = 0.95 } },
        interpolation = 'Basis',
        blend = 'Rgb',
      },
    },
    opacity = 0.38,
    width = '100%',
    height = '100%',
  },
  {
    source = {
      Gradient = {
        colors = { '#051019', '#0f2444', '#1b1a33' },
        orientation = { Linear = { angle = -35.0 } },
        interpolation = 'Linear',
        blend = 'Rgb',
      },
    },
    opacity = 0.18,
    width = '100%',
    height = '100%',
  },
  {
    source = {
      Gradient = {
        colors = { '#56d4ff', '#7d6bff', '#ff6bd6' },
        orientation = { Radial = { cx = 0.82, cy = 0.08, radius = 0.65 } },
        interpolation = 'Linear',
        blend = 'Rgb',
      },
    },
    opacity = 0.08,
    width = '100%',
    height = '100%',
  },
}
```

- [ ] **Step 4: Add a few visual polish settings that support readability**

```lua
config.bold_brightens_ansi_colors = 'BrightAndBold'
config.inactive_pane_hsb = {
  saturation = 0.92,
  brightness = 0.78,
}
config.command_palette_bg_color = '#0a1120'
config.command_palette_fg_color = theme.colors.fg
```

- [ ] **Step 5: Run config-load validation again**

Run in PowerShell:

```powershell
wezterm.exe --config-file .\wezterm.lua show-keys --lua | Out-Null
```

Expected: exit code `0` and no configuration warning about invalid fields.

- [ ] **Step 6: Run a manual GUI smoke test for the appearance**

Run in PowerShell:

```powershell
wezterm.exe start --always-new-process --config-file .\wezterm.lua -- powershell.exe -NoLogo -Command exit
```

Expected: a window opens without a config error dialog, and the background reads as dark blue/indigo with restrained cyan-magenta glow.

### Task 3: Implement the tab bar and right-status HUD

**Files:**
- Modify: `wezterm.lua`
- Reference: `docs/superpowers/specs/2026-04-06-wezterm-holo-calm-design.md`
- Test: `wezterm.exe --config-file .\wezterm.lua show-keys --lua | Out-Null`

- [ ] **Step 1: Add helper functions for tab labels and status segments**

```lua
local function tab_title(tab)
  local title = tab.tab_title
  if title and #title > 0 then
    return title
  end
  return basename(tab.active_pane.title)
end

local function pane_cwd(pane)
  local cwd = pane:get_current_working_dir()
  if not cwd then
    return '~'
  end
  if type(cwd) == 'userdata' and cwd.file_path then
    return cwd.file_path
  end
  if type(cwd) == 'table' and cwd.file_path then
    return cwd.file_path
  end
  return tostring(cwd)
end

local function status_host_label(pane)
  local domain = pane:get_domain_name() or 'local'
  local tty = pane:get_foreground_process_name() or ''
  if tty:lower():find('ssh') then
    return 'SSH'
  end
  if domain:lower():find('wsl') then
    return 'WSL'
  end
  return domain
end
```

- [ ] **Step 2: Register a restrained `format-tab-title` handler**

```lua
wezterm.on('format-tab-title', function(tab, tabs, panes, cfg, hover, max_width)
  local active_bg = '#10233a'
  local inactive_bg = '#0a1120'
  local hover_bg = '#122844'
  local edge = '#07101c'
  local fg = tab.is_active and theme.colors.cyan or theme.colors.muted
  local bg = tab.is_active and active_bg or (hover and hover_bg or inactive_bg)
  local title = maybe_truncate(tab_title(tab), math.max(max_width - 4, 6))

  return {
    { Background = { Color = edge } },
    { Foreground = { Color = bg } },
    { Text = '' },
    { Background = { Color = bg } },
    { Foreground = { Color = fg } },
    { Text = ' ' .. title .. ' ' },
    { Background = { Color = edge } },
    { Foreground = { Color = bg } },
    { Text = '' },
  }
end)
```

- [ ] **Step 3: Register an `update-status` handler with cwd, domain, and time**

```lua
wezterm.on('update-status', function(window, pane)
  local cwd = maybe_truncate(basename(pane_cwd(pane)), 24)
  local host = status_host_label(pane)
  local time = wezterm.strftime '%H:%M'

  window:set_right_status(wezterm.format {
    { Foreground = { Color = theme.colors.muted } },
    { Text = '  ' },
    { Foreground = { Color = theme.colors.teal } },
    { Text = host },
    { Foreground = { Color = theme.colors.muted } },
    { Text = ' 󰉋 ' },
    { Foreground = { Color = theme.colors.fg } },
    { Text = cwd },
    { Foreground = { Color = theme.colors.muted } },
    { Text = '   ' },
    { Foreground = { Color = theme.colors.cyan } },
    { Text = time .. '  ' },
  })
end)
```

- [ ] **Step 4: Add tab-bar knobs that support the formatter**

```lua
config.use_fancy_tab_bar = false
config.show_new_tab_button_in_tab_bar = false
config.tab_bar_at_bottom = false
```

- [ ] **Step 5: Run config-load validation again**

Run in PowerShell:

```powershell
wezterm.exe --config-file .\wezterm.lua show-keys --lua | Out-Null
```

Expected: exit code `0`.

- [ ] **Step 6: Run a GUI smoke test that exercises the status line**

Run in PowerShell:

```powershell
wezterm.exe start --always-new-process --config-file .\wezterm.lua -- wsl.exe
```

Expected: the right status shows a domain label, a shortened cwd, and the current time; the tab bar shows the capsule-style active tab treatment.

### Task 4: Add practical key bindings without fighting WezTerm defaults

**Files:**
- Modify: `wezterm.lua`
- Reference: `docs/superpowers/specs/2026-04-06-wezterm-holo-calm-design.md`
- Test: `wezterm.exe --config-file .\wezterm.lua show-keys --lua | Select-String 'SplitHorizontal|SplitVertical|ActivateCommandPalette|Search|ClearScrollback'`

- [ ] **Step 1: Keep defaults enabled and document that choice in code structure**

```lua
config.disable_default_key_bindings = false
```

Keep the official defaults for copy/paste, search, command palette, tab switching, pane navigation, pane resize, zoom, font sizing, fullscreen, reload, and direct tab activation. This avoids reimplementing a good baseline and reduces keybinding churn.

- [ ] **Step 2: Add a compact alias layer for the highest-friction actions**

```lua
config.keys = {
  {
    key = 'phys:D',
    mods = 'CTRL|SHIFT',
    action = act.SplitHorizontal { domain = 'CurrentPaneDomain' },
  },
  {
    key = 'phys:D',
    mods = 'CTRL|SHIFT|ALT',
    action = act.SplitVertical { domain = 'CurrentPaneDomain' },
  },
  {
    key = 'Enter',
    mods = 'CTRL|SHIFT',
    action = act.TogglePaneZoomState,
  },
  {
    key = 'phys:K',
    mods = 'CTRL|SHIFT|ALT',
    action = act.Multiple {
      act.ClearScrollback 'ScrollbackAndViewport',
      act.SendKey { key = 'L', mods = 'CTRL' },
    },
  },
  {
    key = 'phys:O',
    mods = 'CTRL|SHIFT',
    action = act.ShowLauncherArgs { flags = 'FUZZY|TABS|WORKSPACES|LAUNCH_MENU_ITEMS' },
  },
}
```

- [ ] **Step 3: Add direct tab activation aliases only if they improve readability of the final file**

If the final `show-keys --lua` output remains clear enough with defaults alone, skip this step to avoid duplicate bindings. Only add explicit `CTRL|SHIFT+1..8/9` entries if you discover a need to make the final config more self-documenting.

- [ ] **Step 4: Validate that the config loads and the alias bindings are present**

Run in PowerShell:

```powershell
wezterm.exe --config-file .\wezterm.lua show-keys --lua |
  Select-String 'SplitHorizontal|SplitVertical|TogglePaneZoomState|ClearScrollback|ShowLauncherArgs'
```

Expected: output lines for the new aliases appear, and there is still no configuration error.

- [ ] **Step 5: Manually verify the workflow bindings in a live window**

Open WezTerm with the config and test these interactions:
- `Ctrl+Shift+D` creates a right split.
- `Ctrl+Shift+Alt+D` creates a bottom split.
- `Ctrl+Shift+Enter` toggles pane zoom.
- `Ctrl+Shift+F` opens search (default retained).
- `Ctrl+Shift+P` opens command palette (default retained).
- `Ctrl+Shift+Alt+K` clears scrollback and redraws the prompt.
- `Ctrl+Tab` and `Ctrl+Shift+Tab` still switch tabs.

Expected: all listed actions work and no common shell shortcuts feel unexpectedly stolen.

### Task 5: Final polish and handoff validation

**Files:**
- Modify: `wezterm.lua`
- Test: `wezterm.exe --config-file .\wezterm.lua show-keys --lua > $null`

- [ ] **Step 1: Trim anything that feels noisy in actual use**

Only make small adjustments to values such as opacity, padding, glow layer opacity, tab width, or status text length. Do not add new features in this step.

- [ ] **Step 2: Run the final CLI validation**

Run in PowerShell:

```powershell
wezterm.exe --config-file .\wezterm.lua show-keys --lua > $null
```

Expected: exit code `0`.

- [ ] **Step 3: Run the final live smoke test**

Run in PowerShell:

```powershell
wezterm.exe start --always-new-process --config-file .\wezterm.lua -- wsl.exe
```

Expected:
- the config loads with no error UI
- the window feels dark, glassy, and restrained rather than loud
- the active tab and cursor have tasteful neon emphasis
- the right status is useful but not dense
- the common key workflows are usable for development and SSH work

- [ ] **Step 4: Leave the deliverable in the repo root and note install guidance in the handoff**

The final handoff should point out that the produced file is `wezterm.lua` in the repo root, and that a Windows user can copy it to `%USERPROFILE%\\.wezterm.lua` or pass it explicitly with `--config-file`.


## Revision Delta: Fusion Luxe v2.2

The original plan has been superseded by the following additional implementation work:

### Task 6: Generate animated background asset

**Files:**
- Create: `assets/backgrounds/fusion-luxe-glow-mid.gif`
- Optional helper if needed: `scripts/` or inline generation command
- Test: file exists and can be referenced from `wezterm.lua`

- [ ] Generate a dark cyan/magenta animated background GIF with slow movement.
- [ ] Keep the animation medium-intensity and readability-safe.
- [ ] Reference the asset from `wezterm.lua` using a config-relative path.

### Task 7: Redesign top frame, fonts, and pane focus

**Files:**
- Modify: `wezterm.lua`

- [ ] Switch font preference to Windows-bundled fonts first.
- [ ] Add integrated/fused top-bar settings where supported.
- [ ] Redesign tab formatting to remove Nerd Font-only dependency.
- [ ] Strengthen active-pane contrast via `inactive_pane_hsb`, `split`, cursor, and tab emphasis.
- [ ] Keep the overall look closer to Fusion Luxe than the original Holo Calm draft.

### Task 8: Add right-click paste and leader system

**Files:**
- Modify: `wezterm.lua`

- [ ] Add right-click paste mouse binding.
- [ ] Add `leader = Ctrl+a`.
- [ ] Add a practical leader binding set for pane/tab/workspace actions.
- [ ] Show an in-window shortcut help banner in the available status area when leader is active.

### Task 9: Re-verify revised deliverable

**Files:**
- Modify: `wezterm.lua` if needed
- Test: static checks here; Windows runtime verification on user machine

- [ ] Re-run static verification for the new frame, background, leader, and mouse sections.
- [ ] Leave clear Windows-side validation commands in the final handoff.


## Revision Delta: Ribbon Noir v1

The previous Fusion Luxe revision is superseded in visual styling by the following focused changes:

### Task 10: Regenerate background asset from image-driven palette

**Files:**
- Create: `assets/backgrounds/ribbon-noir-mid.gif`
- Reference: `image.png`

- [ ] Generate a dark ribbon-style animated GIF based on the colors and composition of `image.png`.
- [ ] Keep the motion slow and centered so the composition survives both landscape and portrait crops.
- [ ] Keep the overall intensity medium and readability-safe.

### Task 11: Re-theme `wezterm.lua` to Ribbon Noir

**Files:**
- Modify: `wezterm.lua`
- Reference: `image.png`

- [ ] Update the palette from cyan-forward to warm noir tones.
- [ ] Keep cool accents minimal and functional only.
- [ ] Re-theme tab, title, status, banner, pane-focus, and cursor treatments to match the new palette.
- [ ] Point the config at the new `ribbon-noir-mid.gif` asset.
- [ ] Preserve leader, right-click paste, pane focus, and integrated-top-bar behavior.

### Task 12: Re-verify revised deliverable

**Files:**
- Modify: `wezterm.lua` if needed

- [ ] Re-run static verification for the new asset path and palette sections.
- [ ] Leave Windows-side runtime validation commands in the final handoff.
