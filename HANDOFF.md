# Glasveil 交接文档

> 生成时间：2026-11-29（Asia/Shanghai）
> 仓库：`/home/ash/Glasveil`，远端 `git@github.com:bt-ASH/Glasveil.git`
> HEAD：`36b9be1 fix mpvpaper占用大的问题`，最新 tag：`v1.5.3`
> `./install.sh version` 当前输出：`1.5.3+3-dirty`
> 分支：`main`，跟踪 `origin/main`，当前与远端同步

本文档面向接手本仓库的另一个 AI/开发者，尽量写到文件和行号，方便直接定位。
行号以 2026-11-29 的 HEAD 为准；如果之后改过文件，请以 `rg -n` 的实际结果为准。

---

## 0. 快速结论（TL;DR）

- 这是 **一套自用 niri 桌面的完整配置快照**，不是发行版安装器；GPL-3.0。
- 当前工作区有未提交改动，完整列表见 5.7；主要是：
  - `configs/niri/binds.kdl`：指针键位同时支持物理 Alt（`Mod+H/J/K/L`），焦点/锁屏挪到 Shift
  - `README.md`、`README.zh-CN.md`、`CHANGELOG.md`、`HANDOFF.md`：文档随本次改动更新
- `tests/check.sh` 全部通过；`niri validate -c ~/.config/niri/config.kdl` 通过。
- 当前 niri 实际跑在 **Intel 核显**（`renderD128 -> i915`），不是 940MX。
  `configs/niri/config.kdl:78-82` 的 `renderD129` 调试块已注释（commit `6679076`）。
- 940MX 上走过一次 N 卡渲染，但 **花屏**；根因是 `nvidia-580xx 580.196.07`
  的 PRIME/dmabuf 导入路径有 KFENCE use-after-free。**不要轻易重新启用 renderD129。**
- DP-1 当前报告 `Variable refresh rate: not supported`，`rules.kdl` 里的 VRR 规则
  在这台机器上实际是空开关（配置合法但不生效）。
- 本次快照时 `mpvpaper` 与 `awww-daemon` 都没有运行；壁纸由登录时
  `restore-wallpaper.sh` 恢复。`~/.config/waypaper/config.ini` 仍是
  `backend = awww`、`wallpaper = ...ffmpeg_201a3f_2K20_1400p.mp4`。

---

## 1. 项目概述

Glasveil（/ˈɡlæsveɪl/，玻璃幕）是一套 **niri + Material You** 的个人桌面配置：

- niri 合成器：键位、窗口规则、动画、monitor、glow、护眼/玻璃切换
- `matugen` 从壁纸取色，渲染 46 个模板（niri / kitty / GTK3·4 / fcitx5 / eww / rofi /
  yazi / zed / starship / btop / cava / mako / hyprlock 等）
- `eww` 胶囊状态栏
- `rofi` 接管启动器、剪贴板、壁纸选择器、电源菜单
- 壁纸管线：图片走 `awww`，视频走 `mpvpaper`，统一用 `matugen` 取首帧取色
- 指针键位层：`ydotool` + `keyd`
- 安装/部署/备份/回滚：`install.sh`

**当前阶段**：可日常使用的个人配置快照，已有 `v1.5.3` tag 和 GitHub CI（仅静态检查）。
没有发行版级安装器、没有运行时集成测试、没有跨机器验证。仓库 387 个受跟踪文件。

**近期提交（由旧到新）**：

| commit | 内容 |
|---|---|
| `f75807e` | 去除了大部分依赖改为 rofi；rofi 启动器/剪贴板/壁纸、mpvpaper 回归、niri 键位整理 |
| `50d014f` / `cb5dc1c` / `b6e86ad` | rofi 壁纸选择器三代改版（网格 → 浮空卡片 → 16:9） |
| `dc5b184` | fuzzel 彻底移除、rofi 电源菜单、niri quick-switch 改 rofi、wallpaper-apply GPU 逻辑 |
| `6679076` | niri 占用优化：xray blur、浏览器/游戏 VRR、direct scanout 规则；同时把 renderD129 注释掉 |
| `9c67c95` | matugen 生成配色更新 |
| `af762b3` | lock-screen/swayidle、hyprlock、kitty 配置、binds 等更新 |
| `c82cdb7` | HANDOFF 入库、fish/kitty、`edit-screenshot-window.sh`、mpvpaper 降占用参数 |
| `36b9be1` | `.gitignore` 更新（当前 HEAD） |

---

## 2. 目录结构

### 2.1 顶层

| 路径 | 说明 |
|---|---|
| `install.sh` | 安装器/部署/备份/回滚，565 行；`repo_version` 在 39 行，`target_files` 143 行，`cmd_deploy` 317 行 |
| `README.md` / `README.zh-CN.md` | 项目说明、特性、rofi 坑、目录结构 |
| `CHANGELOG.md` | Unreleased + 版本记录；当前顶部有 Unreleased 的优化/GPU/rofi 条目 |
| `CREDITS.md` | Nyxuri（GPL-3.0）等上游署名 |
| `LICENSE` | GPL-3.0 |
| `tests/check.sh` | 静态检查（72 行） |
| `tools/` | 两个 Python 生成器（见 2.9） |
| `configs/` | 所有要部署到 `~/.config` 的配置 |
| `assets/` | 仅 `.gitkeep`，预留素材目录 |
| `.github/workflows/ci.yml` | GitHub Actions：Ubuntu + Python 3.12，运行 `./tests/check.sh` |

### 2.2 `configs/niri/`（核心）

| 文件 | 说明 |
|---|---|
| `config.kdl` | 主配置。include 顺序：monitor 5、monitor__custom__ 7、effects 9、input__custom__ 11、layout 13、glow 15、animations 19、rules 21、binds 23、`__custom__.kdl` 121。启动项在 44–59（polkit、nm-applet、xwayland-satellite、glava、awww-daemon、fcitx5、restore-wallpaper、kitty-cube-tune、battery-care、swayidle、toggle-eyecare --sync）。`prefer-no-csd` 在 68。`debug.render-drm-device` 在 78–82，当前注释 |
| `binds.kdl` | 317 行，主键位。`Mod+Shift+L` 31（hyprlock）、`Mod+Return` 39、`Mod+X` 47（powermenu）、`Mod+N` 53（EyeCare）、`Mod+Shift+N` 56（明暗）、`Mod+Shift+A` 16（Orbit）、`Mod+Shift+Q` 25（quit）、`Mod+Shift+J/K` 81–82（窗口焦点）；ydotool 层 205–230（`Alt+H/J/K/L` + `Mod+H/J/K/L`） |
| `__custom__.kdl` | 个人键位：`Mod+R` 23（rofi drun）、`Mod+V` 27（剪贴板）、`Mod+W` 31（wallsel）、`Mod+Shift+G` 36（Steam 画廊） |
| `rules.kdl` | 442 行。旧《鸣潮》规则在 177 起；性能块 351 起：浏览器 VRR 362–371，游戏/模拟器超级规则 382–430（`opacity 1.0` 428、`blur false` 430、圆角 0/不裁剪 434 起） |
| `effects_normal.kdl` | 玻璃开：`blur true` 9、`xray true` 10、`blur { passes 3... }` 14–19、app 玻璃白名单 21 起 |
| `effects_eyecare.kdl` | 玻璃关：`blur false` 10、eww/rofi layer 关模糊 15–24、`blur { off }` 26–28、不透明 30 起 |
| `effects.kdl` | 运行时开关软链，仓库里是指向 `effects_normal.kdl` 的相对链接；实际 live 链接由 `toggle-eyecare.sh` 改写 |
| `layout.kdl` | 平铺区透明背景 3、gaps 6、预设列宽等 |
| `glow.kdl` | focus-ring 3 起、shadow 10 起；当前是无 glow 的经典模式 |
| `animations.kdl` | niri 动画参数（与 Nyxuri 逐字节一致） |
| `monitor.kdl` | 通用默认（所有输出注释掉） |
| `monitor__custom__.kdl` | 本机输出：DP-1 2240×1400@60、scale 1.2、位置 0,0；第 27 行 VRR on-demand；eDP-1 当前 Disabled |
| `__presets__/effects/default.kdl` | 玻璃预设源（与 effects_normal 基本一致） |
| `__presets__/effects/xray-blur.kdl` | xray 低开销预设（`xray true`、opacity 0.9/0.85） |
| `__presets__/glow/*.kdl` | glow 预设 |
| `.module.toml` | 模块清单（packages/preserve/chmod/parts），**install.sh 目前不读** |
| `hyprlock.conf` | 锁屏外观，含模糊壁纸/时钟/卡片密码框 |

### 2.3 `configs/niri/scripts/`（关键脚本）

| 脚本 | 作用与关键行 |
|---|---|
| `toggle-eyecare.sh` | Mod+N 的落点。状态由 `effects.kdl` 指向决定；变量 21–23，`ln -sfn` 52，reload 58–60，`--sync` 72–80，wlsunset 88–91/117 |
| `lock-screen.sh` | 幂等锁屏。`pgrep -x hyprlock -r R,S,D` 9，`setsid -f hyprlock` 12 |
| `swayidle.sh` | 空闲/休眠锁屏。swayidle guard 3、`$LOCK` 5、timeout 300/600/3700、resume/before-sleep 7–12 |
| `restore-wallpaper.sh` | 登录后 sleep 2 恢复壁纸；统一调用 `wallpaper-apply.sh`（12–18） |
| `theme-toggle.sh` | Mod+Shift+N。检测 mpvpaper/awww 当前壁纸 19–31，视频取首帧，matugen 生成 46–57 |
| `powermenu` | rofi 电源菜单，`-format i` + `powermenu.rasi` |
| `niri-focus.sh` | 平铺/浮动焦点跳转 |
| `niri-pick` | rofi 提取窗口信息/取色；已去掉 fuzzel 兜底 |
| `niri-binds` | 扫描 kdl 生成快捷键菜单；无终端时回退 rofi dmenu |
| `niri-quick-switch.py` | 窗口速切，从 fuzzel 改成 rofi（`-format` 文本匹配；当前未绑定键） |
| `edit-screenshot-window.sh` | 截当前窗口并进 satty 标注（`Alt+Shift+P`；c82cdb7 新增） |
| `niri-brightness.sh` / `niri-volume.sh` | 亮度/音量 |
| `battery-care.sh` | 80% 充电阈值 |
| `clean-cache.py` | Sweep 缓存清理 TUI（派生自 Nyxuri clean.py） |
| `clean-mem.sh` | 内存清理 |
| `shell-action.sh` / `niri-scratch-toggle.sh` | Orbit/scratchpad 动作 |
| `swayidle.sh.bak.20261118-230802` | **遗留备份，仍被 git 跟踪，建议删除** |

### 2.4 `configs/niri/tools/`

- `orbit-launcher.py`：GTK3 + gtk-layer-shell 星环启动器入口
- `orbit-items__custom__.toml`：星环条目
- `wallpaper-picker.py` + `wallpaper_picker/`：M3E 壁纸选择器（Nyxuri 派生）
- 这部分目前不是 `Mod+W` 的主路径；主路径是 rofi `wallsel.sh`

### 2.5 `configs/rofi/`（当前外壳）

| 文件 | 说明 |
|---|---|
| `config.rasi` | drun 启动器（Mod+R） |
| `clipboard.rasi` + `clipboard.sh` | clipse 历史 → rofi → wl-copy（Mod+V） |
| `wallpaper.rasi` | 壁纸预览主题：全屏、背景图 `assets/picker-bg.jpg`（34 行）、mainbox 负 padding 出血（43）、`columns:1/lines:9/layout:horizontal`（47–50）、`element-icon size:680 / squared:false`（82–84）；顶部注释 6–28 记录该 rofi fork 的坑 |
| `wallsel.rasi` + `wallsel.sh` | 单行竖版卡片 + 文件名；`columns:6/lines:1`（47–48）、icon 81、text 88；脚本参数 16–31，尺寸 51–59，找图 65，rofi 调用约 104 |
| `powermenu.rasi` | 电源菜单网格 |
| `colors.rasi` | matugen 生成的 rofi 配色（`@import`） |
| `assets/picker-bg.jpg` | 2240×1362，278 KB，壁纸选择器背景（渐变+流线+9 条投影）；由 `tools/make-picker-bg.py` 生成 |

### 2.6 `configs/matugen/`

- `config.toml`：46 组模板。关键：rofi 19–21、kitty 24–27、kitty_current 30–32、
  kitty_override 35–37、fcitx5 39–58、mako 60–63、btop 65–68、cava 70–74、
  clipe 76–80、starship 82–84，后续还有 niri/eww/yazi/zed/hyprlock/swayosd/gtk/obs/vscode 等。
- `templates/`：46 个模板文件，包括 `rofi-colors.rasi`、`colors-eww.scss`、
  `kitty-colors.conf`、`niri-colors.kdl`、`hyprlock-colors.conf`、`zed-theme.json` 等。
- 所有 post_hook 统一用 `bash -c` 包一层，避免 matugen 用 fish 执行时语法错误。

### 2.7 其他 configs

- `configs/eww/`：`eww.yuck`、`eww.scss`、`modules/*.yuck`（clock/workspaces/tray/volume/
  network/battery/cpu/memory/temperature/music/ppd/backlight/power）、`scripts/*.sh`+
  `material.py`、`color.scss`。`eww.scss` 与 `colors-eww.scss` 必须纯 ASCII。
- `configs/kitty/`：`kitty.conf`、`__custom__.conf`、`themes/noctalia.conf`、
  `themes/noctalia-override.conf`、`themes/xterm-cube-*.conf`、`current-theme.conf`；
  cube light/dark 因子由 `configs/scripts/kitty-cube-tune.sh` 调整。
- `configs/fish/`：`config.fish`、`conf.d/`、`functions/`、`completions/`、`fish_plugins`。
- `configs/fastfetch/`、`configs/yazi/`、`configs/zed/`、`configs/wireplumber/`、
  `configs/xdg-desktop-portal/`：各自应用配置。
- `configs/scripts/`：见 2.8。

### 2.8 `configs/scripts/`（跨应用脚本）

| 脚本 | 说明 |
|---|---|
| `wallpaper-apply.sh` | 壁纸总入口。MIME 判断 16、视频 38、GPU 选择 53–72、图片 76–83；mpvpaper 追加 `deband=no dither=no interpolation=no scale=bilinear` 降占用 |
| `wallpaper-frame.sh` | 视频/动图取首帧；缓存 27、ffmpeg 33 |
| `wallpaper-post.sh` | 应用壁纸后写回 waypaper `wallpaper=`，执行 `post_command`；32–43 |
| `wallpicker.sh` | rofi 壁纸选择器；v4 缓存 13、STRIP_W/H 15–16、magick 52–62、rofi 104 |
| `wallpapers` | Steam 创意工坊壁纸（rofi/gallery/list/play） |
| `matugen-update.sh` | 取当前壁纸并跑 matugen；mpvpaper/awww 检测 59–79、matugen 204/250 |
| `matugen-select-type.sh` | 切换 scheme/明暗/取色策略，rofi dmenu |
| `random-anime-wallpaper.sh` | 随机壁纸 |
| `darken-primary.sh` | 调暗 primary |
| `kitty-cube-tune.sh` | kitty 256 色 cube 明暗微调 |
| `niri_set_overview_blur_dark_bg.sh` | 旧 overview 方案遗留（当前未用） |

### 2.9 `tools/`

| 文件 | 说明 |
|---|---|
| `make-picker-bg.py` | 生成 rofi 背景：2240×1362，裁掉 eww 38px，含渐变/辉光/流线/9 条投影；输出 `configs/rofi/assets/picker-bg.jpg` |
| `make-wallpaper-mockup.py` | 生成效果图：2240×1400、9 条 231×816、间距 37、顶边 179、深绿渐变/流线；输出 `~/Pictures/mockup-wallpaper-strips.png` |

### 2.10 `tests/` 与 CI

- `tests/check.sh`
  - 11–20：`bash -n` 所有 shell + `python3 -m py_compile` 所有 Python
  - 22–35：`tomllib` 校验所有 TOML
  - 37–57：`eww.scss` / `colors-eww.scss` 纯 ASCII 守卫
  - 59–68：`niri validate -c configs/niri/config.kdl`（未安装 niri 则跳过）
- `.github/workflows/ci.yml`：push/PR 时在 Ubuntu + Python 3.12 跑 `./tests/check.sh`（niri 未装，故跳过 niri 校验）。

### 2.11 live 链接关系

默认 `install.sh deploy`（link 模式）会把 `configs/<rel>` 逐个软链到
`~/.config/<rel>`，**不是整目录软链**。几个例外：

- `~/.config/niri/effects.kdl`：运行时由 `toggle-eyecare.sh` 改成
  `effects_normal.kdl` 或 `effects_eyecare.kdl`，不是仓库里的 `configs/niri/effects.kdl`。
- `~/.config/niri/effects_normal.kdl`、`effects_eyecare.kdl`、`scripts/toggle-eyecare.sh`
  是逐文件软链到仓库。
- `~/.local/bin/glasveil -> ~/Glasveil/install.sh`（`ensure_self_link` 创建）。
- `~/.local/bin/matugen-update` 由 `local_bin_targets` 管理；`wallpapers`、`wallpicker.sh`
  的 `~/.local/bin` 链接是手工创建的，`install.sh` 不登记。
- `~/.config/waypaper/` 不在仓库里（历史模块已删除），但 `wallpaper-post.sh` 会读写它。

---

## 3. 技术栈

### 3.1 版本快照

| 组件 | 版本/来源 |
|---|---|
| 内核 | `7.3.1-1-cachyos` |
| niri | 26.04（commit `8ed0da4`，包 `niri 26.04-1`） |
| kitty | 0.51.0 |
| fish | 4.9.3 |
| bash | 5.3.20 |
| matugen | 4.2.0 |
| rofi | 2.1.1-dirty（1.7 系 fork，非上游当前版） |
| eww | 0.5.0（`d87c2fd`） |
| awww | 0.12.1-1 |
| mpvpaper | 1.9-1 |
| hyprlock | 0.9.7-2 |
| wlsunset | 0.4.0-1 |
| swayidle | 1.9.1-1 |
| keyd | 2.6.0-5 |
| ydotool | 自编译，`ydotoold -V` = `708e96f`，不在 pacman |
| Python | 3.14.10 |
| Pillow / numpy | 13.0.0 / 2.5.5 |
| NVIDIA 驱动 | 580.196.07（940MX，legacy 580xx 分支） |
| 桌面输出 | DP-1 2240×1400@59.998，scale 1.2，逻辑 1866×1166；eDP-1 Disabled |

### 3.2 配置语言/运行时

- KDL：niri
- rasi：rofi
- SCSS/GTK CSS：eww
- Bash / Fish：脚本
- Python 3：eww 辅助、tools、clean-cache、niri-quick-switch
- Rust/C：niri、awww、matugen、eww、kitty 等上游二进制

### 3.3 依赖清单

`install.sh` 硬编码：

- `REPO_PKGS` 73–88：niri kitty fish、matugen starship yazi、eww wifitui、
  fcitx5 三件套、rofi mako、hyprlock swayidle swaylock、wl-clipboard grim slurp satty、
  brightnessctl playerctl、imagemagick、awww wlsunset power-profiles-daemon、
  networkmanager upower、tmux libnotify jq、python-gobject python-cairo gtk3 gtk-layer-shell
- `AUR_PKGS` 90–98：eww、wifitui、waypaper、clipse、wshowkeys、mpvpaper
- `OPTIONAL_PKGS` 100：btop cava bat eza zoxide fastfetch

`.module.toml` 里另有各模块的包/chmod/preserve/parts 声明，但 **install.sh 目前不解析**。

---

## 4. 已完成的功能

### 4.1 安装/部署/回滚

- `install.sh`：565 行，支持 `deploy/deps/all/backup/restore/list-backups/version`，
  `--link`（默认）/`--copy`/`--dry-run`/`--yes`/`--repo-only`。
- 版本号由 git tag 推导（39–61）：`v1.5.3` → `1.5.3`，tag 后提交 → `+N`，脏 → `-dirty`。
- 部署清单：`target_files` 143–156，遍历 `configs/*/`，排除 `.module.toml`、
  `__pycache__`，并单独补 `configs/starship.toml`；部署到 `~/.config/<rel>`。
- 命令部署：`local_bin_targets` 158–170，目前只登记 `matugen-update`。
- 自链：`ensure_self_link` 123–141，把 `install.sh` 链到 `~/.local/bin/glasveil`；
  首次运行任意子命令（`--dry-run` 除外）都会创建。
- 备份：`cmd_backup` 385 起，`LINKS.tsv` 记录软链目标（401/418）；
  `cmd_restore` 433 起，先自动 `pre-restore-*`，逐文件强制删除（462）后 `cp -a`，
  最后按 `LINKS.tsv` 还原软链（467–477）。
- **已验证**：`./install.sh version`、`deploy --dry-run`、`compgen` 文件清单、
  `glasveil` 从 `/tmp` 调用、软链解析 REPO 正常。

### 4.2 niri 桌面

- include 分层：monitor/effects/input/layout/glow/animations/rules/binds/__custom__。
- 键位：Mod+R/V/W/Shift+G（rofi）、Mod+N（EyeCare）、Mod+Shift+N（明暗）、
  Mod+Shift+L（锁屏）、Mod+X（电源菜单）、Mod+Shift+A（Orbit）、Mod+Shift+Q（退出）、
  Mod+Return（kitty）、Mod+Shift+J/K（窗口焦点）、Mod+H/J/K/L（指针）。
- 窗口规则：圆角/边框/透明、app 白名单、游戏规则、VRR 浏览器/游戏、direct scanout。
- 外观切换：`effects.kdl` 软链 + `toggle-eyecare.sh`；Normal 玻璃、EyeCare 关模糊+5500K。
- 性能优化（commit `6679076`）：
  - `effects_normal.kdl:10` `xray true`（采样预模糊壁纸，降低 GPU）
  - `blur { passes 3; offset 2.3; noise 0.001; saturation 2 }`（14–19）
  - 浏览器 VRR `rules.kdl:362-371`
  - 游戏/模拟器超级规则 `rules.kdl:382-430`：VRR、opacity 1.0、blur false、
    圆角 0、不裁剪、无边框/阴影 → direct scanout
  - `monitor__custom__.kdl:27` `variable-refresh-rate on-demand=true`
    ⚠️ 但 DP-1 报告 **VRR not supported**，所以本机是空开关。
- **已验证**：`niri validate` 通过；`Mod+N` 状态同步脚本 `--sync` 可自愈；
  `ydotool` 层用注入事件验证过物理 Win+H 与物理 Alt+H 都能触发（2026-11-29 增加 Mod+ 别名后）。

### 4.3 rofi 外壳

- `Mod+R` `rofi -show drun`（`__custom__.kdl:23`）。
- `Mod+V` clipse 历史 → rofi → wl-copy（`clipboard.sh`）。
- `Mod+W` `wallsel.sh`：单行竖版卡片 + 文件名，`wallsel.rasi`；columns 6/lines 1。
- `wallpicker.sh`：rofi 壁纸预览，v4 缓存，竖条缩略图 462×1632，
  主题是 `wallpaper.rasi`（全屏 9 条、背景图、无 inputbar）。
- `Mod+Shift+G` Steam 创意工坊画廊；`wallpapers` 命令也可 rofi 选片。
- `Mod+X` `powermenu` + `powermenu.rasi`。
- fuzzel 已彻底移除：`rg fuzzel` 只命中 CHANGELOG 说明。

### 4.4 matugen / 主题

- 46 个模板；`matugen-update.sh` 取当前壁纸（图片/视频首帧/webp 首帧）→ matugen →
  `wallpaper-post.sh` 执行 waypaper `post_command`。
- `theme-toggle.sh`：dark/light、scheme 类型、source-color-index；重载 niri/kitty/
  fcitx5/eww 等。
- `matugen-select-type.sh`：rofi 菜单切换策略。
- **已验证**：`tests/check.sh` 的 TOML/模板语法检查通过；`matugen` 4.2.0 可运行。

### 4.5 壁纸管线

- `wallpaper-apply.sh`：
  - 图片：结束 mpvpaper，拉起 awww-daemon，`awww img`
  - 视频：结束 awww，`mpvpaper -o "no-audio loop-file=inf fps=20 panscan=1.0 deband=no dither=no interpolation=no scale=bilinear"`，
    核显模式追加 `hwdec=vaapi`；
    可选 `prime-run`，根据 niri 实际 render node 自动选择（53–72）
  - `WALLPAPER_GPU=intel|nvidia|auto` 可强制
- `wallpaper-frame.sh`：视频/webp 取首帧，`ffmpeg` 33，缓存 27。
- `wallpaper-post.sh`：写回 waypaper `wallpaper=`，执行 `post_command`（32–43）。
- `wallpicker.sh` v4：ImageMagick 裁切/缩放/圆角，缓存 `~/.cache/wallpicker/v4`。
- `wallsel.sh`：2× 缩略图、文件名标签、当前壁纸预选。
- **已验证**：视频/图片切换、rofi 选择器、GPU 自动判断（当前 niri 在 Intel 时会走
  `hwdec=vaapi`；N 卡模式曾验证可跑，但会花屏，见 5.1）。

### 4.6 eww

- `eww.yuck` + modules：clock/workspaces/tray/volume/network/battery/cpu/memory/
  temperature/music/ppd/backlight/power。
- `eww.scss` 与 matugen 模板 `colors-eww.scss` 必须纯 ASCII（tests 37–57 守卫）。
- 双屏工作区去重、护眼模式透明度等历史修复仍在。

### 4.7 锁屏/休眠

- `lock-screen.sh`：幂等；`pgrep -x hyprlock -r R,S,D` 9；`setsid -f hyprlock` 12。
- `swayidle.sh`：300s 锁屏、600s 关屏、resume 再锁、before-sleep 锁、3700s suspend；
  7–12。
- `config.kdl:57` 启动 swayidle；`config.kdl:59` 启动 `toggle-eyecare.sh --sync`。
- **已验证**：`bash -n`、`pgrep -r`、swayidle 进程命令行正确；手动 `systemctl suspend`
  会经 logind `PrepareForSleep` 触发 `before-sleep`（swayidle 链接 libsystemd）。
- 注意：`lock-screen.sh` 用 `setsid -f` 立即返回，hyprlock 可能晚于 suspend 画出；
  resume 会再锁一次，通常可接受。

### 4.8 其他

- kitty 明暗 cube（light 0.65 / dark 1.0）。
- fish 配置/补全/函数；fastfetch；yazi；zed；wireplumber；xdg-desktop-portal。
- `CREDITS.md` 保留 Nyxuri 等上游署名。
- CI 静态检查。

---

## 5. 进行中 / 未完成 / 已知问题

### 5.1 NVIDIA 940MX（最重要）

- 940MX **没有可用 NVDEC**：`ffmpeg -hwaccel cuda` 报
  `Hardware is lacking required capabilities`；mpv `hwdec=nvdec` 也初始化失败。
- `prime-run mpvpaper` 能让 mpvpaper 跑在 N 卡（nvidia-smi 可见），但画面 **花屏**。
- 根因：`nvidia-580xx 580.196.07` 的 PRIME/dmabuf 导入路径有内核 KFENCE UAF：
  `BUG: KFENCE: use-after-free read in nv_dma_release_sgt+0x3a/0x70 [nvidia]`。
  跨卡 dmabuf（Intel↔NVIDIA）会踩到，不是配置能绕过的。
- 因此 `configs/niri/config.kdl:78-82` 的 `render-drm-device "/dev/dri/renderD129"`
  已在 commit `6679076` 注释；当前 niri 实际 `renderD128 -> i915`（Intel）。
- `wallpaper-apply.sh` 的 `WALLPAPER_GPU=auto` 会读 niri 启动日志：
  当前 Intel → 核显 + VAAPI；强行 `WALLPAPER_GPU=nvidia` 会复现花屏。
- **不要轻易重新启用 renderD129**；除非换到修复该 UAF 的驱动，或接受整桌面风险。

### 5.2 VRR 规则是空开关

- `monitor__custom__.kdl:27` 写了 `variable-refresh-rate on-demand=true`，
  `rules.kdl` 也有 `variable-refresh-rate true` 的浏览器/游戏规则。
- 但 `niri msg outputs` 显示 DP-1 **Variable refresh rate: not supported**；
  这套规则在本机不生效。保留是为了将来换支持 VRR 的显示器/输出。
- 如果不想误导，可在 rules 注释里标注“本机 DP-1 不支持”。

### 5.3 `install.sh` 的已知缺口

- `.module.toml` **完全没被解析**；`install.sh:148` 只是 `! -name '.module.toml'` 排除。
  `[packages]`、`[preserve]`、`chmod`、`[parts.*]` 都是文档/约定，不驱动安装。
- `local_bin_targets` 只登记 `matugen-update`；`wallpapers`、`wallpicker.sh` 的
  `~/.local/bin` 链接是手工的，新机器 deploy 不会创建。
- `cmd_deploy` 不 prune：删掉的模块（如 `configs/waypaper`、fuzzel 模板）不会从
  `~/.config` 清理。
- deploy 会覆盖运行时软链：`~/.config/niri/effects.kdl`、`kitty/current-theme.conf`
  等由脚本/matugen 管理的文件，deploy 后可能被换成仓库版本。
- `cmd_restore` 用强制删除（462），在这台机器上执行脚本时是用户权限，不是工具策略问题。
- 新增脚本后如果没跑 deploy，会出现 live 目录缺软链（`lock-screen.sh` 就发生过）。

### 5.4 rofi fork 的坑（已记录在代码里）

- `wallpaper.rasi` 头部 6–28：`element-icon size` 是框边长、必须 `squared:false`；
  `layout:horizontal` 时 columns/lines 两轴互换；`element` 背景用 rgba 变量会回退白色。
- 该 fork 的 `columns`/`lines` 行为不完全可靠；改布局前先用 `-dump-theme`/截图验证。
- `picker-bg.jpg` 与 rofi 窗口 1:1；改 eww 栏高度/显示器缩放后需要重新生成。

### 5.5 锁屏竞态

- `lock-screen.sh:12` `setsid -f` 立即返回，`swayidle before-sleep` 可能先于 hyprlock
  完成绘制而返回；resume 会再锁一次，通常可接受，但不是严格“先锁后睡”。
- 当前没有 `/etc/systemd/system-sleep` 钩子；锁屏完全依赖 swayidle 存活。

### 5.6 其他清理项

- `configs/niri/scripts/swayidle.sh.bak.20261118-230802` 仍被 git 跟踪，建议删除。
- `assets/` 只有 `.gitkeep`；`HANDOFF.md` 本次新增（未跟踪）。
- `~/.local/bin/matugen-update.new` 是旧残留（不在仓库）。
- `.module.toml` 注释有过期信息（例如 rofi 注释写 `Mod+Shift+W`，实际是 `Mod+R`）。
- `wallpapers`/`wallpicker.sh` 手工链接与 `install.sh` 的 `local_bin_targets` 不一致。
- `~/.config/waypaper` 不在仓库；`wallpaper-post.sh` 依赖它存在。
- 当前快照 `mpvpaper`/`awww-daemon` 都未运行，`awww query` 报 socket missing；
  登录时 `restore-wallpaper.sh` 会恢复，不是仓库损坏。

### 5.7 当前未提交

```text
 M CHANGELOG.md
 M HANDOFF.md
 M README.md
 M README.zh-CN.md
 M configs/niri/binds.kdl       # Mod+H/J/K/L 指针；焦点/锁屏挪到 Shift
```

`configs/fish/config.fish` 与 `configs/kitty/kitty.conf` 的零散改动已在 `c82cdb7` 提交。
`HANDOFF.md` 也已在 `c82cdb7` 入库，本次是在它之上继续修改（所以显示为 M，不再是 ??）。

---

## 6. 关键设计决策

### 6.1 逐文件软链部署，而不是整目录

- `install.sh:143` 的 `target_files` 逐文件输出，`cmd_deploy:317` 用 `ln -sfn`；
  目录结构不等于部署结构，单个模块可以独立替换/备份。
- 好处：`__custom__`/`__presets__`/runtime symlink 可以独立存在；坏处：新增文件
  必须重新 deploy，否则漏链（本次 `lock-screen.sh`）。
- 备份用 `copy_entry`：指向仓库的绝对软链存实体内容，相对软链保持链接（`install.sh:172` 附近）。

### 6.2 版本号由 git tag 推导

- `repo_version` 39–61；不维护 VERSION 文件，tag 是单一事实来源。
- `v1.5.3` + 1 个提交 → `1.5.3+1`；工作区脏 → `-dirty`。

### 6.3 rofi 接管外壳，fuzzel 移除

- 启动器/剪贴板/壁纸/电源统一 rofi，主题由 matugen 渲染，减少一套依赖。
- 旧 fuzzel 兜底从 powermenu/niri-pick/niri-binds 删除；matugen 的 fuzzel 模板也删除。

### 6.4 rofi 壁纸选择器的几何在“生成阶段”解决

- 该 fork 不能按图片比例自动改单元格宽度，所以：
  - `wallpicker.sh` 预生成 462×1632 的竖条 JPEG（2×），圆角也烤进去；
  - `make-picker-bg.py` 预生成 2240×1362 背景+投影；
  - rofi 只负责 `element-icon size:680 / squared:false` 与负 padding 出血。
- 这比在 rasi 里做动态布局可靠；代价是换分辨率/缩放要重跑工具。

### 6.5 外观切换用软链，而不是状态文件

- `effects.kdl` 指向 `effects_normal.kdl` 或 `effects_eyecare.kdl`；
  `toggle-eyecare.sh` 只看软链目标判断状态，`--sync` 在启动时自愈。
- wlsunset 是独立的运行时状态，`--sync` 会重新对齐。

### 6.6 壁纸按 MIME 分流，善后统一

- 图片 `awww`，视频 `mpvpaper`；两者互斥，`wallpaper-apply.sh` 负责结束另一个。
- `wallpaper-post.sh` 统一写回 waypaper `wallpaper=` 并执行 `post_command`，
  避免 wallsel/wallpicker/restore 各自硬编码 matugen。

### 6.7 GPU 选择跟随 niri 渲染节点

- `wallpaper-apply.sh:53-72` 从 niri 启动日志解析 `using as the render node`；
  niri 在 Intel → 核显+VAAPI；niri 在 N 卡 → `prime-run` 且不用 VAAPI（避免跨卡）。
- 设计目标：避免客户端与合成器跨 GPU dmabuf；本机因驱动 bug 退回 Intel。

### 6.8 niri 性能优化

- xray blur（effects_normal `xray true`）：采样预模糊壁纸，减少半透明窗口实时模糊。
- 低 passes（3）/低 noise/saturation；app 白名单只在需要时开 blur。
- 游戏超级规则：不透明、无模糊、圆角 0、不裁剪、无阴影/边框 → direct scanout。
- 浏览器/游戏 VRR 规则：在支持 VRR 的输出上有意义；本机 DP-1 不支持。
- 这些规则必须放在 `rules.kdl` 末尾，避免被全局圆角/模糊规则覆盖（351 行注释）。

### 6.9 ydotool 指针层 + keyd 对调

- `binds.kdl:205-230` 用 `Alt+H/J/K/L/S/X/,/.` 与 `Mod+H/J/K/L` 绑定 ydotool。
- `keyd` 配置把左右 Alt/Super 对调：物理 Alt = niri Mod，物理 Win = niri Alt。
  所以：
  - `Mod+H/J/K/L` = 物理 Alt + H/J/K/L（2026-11-29 新增）
  - `Alt+H/J/K/L` = 物理 Win + H/J/K/L（原有）
  - 原 `Mod+J/K` 焦点已移到 `Mod+Shift+J/K`，`Mod+L` 锁屏已移到 `Mod+Shift+L`
- `ydotool.service` 在 `~/.config/systemd/user/`，不在仓库；已改为
  `WantedBy=default.target graphical-session.target`，避免 niri 重启后 socket 消失。

### 6.10 模块清单目前是“文档”

- `.module.toml` 写 packages/preserve/chmod/parts，但 `install.sh` 只排除它，
  不读内容；包表在 `install.sh:73/90/100` 硬编码。
- 这是已知技术债，见 8.2。

### 6.11 eww SCSS 的 ASCII 守卫

- GTK 的 SCSS 编译会插入非 ASCII 字符导致解析失败，所以 `eww.scss` 和
  `colors-eww.scss` 必须纯 ASCII；`tests/check.sh:37-57` 强制。

---

## 7. 运行方式

### 7.1 安装依赖

```bash
cd ~/Glasveil
./install.sh deps              # 仓库包 + AUR 包
./install.sh all               # 依赖 + 部署
./install.sh deps --repo-only  # 跳过 AUR
```

需要 Arch 系 + pacman；AUR 用 paru/yay（`aur_helper`）。`--yes` 跳过确认。

### 7.2 部署

```bash
./install.sh deploy --dry-run  # 只打印，不落地
./install.sh deploy            # 默认 link 模式
./install.sh deploy --copy     # 复制模式
```

首次运行会创建 `~/.local/bin/glasveil -> ~/Glasveil/install.sh`；之后可直接：

```bash
glasveil deploy
glasveil version
```

### 7.3 备份 / 回滚

```bash
./install.sh backup "before-xxx"
./install.sh list-backups
./install.sh restore latest
```

备份目录：`~/.config/.glasveil-backups/<tag>/`；`LINKS.tsv` 记录软链。
restore 会先自动 `pre-restore-<时间>`，再强制删除目标后 `cp -a`。

### 7.4 静态检查

```bash
bash tests/check.sh
niri validate -c ~/.config/niri/config.kdl
```

CI：`.github/workflows/ci.yml` 在 push/PR 运行 `tests/check.sh`（Ubuntu，niri 校验会跳过）。

### 7.5 重载

```bash
niri msg action load-config-file
pkill -SIGUSR1 -x kitty
eww reload
```

### 7.6 壁纸

```bash
~/.config/scripts/wallpaper-apply.sh /path/to/wallpaper
WALLPAPER_GPU=intel  ~/.config/scripts/wallpaper-apply.sh <video>
WALLPAPER_GPU=nvidia ~/.config/scripts/wallpaper-apply.sh <video>   # 本机会花屏，勿用
```

选择器：

```bash
~/.config/rofi/wallsel.sh       # Mod+W
~/.local/bin/wallpicker.sh      # rofi 九竖条预览
~/.local/bin/wallpapers         # Steam 创意工坊
```

### 7.7 配色

```bash
~/.local/bin/matugen-update
~/.config/niri/scripts/theme-toggle.sh   # Mod+Shift+N
~/.config/scripts/matugen-select-type.sh # Mod+Alt+M/T
```

### 7.8 外观切换 / 锁屏

```bash
~/.config/niri/scripts/toggle-eyecare.sh   # Mod+N，玻璃 ↔ 护眼
~/.config/niri/scripts/toggle-eyecare.sh --sync
~/.config/niri/scripts/lock-screen.sh      # 立即锁屏
~/.config/niri/scripts/swayidle.sh         # 启动空闲锁屏
```

### 7.9 生成工具

```bash
python3 tools/make-picker-bg.py        # 重生成 configs/rofi/assets/picker-bg.jpg
python3 tools/make-wallpaper-mockup.py # 重生成 ~/Pictures/mockup-wallpaper-strips.png
```

### 7.10 systemd / keyd（仓库外）

```bash
systemctl --user status ydotool.service
systemctl --user restart ydotool.service
# keyd：/etc/keyd/default.conf，root 管理
```

---

## 8. 下一步计划

### 8.1 立即（清理与提交）

1. 处理未提交项（见 5.7）：确认 binds 的物理 Alt 指针键位改动保留；
   README/CHANGELOG/HANDOFF 一起入库。
2. 删除 `configs/niri/scripts/swayidle.sh.bak.20261118-230802`（仍被跟踪）。
3. 给 `HANDOFF.md` 补一段“最近一次验证的命令输出”，再打 `v1.5.4` tag。

### 8.2 安装器技术债（优先级高）

1. 让 `install.sh` 真正解析 `.module.toml`：
   - `[packages].repo/aur` → 依赖清单
   - `[preserve].files` → 部署时跳过 matugen 产物（`eww/color.scss`、
     `zed/themes/glasveil.json`、`kitty/current-theme.conf` 等）
   - `chmod` → 部署后设置权限
   - `[parts.*]` → 统一 preset 切换
2. 增加 `deploy --prune`：清理仓库里已删除模块在 `~/.config` 的残留。
3. 部署前对 `effects.kdl`/`current-theme.conf` 这类运行时软链做特殊处理，
   避免 deploy 覆盖护眼/主题状态。
4. 把 `wallpapers`/`wallpicker.sh` 加入 `local_bin_targets`，或把 `~/.local/bin`
   手工链接写进文档/检查。
5. 增加 `deploy --only <module>`，避免全量 deploy 误伤运行时文件。

### 8.3 NVIDIA（暂缓）

1. 保持 `renderD129` 注释，niri 继续走 Intel；不要在 580.196.07 上重开。
2. 关注 `nvidia-580xx` 更新；若新版本修复 `nv_dma_release_sgt` KFENCE UAF，
   再评估 `prime-run mpvpaper` 与 niri renderD129。
3. 若必须用 N 卡，先验证 `prime-run glxinfo/eglinfo`、mpv Vulkan 窗口、
   `nvidia-smi` 进程，并准备 TTY 回滚（见 5.1）。

### 8.4 VRR / 性能

1. 在 `rules.kdl` 注释标注“本机 DP-1 不支持 VRR”，或按输出能力动态生成。
2. 若换支持 VRR 的显示器，验证浏览器/游戏规则的 `variable-refresh-rate true` 是否生效
   （`niri msg outputs` + 实际刷新率）。
3. 评估 xray blur 的观感/开销；`effects_normal.kdl` 的 `xray true` 已是当前选择。

### 8.5 rofi / 壁纸选择器

1. 在 2240×1400@1.2 和不同壁纸比例（9:16、16:9、超宽）下回归 `wallpaper.rasi`
   的 9 条布局、出血、选中描边。
2. 验证 `wallpicker.sh` v4 缓存（`~/.cache/wallpicker/v4`）对图片/视频/大图的首帧处理。
3. 给 `wallsel.sh` 的 rofi `-format i` 过滤后索引问题做回归（当前按行文本匹配的
   `niri-quick-switch.py` 已避开）。
4. 把 rofi 主题的几何推导保留在 `wallpaper.rasi` 头部注释，改布局前先读。

### 8.6 测试 / CI

1. `tests/check.sh` 增加：
   - 检查 `configs/niri/scripts/*` 是否都有 live 软链（可选，仅本机）
   - `shellcheck`（install.sh/scripts）
   - `markdownlint`/链接检查
2. CI 增加一个 Arch 容器 job，安装 niri 后跑 `niri validate`（当前 Ubuntu 会跳过）。
3. 给 `tools/make-picker-bg.py` 增加输出尺寸/像素抽样断言（不需要视觉模型）。

### 8.7 锁屏 / 休眠

1. 评估 `lock-screen.sh` 的 `setsid -f`：若要在 sleep 前严格完成锁屏，
   可去掉 `-f` 或等待 hyprlock 的锁 surface 就绪；注意不要破坏 swayidle 进程组设计。
2. 可选：加 `/etc/systemd/system-sleep/lock-screen` 兜底（需要 root），
   防止 swayidle 未运行时 suspend 不锁屏。

### 8.8 文档

1. 修正 `.module.toml` 里过期的键位注释（rofi 的 `Mod+Shift+W` → `Mod+R` 等）。
2. README 与 HANDOFF 的版本/硬件状态保持同步。
3. 每次 tag 前更新 CHANGELOG 的 Unreleased 段。

---

## 9. 关键文件索引（速查）

```text
install.sh                                   # 部署/备份/版本/自链
tests/check.sh                               # 静态检查
.github/workflows/ci.yml                     # CI
CHANGELOG.md                                 # 变更记录
CREDITS.md                                   # 上游署名

configs/niri/config.kdl                      # include/启动/debug
configs/niri/binds.kdl                       # 主键位 + ydotool
configs/niri/__custom__.kdl                  # rofi 键位
configs/niri/rules.kdl                       # 窗口规则 + 性能块
configs/niri/effects_normal.kdl              # 玻璃开
configs/niri/effects_eyecare.kdl             # 玻璃关
configs/niri/monitor__custom__.kdl           # DP-1/VRR
configs/niri/scripts/toggle-eyecare.sh       # Mod+N
configs/niri/scripts/lock-screen.sh          # 锁屏
configs/niri/scripts/swayidle.sh             # 空闲/睡眠
configs/niri/scripts/restore-wallpaper.sh    # 登录恢复壁纸
configs/niri/scripts/theme-toggle.sh         # 明暗切换

configs/rofi/wallpaper.rasi                  # rofi 壁纸预览主题
configs/rofi/wallsel.rasi                    # 卡片选择器主题
configs/rofi/assets/picker-bg.jpg            # 预生成背景
configs/scripts/wallpaper-apply.sh           # 壁纸总入口/GPU
configs/scripts/wallpaper-post.sh            # waypaper 善后
configs/scripts/matugen-update.sh            # 取色
configs/scripts/wallpicker.sh                # rofi 壁纸选择器
configs/rofi/wallsel.sh                      # 竖版卡片选择器
tools/make-picker-bg.py                      # 背景生成
tools/make-wallpaper-mockup.py               # 效果图生成
```
