# hyde.nvim

hyde.nvim is a Neovim plugin for [HyDE-Project/HyDE](https://github.com/HyDE-Project/HyDE).

HyDE already does the hard part. When you switch themes, the desktop reacts. Kitty reacts. The rest of your setup reacts. Neovim was the one place that still needed manual work. This plugin fixes that gap.

It keeps Neovim in sync with the same theme pipeline that powers the rest of the desktop. The color palette is read from the generated Kitty config, Tokyonight is updated from that palette, the GUI font is picked up from the same Hyde output, and Neovide gets the same opacity and cursor behavior every time.

## Why it exists

This plugin solves a simple problem.

You were already using HyDE to change the system theme. Other apps followed along automatically. Neovim did not. So every theme change still left one app behind.

hyde.nvim removes that manual step. It makes Neovim react the same way the rest of the desktop does.

## What it does

The plugin stays small on purpose.

It reads the generated font from Hyde and applies it as `guifont`. It loads the Kitty palette that Hyde writes out and maps it into Tokyonight. It keeps Neovide opacity, cursor trail, and cursor effect values in one place. It can also watch the theme file and reapply the palette when the desktop theme changes.

## Setup

```lua
require("hyde").setup({
  font = {
    enabled = true,
  },
  neovide = {
    enabled = true,
    opacity = 0.9,
    hide_mouse_when_typing = true,
    cursor_trail_size = 0.8,
    cursor_vfx_mode = "pixiedust",
    enable_opacity_keymaps = true,
  },
  theme_watcher = true,
})
```

If you wire Tokyonight yourself, Hyde still gives you the defaults it expects.

```lua
local hyde = require("hyde")

require("tokyonight").setup(vim.tbl_deep_extend("force", hyde.tokyonight_opts({
  neovide = vim.g.neovide or false,
}), {
  on_colors = function(colors)
    hyde.palette.apply_tokyonight(colors)
  end,
}))
```

## Defaults

The defaults match the setup you already had.

Font fallback is `CaskaydiaCove Nerd Font Mono` at size `12`.

Neovide starts at opacity `0.9`, hides the mouse while typing, uses a cursor trail size of `0.8`, and keeps the `pixiedust` effect.

Tokyonight starts in the storm style with transparent backgrounds, transparent sidebars, and transparent floats unless Neovide is active.

## Configuration

`font.enabled` decides whether Hyde applies `guifont`.

`font.theme_env` points at the generated Hyde font file.

`font.fallback` and `font.size` control the fallback GUI font.

`neovide.enabled` decides whether Hyde applies Neovide globals.

`neovide.opacity`, `neovide.hide_mouse_when_typing`, `neovide.cursor_trail_size`, and `neovide.cursor_vfx_mode` map directly to the Neovide settings you were already using.

`neovide.enable_opacity_keymaps` adds `<C-A-i>` and `<C-A-o>` for quick opacity changes.

`theme_watcher` turns on live updates when the Kitty theme file changes.

## API

`require("hyde").setup(opts)` merges your overrides with the plugin defaults and applies the selected behavior.

`require("hyde").tokyonight_opts(context)` returns the Tokyonight options Hyde expects for the current mode.

`require("hyde.palette").apply_tokyonight(colors)` maps the Kitty palette into Tokyonight.

`require("hyde.font").get_guifont(opts)` builds the GUI font string from Hyde font settings.

`require("hyde.neovide").setup(opts)` applies the Neovide globals and optional opacity keymaps.

## Structure

`hyde.config` owns the defaults and merge logic.

`hyde.font` handles font discovery.

`hyde.palette` loads the Kitty palette, applies it to Tokyonight, and watches the file for changes.

`hyde.neovide` owns the Neovide settings.

That is the whole point of the plugin. Keep Neovim on the same reactive theme path as the rest of HyDE.
