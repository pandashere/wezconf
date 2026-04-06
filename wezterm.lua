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
  window_opacity = 0.86,
  text_background_opacity = 1.0,
  status_interval = 250,
  tab_max_width = 30,
  leader_timeout = 1200,
  padding = { left = 10, right = '0.9cell', top = 7, bottom = 7 },
  colors = {
    bg = '#0d1117',
    bg_alt = '#010409',
    bg_glass = '#11161d',
    bg_panel = '#161b22',
    fg = '#c9d1d9',
    fg_active = '#f0f6fc',
    muted = '#8b949e',
    border = '#30363d',
    border_soft = '#21262d',
    hover = '#1f242d',
    focus_cool = '#9aa7b3',
    cursor = '#b8c4cf',
    split = '#4f5965',
    split_dim = '#30363d',
    selection = '#2d333b',
    titlebar = '#0d1117',
    titlebar_active = '#11161d',
    titlebar_inactive = '#0d1117',
    titlebar_border = '#30363d',
    titlebar_hover = '#1f242d',
    tab_active_bg = '#1b2028',
    tab_inactive_bg = '#11161d',
    tab_hover_bg = '#20262d',
    banner_bg = '#11161d',
    banner_fill = '#1b2028',
    ribbon_plum = '#552a54',
    ribbon_wine = '#60181b',
    ribbon_ember = '#93291a',
    ribbon_warm = '#a0595f',
    ribbon_ivory = '#e6deea',
    ribbon_amber = '#cf8f61',
  },
}

local config_dir = wezterm.config_dir or '.'
local background_gif = config_dir .. '/assets/backgrounds/ribbon-noir-mid.gif'
local background_static = config_dir .. '/assets/backgrounds/starry-noir-a-masked.png'

local function file_exists(path)
  local file = io.open(path, 'rb')
  if file then
    file:close()
    return true
  end
  return false
end

local function basename(path)
  if not path or path == '' then
    return '~'
  end

  return path:gsub('\\', '/'):match('([^/]+)$') or path
end

local function maybe_truncate(text, max_len)
  text = text or ''
  if max_len <= 0 then
    return ''
  end

  if wezterm.column_width and wezterm.truncate_right then
    if wezterm.column_width(text) <= max_len then
      return text
    end
    if max_len <= 1 then
      return '…'
    end
    return wezterm.truncate_right(text, max_len - 1) .. '…'
  end

  if #text <= max_len then
    return text
  end
  if max_len <= 1 then
    return '…'
  end
  return text:sub(1, max_len - 1) .. '…'
end

local function tab_title(tab)
  local title = tab.tab_title
  if title and #title > 0 then
    return title
  end
  return basename(tab.active_pane.title)
end

local function normalize_cwd(value)
  if not value then
    return nil
  end

  if (type(value) == 'userdata' or type(value) == 'table') and value.file_path then
    return value.file_path
  end

  local text = tostring(value)
  if text:match('^file://') then
    text = text:gsub('^file://[^/]*', '')
  end
  if text:match('^/[A-Za-z]:/') then
    text = text:sub(2)
  end
  return text
end

local function pane_cwd(pane)
  local from_pane = normalize_cwd(pane:get_current_working_dir())

  local proc_info = nil
  if pane.get_foreground_process_info then
    local ok, info = pcall(function()
      return pane:get_foreground_process_info()
    end)
    if ok then
      proc_info = info
    end
  end
  local from_proc = proc_info and normalize_cwd(proc_info.cwd) or nil

  if from_proc and from_proc ~= '' then
    if (not from_pane) or from_pane == '' or from_pane:find('^C:/Users', 1, true) then
      return from_proc
    end
  end

  if from_pane and from_pane ~= '' then
    return from_pane
  end
  if from_proc and from_proc ~= '' then
    return from_proc
  end
  return '~'
end

local function status_host_label(pane)
  local domain = pane:get_domain_name() or 'local'
  local tty = basename(pane:get_foreground_process_name() or ''):lower()
  if tty:find('ssh') then
    return 'SSH'
  end
  if domain:lower():find('wsl') then
    return 'WSL'
  end
  if domain == 'local' then
    return 'LOCAL'
  end
  return domain:upper()
end

local function push_segment(elements, bg, fg, text)
  table.insert(elements, { Background = { Color = bg } })
  table.insert(elements, { Foreground = { Color = fg } })
  table.insert(elements, { Text = text })
end

local function build_banner(label, accent, message)
  local elements = {}
  push_segment(elements, theme.colors.banner_bg, accent, '  ' .. label .. '  ')
  push_segment(elements, theme.colors.banner_fill, theme.colors.fg, ' ' .. message .. ' ')
  return wezterm.format(elements)
end

local function window_layout_mode(window)
  local ok, dims = pcall(function()
    return window:get_dimensions()
  end)
  if not ok or not dims then
    return 'wide'
  end

  local width = dims.pixel_width or 0
  local height = dims.pixel_height or 0
  if height > 0 and width > 0 and height > width then
    return 'tall'
  end
  if width > 0 and width < 1040 then
    return 'compact'
  end
  return 'wide'
end

local mux = wezterm.mux

local function preferred_backdrop()
  if not (wezterm.target_triple and wezterm.target_triple:find('windows')) then
    return nil
  end

  if wezterm.run_child_process then
    local ok, success, stdout = pcall(function()
      local success, stdout, _stderr = wezterm.run_child_process { 'cmd.exe', '/c', 'ver' }
      return success, stdout
    end)
    if ok and success and stdout then
      local _major, _minor, build = stdout:match('Version%s+(%d+)%.(%d+)%.(%d+)')
      build = tonumber(build)
      if build and build >= 22621 then
        return 'Tabbed'
      end
    end
  end

  return 'Acrylic'
end

local function collect_launch_menu()
  local menu = {}
  local is_windows = wezterm.target_triple and wezterm.target_triple:find('windows')
  if is_windows then
    table.insert(menu, { label = 'PowerShell', args = { 'pwsh.exe', '-NoLogo' } })
    table.insert(menu, { label = 'Windows PowerShell', args = { 'powershell.exe', '-NoLogo' } })
    table.insert(menu, { label = 'Command Prompt', args = { 'cmd.exe' } })
  else
    table.insert(menu, { label = 'Bash', args = { 'bash', '-l' } })
  end
  return menu
end

local function get_wsl_domain_names()
  local names = {}
  for _, dom in ipairs(config.wsl_domains or {}) do
    local name = dom.name or dom.distribution or dom.label
    if name and name ~= '' then
      table.insert(names, name)
    end
  end
  table.sort(names)
  return names
end

local function get_ssh_domain_names()
  local names = {}
  if wezterm.enumerate_ssh_hosts then
    local ok, hosts = pcall(wezterm.enumerate_ssh_hosts)
    if ok and hosts then
      for _, host in ipairs(hosts) do
        table.insert(names, host)
      end
    end
  else
    for _, dom in ipairs(config.ssh_domains or {}) do
      if dom.name and dom.name ~= '' then
        table.insert(names, dom.name)
      end
    end
  end
  table.sort(names)
  return names
end

local function find_launch_menu_item(id)
  for _, item in ipairs(config.launch_menu or {}) do
    local label = item.label or table.concat(item.args or {}, ' ')
    local item_id = 'local:' .. label
    if item_id == id then
      return item
    end
  end
end

local function build_choice_action(id, mode)
  if not id then
    return nil
  end

  if id:find('^ssh:') then
    local name = id:gsub('^ssh:', '')
    if mode == 'pane' then
      return {
        kind = 'pane',
        split = {
          direction = 'Right',
          domain = { DomainName = name },
        },
      }
    end
    return {
      kind = 'tab',
      action = act.SpawnCommandInNewTab {
        domain = { DomainName = name },
      },
    }
  elseif id:find('^wsl:') then
    local name = id:gsub('^wsl:', '')
    if mode == 'pane' then
      return {
        kind = 'pane',
        split = {
          direction = 'Right',
          domain = { DomainName = name },
        },
      }
    end
    return {
      kind = 'tab',
      action = act.SpawnCommandInNewTab {
        domain = { DomainName = name },
      },
    }
  elseif id:find('^local:') then
    local item = find_launch_menu_item(id)
    if item then
      if mode == 'pane' then
        return {
          kind = 'pane',
          split = {
            direction = 'Right',
            args = item.args,
          },
        }
      end
      return {
        kind = 'tab',
        action = act.SpawnCommandInNewTab {
          args = item.args,
        },
      }
    end
  end
  return nil
end

local function perform_choice(window, pane, id, mode)
  local choice = build_choice_action(id, mode)
  if not choice then
    return
  end

  if choice.kind == 'pane' then
    pane:split(choice.split)
    return
  end

  window:perform_action(choice.action, pane)
  if mode == 'replace' then
    window:perform_action(act.CloseCurrentPane { confirm = false }, pane)
  end
end

local function build_launch_choices()
  local choices = {}

  for _, host in ipairs(get_ssh_domain_names()) do
    table.insert(choices, {
      id = 'ssh:' .. host,
      label = wezterm.format {
        { Foreground = { Color = theme.colors.ribbon_warm } },
        { Text = 'SSH  ' },
        { Foreground = { Color = theme.colors.fg } },
        { Text = host },
      },
    })
  end

  for _, name in ipairs(get_wsl_domain_names()) do
    table.insert(choices, {
      id = 'wsl:' .. name,
      label = wezterm.format {
        { Foreground = { Color = theme.colors.ribbon_plum } },
        { Text = 'WSL  ' },
        { Foreground = { Color = theme.colors.fg } },
        { Text = name },
      },
    })
  end

  for _, item in ipairs(config.launch_menu or {}) do
    local label = item.label or table.concat(item.args or {}, ' ')
    table.insert(choices, {
      id = 'local:' .. label,
      label = wezterm.format {
        { Foreground = { Color = theme.colors.focus_cool } },
        { Text = 'LOCAL  ' },
        { Foreground = { Color = theme.colors.fg } },
        { Text = label },
      },
    })
  end

  return choices
end

local function open_domain_selector(window, pane, mode)
  window:perform_action(
    act.InputSelector {
      title = mode == 'pane' and 'Open pane in SSH / WSL / Local shell' or 'Open tab in SSH / WSL / Local shell',
      description = 'SSH first, then WSL, then local shells. Enter = open, Esc = cancel, / = filter',
      fuzzy = true,
      choices = build_launch_choices(),
      action = wezterm.action_callback(function(inner_window, inner_pane, id, label)
        perform_choice(inner_window, inner_pane, id, mode)
      end),
    },
    pane
  )
end

local function open_help_selector(window, pane)
  window:perform_action(
    act.InputSelector {
      title = 'Leader shortcuts',
      description = 'Grouped reference. Esc to close.',
      fuzzy = false,
      choices = {
        { id = 'noop', label = 'Pane  ·  h/j/k/l move   v split→   s split↓   z zoom   x close-pane' },
        { id = 'noop', label = 'Tabs  ·  c new-tab   [ ] cycle   Ctrl+Shift+W close-tab' },
        { id = 'noop', label = 'Tools ·  o launcher   p shell-in-pane   r resize   Right click paste' },
        { id = 'noop', label = 'UI    ·  + left new current domain   + right open SSH/WSL/local selector' },
      },
      action = wezterm.action_callback(function() end),
    },
    pane
  )
end

local function build_right_status(window, pane)
  local layout = window_layout_mode(window)
  local cwd = pane_cwd(pane)
  local cwd_limit = layout == 'wide' and 34 or 20
  local cwd_display = maybe_truncate(cwd, cwd_limit)
  local host = status_host_label(pane)
  local time = wezterm.strftime('%H:%M')

  if layout == 'tall' then
    return wezterm.format {
      { Foreground = { Color = theme.colors.ribbon_warm } },
      { Text = host },
      { Foreground = { Color = theme.colors.muted } },
      { Text = '  |  ' },
      { Foreground = { Color = theme.colors.focus_cool } },
      { Text = time .. '  ' },
    }
  end

  return wezterm.format {
    { Foreground = { Color = theme.colors.ribbon_warm } },
    { Text = host },
    { Foreground = { Color = theme.colors.muted } },
    { Text = '  |  ' },
    { Foreground = { Color = theme.colors.fg } },
    { Text = cwd_display },
    { Foreground = { Color = theme.colors.muted } },
    { Text = '  |  ' },
    { Foreground = { Color = theme.colors.focus_cool } },
    { Text = time .. '  ' },
  }
end

config.check_for_updates = false
config.automatically_reload_config = true
config.use_fancy_tab_bar = false
config.show_new_tab_button_in_tab_bar = true
config.switch_to_last_active_tab_when_closing_tab = true
config.tab_bar_at_bottom = false
config.hide_tab_bar_if_only_one_tab = false
config.enable_tab_bar = true
config.tab_max_width = theme.tab_max_width
config.status_update_interval = theme.status_interval
config.enable_scroll_bar = true
config.min_scroll_bar_height = '2cell'
config.mouse_wheel_scrolls_tabs = false
config.scrollback_lines = 8000
config.animation_fps = 30
config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 650
config.window_padding = theme.padding
config.window_background_opacity = theme.window_opacity
config.text_background_opacity = theme.text_background_opacity
if wezterm.target_triple and wezterm.target_triple:find('windows') then
  config.window_background_opacity = 0.0
  config.win32_system_backdrop = preferred_backdrop() or 'Acrylic'
  config.win32_acrylic_accent_color = '#22161d'
else
  config.window_background_opacity = theme.window_opacity
end
config.disable_default_key_bindings = false
config.disable_default_mouse_bindings = false
config.leader = {
  key = 'a',
  mods = 'CTRL',
  timeout_milliseconds = theme.leader_timeout,
}

if wezterm.default_ssh_domains then
  config.ssh_domains = wezterm.default_ssh_domains()
end
if wezterm.default_wsl_domains then
  config.wsl_domains = wezterm.default_wsl_domains()
end
config.launch_menu = collect_launch_menu()

config.font = wezterm.font_with_fallback {
  'Cascadia Mono',
  'Consolas',
  'Segoe UI Mono',
  'Lucida Console',
}
config.font_size = theme.font_size
config.line_height = theme.line_height
config.cell_width = theme.cell_width
config.initial_cols = 120
config.initial_rows = 32
config.adjust_window_size_when_changing_font_size = false

if wezterm.target_triple and wezterm.target_triple:find('windows') then
  config.window_decorations = 'INTEGRATED_BUTTONS|RESIZE'
  config.integrated_title_button_style = 'Windows'
  config.integrated_title_button_alignment = 'Right'
  config.integrated_title_buttons = { 'Hide', 'Maximize', 'Close' }
  config.integrated_title_button_color = 'Auto'
else
  config.window_decorations = 'RESIZE'
end

config.window_frame = {
  font = wezterm.font_with_fallback {
    'Segoe UI Semibold',
    'Segoe UI',
    'Cascadia Mono',
    'Consolas',
  },
  font_size = 10.5,
  active_titlebar_bg = theme.colors.titlebar_active,
  inactive_titlebar_bg = theme.colors.titlebar_inactive,
  active_titlebar_fg = theme.colors.fg_active,
  inactive_titlebar_fg = theme.colors.muted,
  active_titlebar_border_bottom = theme.colors.titlebar_border,
  inactive_titlebar_border_bottom = theme.colors.titlebar_border,
  button_fg = theme.colors.muted,
  button_bg = theme.colors.titlebar,
  button_hover_fg = theme.colors.fg_active,
  button_hover_bg = theme.colors.titlebar_hover,
  border_top_height = '0.08cell',
  border_top_color = theme.colors.border_soft,
  border_bottom_height = '0.05cell',
  border_bottom_color = theme.colors.border,
}

config.colors = {
  foreground = theme.colors.fg,
  background = theme.colors.bg,
  cursor_bg = theme.colors.cursor,
  cursor_border = theme.colors.cursor,
  cursor_fg = theme.colors.bg,
  compose_cursor = theme.colors.focus_cool,
  selection_bg = theme.colors.selection,
  selection_fg = theme.colors.fg_active,
  scrollbar_thumb = '#565c66',
  split = theme.colors.split,
  ansi = {
    '#0d1117', '#a16a6e', '#8b6f62', '#c9a26d',
    '#6e7681', '#8a6a95', '#9aa7b3', '#c9d1d9',
  },
  brights = {
    '#30363d', '#c08a8e', '#ab8a78', '#e0bf92',
    '#8b949e', '#a98ab2', '#b7c4cf', '#f0f6fc',
  },
  tab_bar = {
    background = theme.colors.titlebar,
    inactive_tab_edge = theme.colors.border,
    active_tab = {
      bg_color = theme.colors.tab_active_bg,
      fg_color = theme.colors.fg_active,
      intensity = 'Bold',
      italic = false,
      underline = 'None',
    },
    inactive_tab = {
      bg_color = theme.colors.tab_inactive_bg,
      fg_color = theme.colors.muted,
      intensity = 'Normal',
      italic = false,
      underline = 'None',
    },
    inactive_tab_hover = {
      bg_color = theme.colors.tab_hover_bg,
      fg_color = theme.colors.fg_active,
      intensity = 'Bold',
      italic = false,
      underline = 'None',
    },
    new_tab = {
      bg_color = theme.colors.tab_inactive_bg,
      fg_color = theme.colors.fg_active,
      intensity = 'Bold',
    },
    new_tab_hover = {
      bg_color = theme.colors.tab_hover_bg,
      fg_color = theme.colors.ribbon_warm,
      intensity = 'Bold',
    },
  },
}

local background_layers = {
  {
    source = { Color = theme.colors.bg_alt },
    width = '100%',
    height = '100%',
  },
}

if file_exists(background_gif) then
  table.insert(background_layers, {
    source = { File = { path = background_gif, speed = 0.20 } },
    attachment = { Parallax = 0.02 },
    opacity = 0.22,
    hsb = {
      hue = 1.0,
      saturation = 0.94,
      brightness = 0.42,
    },
    width = '100%',
    height = '100%',
  })
end

if file_exists(background_static) then
  table.insert(background_layers, {
    source = { File = background_static },
    opacity = 0.29,
    hsb = {
      hue = 1.0,
      saturation = 0.88,
      brightness = 0.54,
    },
    width = '100%',
    height = '100%',
  })
end

table.insert(background_layers, {
  source = {
    Gradient = {
      colors = { theme.colors.bg_glass, theme.colors.bg_alt },
      orientation = { Linear = { angle = 90.0 } },
      interpolation = 'Linear',
      blend = 'Rgb',
    },
  },
  opacity = 0.22,
  width = '100%',
  height = '100%',
})

config.background = background_layers
config.bold_brightens_ansi_colors = 'BrightAndBold'
config.inactive_pane_hsb = {
  saturation = 0.42,
  brightness = 0.48,
}
config.window_background_image_hsb = {
  brightness = 1.0,
  saturation = 1.0,
}
config.command_palette_bg_color = theme.colors.bg_panel
config.command_palette_fg_color = theme.colors.fg

config.mouse_bindings = {
  {
    event = { Down = { streak = 1, button = 'Right' } },
    mods = 'NONE',
    action = act.Nop,
  },
  {
    event = { Up = { streak = 1, button = 'Right' } },
    mods = 'NONE',
    action = act.PasteFrom 'Clipboard',
  },
}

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
    action = wezterm.action_callback(function(window, pane)
      open_domain_selector(window, pane, 'tab')
    end),
  },
  {
    key = 'w',
    mods = 'CTRL|SHIFT',
    action = act.CloseCurrentTab { confirm = true },
  },
  {
    key = 'o',
    mods = 'LEADER',
    action = wezterm.action_callback(function(window, pane)
      open_domain_selector(window, pane, 'tab')
    end),
  },
  {
    key = 'p',
    mods = 'LEADER',
    action = wezterm.action_callback(function(window, pane)
      open_domain_selector(window, pane, 'pane')
    end),
  },
  {
    key = '?',
    mods = 'LEADER|SHIFT',
    action = wezterm.action_callback(function(window, pane)
      open_help_selector(window, pane)
    end),
  },
  {
    key = '/',
    mods = 'LEADER',
    action = wezterm.action_callback(function(window, pane)
      open_help_selector(window, pane)
    end),
  },
  {
    key = 'F1',
    mods = 'LEADER',
    action = wezterm.action_callback(function(window, pane)
      open_help_selector(window, pane)
    end),
  },
  {
    key = 'c',
    mods = 'LEADER',
    action = act.SpawnTab 'CurrentPaneDomain',
  },
  {
    key = 'v',
    mods = 'LEADER',
    action = act.SplitHorizontal { domain = 'CurrentPaneDomain' },
  },
  {
    key = 's',
    mods = 'LEADER',
    action = act.SplitVertical { domain = 'CurrentPaneDomain' },
  },
  {
    key = 'h',
    mods = 'LEADER',
    action = act.ActivatePaneDirection 'Left',
  },
  {
    key = 'j',
    mods = 'LEADER',
    action = act.ActivatePaneDirection 'Down',
  },
  {
    key = 'k',
    mods = 'LEADER',
    action = act.ActivatePaneDirection 'Up',
  },
  {
    key = 'l',
    mods = 'LEADER',
    action = act.ActivatePaneDirection 'Right',
  },
  {
    key = 'z',
    mods = 'LEADER',
    action = act.TogglePaneZoomState,
  },
  {
    key = 'x',
    mods = 'LEADER',
    action = act.CloseCurrentPane { confirm = true },
  },
  {
    key = '[',
    mods = 'LEADER',
    action = act.ActivateTabRelative(-1),
  },
  {
    key = ']',
    mods = 'LEADER',
    action = act.ActivateTabRelative(1),
  },
  {
    key = 'r',
    mods = 'LEADER',
    action = act.ActivateKeyTable {
      name = 'resize_pane',
      one_shot = false,
    },
  },
}

config.key_tables = {
  resize_pane = {
    { key = 'h', action = act.AdjustPaneSize { 'Left', 2 } },
    { key = 'j', action = act.AdjustPaneSize { 'Down', 2 } },
    { key = 'k', action = act.AdjustPaneSize { 'Up', 2 } },
    { key = 'l', action = act.AdjustPaneSize { 'Right', 2 } },
    { key = 'LeftArrow', action = act.AdjustPaneSize { 'Left', 2 } },
    { key = 'DownArrow', action = act.AdjustPaneSize { 'Down', 2 } },
    { key = 'UpArrow', action = act.AdjustPaneSize { 'Up', 2 } },
    { key = 'RightArrow', action = act.AdjustPaneSize { 'Right', 2 } },
    { key = 'Escape', action = 'PopKeyTable' },
    { key = 'Enter', action = 'PopKeyTable' },
  },
}

wezterm.on('gui-startup', function(cmd)
  local args = cmd or {}
  local _tab, pane, window = mux.spawn_window(args)
  open_domain_selector(window:gui_window(), pane, 'replace')
end)

wezterm.on('new-tab-button-click', function(window, pane, button, default_action)
  if button == 'Right' then
    open_domain_selector(window, pane, 'tab')
    return false
  end

  if default_action then
    window:perform_action(default_action, pane)
  else
    window:perform_action(act.SpawnTab 'CurrentPaneDomain', pane)
  end
  return false
end)

wezterm.on('format-tab-title', function(tab, tabs, panes, cfg, hover, max_width)
  local bg = theme.colors.tab_inactive_bg
  local fg = theme.colors.muted
  local marker = '·'
  local marker_fg = theme.colors.split_dim

  if tab.is_active then
    bg = theme.colors.tab_active_bg
    fg = theme.colors.fg_active
    marker = '●'
    marker_fg = theme.colors.ribbon_warm
  elseif hover then
    bg = theme.colors.tab_hover_bg
    fg = theme.colors.fg_active
    marker = '•'
    marker_fg = theme.colors.focus_cool
  end

  local title = maybe_truncate(tab_title(tab), math.max(max_width - 8, 8))

  return {
    { Background = { Color = theme.colors.titlebar } },
    { Text = ' ' },
    { Background = { Color = bg } },
    { Foreground = { Color = marker_fg } },
    { Text = ' ' .. marker .. ' ' },
    { Background = { Color = bg } },
    { Foreground = { Color = fg } },
    { Text = title .. ' ' },
    { Background = { Color = theme.colors.titlebar } },
    { Text = ' ' },
  }
end)

wezterm.on('update-status', function(window, pane)
  local key_table = window:active_key_table()
  local layout = window_layout_mode(window)
  local resize_banner = layout == 'wide' and 'Resize  h/j/k/l or arrows   Enter/Esc exit' or 'Resize  h j k l   Esc exit'
  local leader_banner

  if layout == 'wide' then
    leader_banner = table.concat({
      'Pane   h/j/k/l move   v split→   s split↓   z zoom   x close-pane',
      'Tabs   c new   [ ] cycle   Ctrl+Shift+W close-tab   + left new   + right launcher',
      'Tools  o launcher   r resize   Ctrl+Shift+O quick launcher   Right click paste',
    }, '\n')
  elseif layout == 'compact' then
    leader_banner = table.concat({
      'Pane h/j/k/l  v  s  z  x',
      'Tabs c  [ ]  W close  o launcher  r resize',
    }, '\n')
  else
    leader_banner = table.concat({
      'Pane h/j/k/l  v/s  z  x',
      'Tabs c  [ ]  W close  o launcher  r resize',
    }, '\n')
  end

  if key_table == 'resize_pane' then
    window:set_left_status(build_banner('RESIZE', theme.colors.ribbon_warm, resize_banner))
    window:set_right_status('')
    return
  end

  if window:leader_is_active() then
    window:set_left_status(build_banner('LEADER', theme.colors.ribbon_warm, leader_banner))
    window:set_right_status('')
    return
  end

  window:set_left_status('')
  window:set_right_status(build_right_status(window, pane))
end)

return config
