[English](README.md) | **简体中文**

# Aether SDDM 主题

Aether 的独立登录界面主题，派生自 Caelestia SDDM Minimalist V2（`caelestia-sddm`）。在保留 Minimalist V2 布局的基础上增加了：

- 与 Aether 同步配色、壁纸和头像（来源：`~/.local/state/aether`、`~/.config/aether`）。
- 复刻锁屏的密码动画：每个新圆点先以随机 Material 3 形状弹出，再形变为圆形。
- 直接由 `~/.local/state/aether/scheme.json` 渲染 `theme.conf`，Aether CLI 无需为配色维护 SDDM 专用模板。
- 支持图片/视频壁纸、时钟与欢迎语、多用户与多会话切换、Caps Lock 提示、登录错误与认证中状态提示。
- 内置 Google Sans Flex 字体（随附许可证）。

## 环境依赖

- SDDM（Qt 6 greeter）
- `qt6-m3shapes-git`：密码圆点使用与 Aether 相同的 `M3Shapes` `MaterialShape` QML 模块，缺少时 greeter 无法加载主题
- `qt6-multimedia`：仅在启用视频壁纸时需要
- `python3`（安装脚本改写 `cli.json`、同步脚本渲染模板）
- `file`（可选，用于识别视频壁纸扩展名，缺失时回退到 mp4）

## 安装

从 AUR 安装：

```sh
yay -S aether-sddm-git
```

安装后的提示会说明两种启用方式：在 KDE 的「登录屏幕 (SDDM)」设置中选择 `Aether SDDM`，然后运行
`aether-sddm-setup --no-sddm-config`；或者直接运行 `aether-sddm-setup`，自动写入
`/etc/sddm.conf.d/zz-aether.conf`、配置 Aether 的 postHook 并执行首次同步。
注意 `zz-aether.conf` 的优先级高于 KDE 登录屏幕设置，存在该文件时在 KDE 中切换主题可能不生效。

以桌面用户身份在本仓库目录执行（脚本会自动用 sudo 重新执行自身）：

```sh
./install.sh
```

脚本会：

1. 将主题安装到 `/usr/share/sddm/themes/aether`（含字体及其许可证）。
2. 通过 `/etc/sddm.conf.d/zz-aether.conf` 选中该主题（排序在 `caelestia` 包的 drop-in 之后）。
3. 更新 `~/.config/aether/cli.json` 中的 `theme.postHook` / `wallpaper.postHook`。
4. 执行首次同步。

安装后重启 SDDM 或重启系统：

```sh
sudo systemctl restart sddm
```

原 `caelestia` 主题会保留作为回退；要切回，只需修改 `/etc/sddm.conf.d/zz-aether.conf` 中的 `Current=`（或删除该文件）。

## 同步机制

`scripts/sync.sh` 以 root 身份运行（greeter 无法读取普通用户的私有家目录），由 Aether 的 `cli.json` postHook 在每次配色或壁纸变化后调用：

1. 若存在 `~/.config/aether/templates/sddm-theme.conf` 则用它，否则用本目录的 `theme.conf.template`，以 `~/.local/state/aether/scheme.json` 填充 `{{ <colour>.hex }}` 渲染 `theme.conf`。
2. 将 `~/.face.icon` 与 `~/.face` 复制到 `assets/`。
3. 将 `~/.local/state/aether/wallpaper/current` 指向的当前壁纸（或视频）复制到 `assets/background`，视频保留扩展名。
4. 清理 `/var/lib/sddm/.cache/sddm-greeter-qt6`，使下次启动 greeter 时重新读取主题。

所有用户文件都通过 `sudo -u` 以目标用户身份读取并限制大小，避免 greeter 权限问题与异常文件。

`PKGBUILD` / `.SRCINFO` 用于发布 `aether-sddm-git` AUR 包。GitHub Actions（`.github/workflows/aur.yml`）会在 `PKGBUILD` 变化时重新构建并推送到 AUR；需要在仓库 Secrets 中配置 `AUR_SSH_PRIVATE_KEY`（AUR SSH 私钥）。

## 配置

主题配置文件为安装目录下的 `theme.conf`；`theme.conf.template` 是带配色占位符的界面默认值，`theme.conf` 会在首次同步后被覆盖。可调项包括：

- 欢迎语：`enableWelcomeMessage`、`welcomeMessage`（`$USER` 为用户名占位符）
- 卡片与控件：`elementRadius`、`cardRadius`、`avatarShape`、`cardBorder`、圆角/透明度/阴影/毛玻璃等
- 背景：`blurEnabled`、`blurStrength`、`overlayOpacity`、`backgroundVideoEnabled`
- 调试：`debugMode`（开启后 `Shift+F` 模拟密码错误）
- 配色：`mPrimary` 等以 `m` 开头的项由 Aether 自动同步，请勿手动修改

## 快捷键

- 任意键：从欢迎界面进入登录（首次输入会清除错误状态）
- `Esc`：清空输入并返回欢迎界面
- `←` / `→`：切换用户
- `↑` / `↓`：切换会话
- `Backspace`：删除字符
- `Enter` / `Return`：登录

## 文件结构

- `Main.qml`、`components/`、`singletons/`、`components/shapes/` — 主题 QML 代码
- `theme.conf` — 首次同步前的默认配置；同步后会被覆盖
- `theme.conf.template` — 带配色占位符的界面默认模板
- `scripts/sync.sh` — Aether 状态到 SDDM 主题的同步脚本
- `install.sh` — 安装主题、选中它并接入 Aether postHook
- `assets/google-sans-flex/` — 内置 Google Sans Flex 字体及其许可证
- `metadata.desktop`、`aether-sddm.qmlproject` — 主题元数据
- `PROVENANCE.md` — 导入主题与动画的来源与改编说明

## 许可证

GPL-3.0-only，与上游项目一致。详见 `LICENSE`。
