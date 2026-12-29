# aohg-noctalia-themes

> 本项目内容（模板、脚本、文档）由 AI 生成，仅供参考和个人使用；应用前请自行审查。

一组 Noctalia 用户模板：umbriel 调色板、umbriel 风格的窗口按钮（GTK3 / GTK4 / Firefox·Zen）、Papirus / Yaru 文件夹配色，以及支持浅色/深色两套主题的 fcitx5 mellow 风格输入面板。

## 截图

| Umbriel 窗口按钮 + fcitx5 | libadwaita（GTK4） | Zen Browser |
|---|---|---|
| ![umbriel + fcitx5](screenshots/umbriel-fcitx5.png) | ![libadwaita](screenshots/libadwaita.png) | ![Zen Browser](screenshots/zen-browser.png) |

## 包含

### `templates/umbriel-palette/`

| 文件 | 作用 |
|---|---|
| `umbriel.toml` | 完整的 Noctalia umbriel 调色板模板：border 固定 `#3a3a3aff`、overview 透明、title_bar 按钮用调色板 `error`/`primary`/`secondary` 实色底板，字形用对应的 `on_error`/`on_primary`/`on_secondary`；其余键仍用 Noctalia 调色板 token |

Noctalia 先渲染内置模板、再渲染用户模板，所以这份输出会覆盖内置 umbriel 模板写出的 `~/.config/umbriel/noctalia.toml`。

### `templates/umbriel-gtk/`

| 文件 | 作用 |
|---|---|
| `gtk4-buttons.css` | GTK4/libadwaita 窗口按钮；原生图标隐藏，只画纯色底板（颜色取 noctalia 调色板的 error/primary/secondary），尺寸/间距/圆角跟随 umbriel |
| `gtk4-input.sh` | 读 umbriel 的 `appearance.title_bar` 和 `layout.client_maximize`，把按钮尺寸、圆角、间距填进 CSS |
| `gtk4-apply.sh` | 把 `umbriel.css` import 进 `gtk-4.0/gtk.css` |
| `gtk3-buttons.css` | GTK3 窗口按钮；原生图标隐藏，只画纯色底板（颜色取 noctalia 调色板的 error/primary/secondary），尺寸/间距/圆角跟随 umbriel |
| `gtk3-input.sh` | 读 umbriel 的 `appearance.title_bar`，把按钮尺寸、圆角、边距填进 CSS |
| `gtk3-apply.sh` | 把 `colors.css` 的 `@import` 加进 `gtk-3.0/gtk.css` |
| `firefox-buttons.css` | Firefox/Zen userChrome 窗口按钮；原生图标隐藏，只画纯色底板（颜色取 noctalia 调色板的 error/primary/secondary），尺寸/间距/圆角跟随 umbriel |
| `firefox-input.sh` | 读 umbriel 的 `appearance.title_bar` 和 `layout.client_maximize`，把按钮尺寸、圆角、间距填进 CSS |
| `firefox-apply.sh` | 把按钮 CSS 注入 Firefox/Zen profile 的 `chrome/` |

**只要窗口按钮**：保留 `gtk3-buttons.css` + `gtk3-input.sh` + `gtk3-apply.sh`（GTK3）、`gtk4-buttons.css` + `gtk4-input.sh` + `gtk4-apply.sh`（GTK4）或 `firefox-*` 三个文件（Firefox/Zen）即可。

### `templates/papirus-nixos/`

| 文件 | 作用 |
|---|---|
| `colors` | 模板输入：第一行是目标色（主题 `primary`），第三行是 Papirus 固定色板表 |
| `apply.sh` | 按渲染结果给 Papirus 建薄覆盖层（只建目录骨架和 `places` 链接），用 CIEDE2000 在 Papirus 色板里挑最接近的颜色 |

需要已安装 `papirus-icon-theme`，图标主题设为 `Papirus`。脚本只接管带 `.papirus-thin-src` 标记的目录，已经存在的 Papirus 覆盖层会被跳过，不会覆盖你原来的图标。

### `templates/yaru-nixos/`

| 文件 | 作用 |
|---|---|
| `colors` | 模板输入：第一行是目标色（主题 `primary`），第二行是 `surface` |
| `apply.sh` | 按 primary 给 `Yaru-dark` 建薄覆盖层，只重染 `places` 文件夹图标；应用和其他图标仍链接到系统 Yaru |

需要已安装 `yaru-theme`（`Yaru-dark`）、Python 3 和 ImageMagick（`magick`）。图标主题设为 `Yaru-dark`。脚本只接管带 `.yaru-thin-src` 标记的 `~/.local/share/icons/Yaru-dark`，已经存在的非本模板覆盖层会被跳过，不会覆盖你原来的图标。

### `templates/fcitx5-mellow/`

| 文件 | 作用 |
|---|---|
| `theme-light.conf` / `theme-dark.conf` | 浅色/深色 fcitx5 输入面板与菜单配色（noctalia 调色板） |
| `panel-light.svg` / `panel-dark.svg` | 浅色/深色 mellow 圆角面板 |
| `highlight-light.svg` / `highlight-dark.svg` | 浅色/深色高亮 |
| `apply.sh` | 写入 `classicui.conf` 的 `Theme` / `DarkTheme` / `UseDarkTheme`，调整两套 SVG 圆角并重载 classicui |

两套主题分别输出到 `$XDG_DATA_HOME/fcitx5/themes/noctalia-mellow-light` 和 `$XDG_DATA_HOME/fcitx5/themes/noctalia-mellow-dark`，`apply.sh` 让 fcitx5 跟随明暗主题切换。

## 依赖

- noctalia（提供模板引擎和调色板）
- umbriel（提供 `[appearance] corner_radius` 和 `[appearance.title_bar]` 的按钮参数）
- Papirus 模板额外需要 NixOS 和 `papirus-icon-theme`
- Yaru 模板额外需要 NixOS、`yaru-theme`、Python 3 和 ImageMagick（`magick`）

`umbriel-gtk` 和 `fcitx5-mellow` 只依赖 noctalia 和 umbriel，任何发行版都能用。`papirus-nixos` 和 `yaru-nixos` 是 NixOS 定制版：`apply.sh` 会额外搜索 `/run/current-system/sw/share`、`~/.nix-profile/share`、`/etc/profiles/per-user` 这些 NixOS 路径。其他发行版想要 Papirus/Yaru 文件夹配色，用 noctalia 的社区模板即可。

## 安装

1. 复制模板到 Noctalia 配置目录：

   ```sh
   cp -r templates/* ~/.config/noctalia/templates/
   ```

2. 把 [config.example.toml](config.example.toml) 里的 `[theme.templates.user.*]` 合并到 `~/.config/noctalia/config.toml`（NixOS / home-manager 用户请合并到 HM 生成的 config.toml）。

3. 重启 Noctalia 或切换一次壁纸/主题，触发模板渲染。

4. 重启 GTK 应用（GTK 不热重载用户 CSS）、重启 Firefox/Zen（userChrome 只在启动时加载）。

## 调参

按钮尺寸/圆角/间距来自 `~/.config/umbriel/config.toml`：

- `[appearance] corner_radius` — 窗口圆角；按钮圆角为 `-1` 时也使用它
- `[appearance.title_bar] height` — 标题栏高度，用于推导按钮大小
- `[appearance.title_bar] button_size` — 按钮直径；`-1` 时按 umbriel 源码 `titleBarButtonDiameter()` 派生
- `[appearance.title_bar] button_gap` — 按钮间距
- `[appearance.title_bar] button_padding` — 按钮组边缘内边距
- `[appearance.title_bar] button_corner_radius` — 按钮圆角；`-1` 跟随窗口圆角
- `[appearance.title_bar] button_glyph` — 字形显隐：`always` / `hover` / `never`（umbriel 自身窗口使用；模板不画字形）
- `[appearance.title_bar] button_glyph_size` — 字形大小；`-1` 为按钮一半（umbriel 自身使用）
- `[appearance.title_bar] button_glyph_stroke` — 字形笔画宽度；`-1` 为按钮的 1/12（umbriel 自身使用）
- `[appearance.title_bar] button_background` — 是否画底板（umbriel 自身使用；模板固定画底板）
- `[colors.title_bar]` — umbriel 的底板色（`close` / `maximize` / `minimize`）和字形色（`*_glyph` / `*_glyph_hover`）；模板配色改用 noctalia 调色板的 `error`/`primary`/`secondary`
- `[layout] client_maximize` — `edges` 时最大化是 maximize-to-edges（按钮方角），`column` 时保留窗口圆角

Papirus 模板的选色：`colors` 第一行渲染成主题 `primary` 的 hex，`apply.sh` 用 CIEDE2000 在 Papirus 固定色板里找最接近的文件夹颜色。Papirus 只有固定的一批颜色，想要精确等于主题色只能自己给 SVG 重上色。

Yaru 模板的选色：`colors` 第一行渲染成主题 `primary` 的 hex，`apply.sh` 以 Yaru 默认文件夹橙色为基准调整文件夹 PNG 的亮度、饱和度和色调。

fcitx5 圆角规则：`apply.sh` 使用 umbriel 的 `[appearance] corner_radius`（也可作为参数传入）调整两套 SVG；模板文件默认 9.5px。

## License

MIT
