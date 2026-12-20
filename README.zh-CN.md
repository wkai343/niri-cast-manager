# Niri Cast Manager

[English](README.md) · [更新记录](CHANGELOG.md) · [MIT 许可证](LICENSE)

在 [Dux Modular Shell](https://duxlabs.dev/docs/dms/plugins-overview)（DMS）状态栏中管理 niri 的屏幕共享。悬停查看屏幕名称或窗口标题，点击图标可切换动态共享目标、清空目标或停止共享。

![共享窗口选择器，勾选项为当前动态共享目标](docs/windows-zh_CN.png)

## 安装

适用于 niri，需要 DMS 2.2 或更高版本。已在 Fedora 45、niri 26.04 和 DMS 2.2.1 上测试。

```sh
plugins="${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins"
mkdir -p "$plugins"
git clone https://github.com/wkai343/niri-cast-manager.git "$plugins/niriCastManager"
dms ipc call plugin-scan scan
```

在 DMS「设置 → 插件」中启用 **Niri Cast Manager**，然后在状态栏编辑器中添加同名组件。没有共享会话时，图标会自动隐藏。

插件仅显示 DMS 从 niri 获取的共享会话。如果应用无法发起共享，请参阅 [niri 屏幕共享配置](https://niri-wm.github.io/niri/Screencasting.html)。

## 状态栏图标说明

| 图标 | 状态 | 说明 |
| :---: | --- | --- |
| ![屏幕](docs/icon-screen.png) | 整屏共享 | 悬停显示屏幕名称，如 `DP-2` |
| ![窗口](docs/icon-window.png) | 窗口共享 | 悬停显示窗口标题。标题不可用时显示应用标识或窗口编号 |
| ![无目标](docs/icon-empty.png) | 无目标 | 会话仍在，当前没有共享窗口或屏幕 |
| ![暂停](docs/icon-paused.png) | 已暂停 | niri 将该共享流标记为非活动状态 |

同时共享屏幕和窗口时，状态栏优先显示屏幕图标。悬停可查看全部目标。

关闭「仅显示图标」后，横向状态栏会显示简短名称。例如，`DP-2 +1` 表示正在共享 `DP-2` 屏幕，此外还有一路共享。竖向状态栏始终只显示图标。

## 切换共享目标

1. 发起屏幕共享时，在系统的窗口列表中选择 **niri Dynamic Cast Target**。
2. 点击状态栏图标，打开「窗口」或「屏幕」列表。
3. 点击目标条目即可切换。选择其他工作区的窗口时，无需先将焦点移到该窗口。

切换标签页不会改变共享内容。共享整个屏幕时，弹窗默认打开「屏幕」列表。此时，悬停提示和手动打开的窗口列表可能出现在共享画面中。

![屏幕选择器，显示屏幕名称、分辨率和当前目标](docs/screens-zh_CN.png)

| 操作 | 作用范围 |
| --- | --- |
| 选择目标 | 所有动态共享流一起切换到所选窗口或屏幕 |
| 清空目标 | 所有动态共享流显示空画面，会话保持连接。选择新目标即可恢复画面 |
| 停止 | 结束所选 PipeWire 会话及其包含的所有共享流 |

新加入的动态共享流会保持空白，直到下一次选择目标。

如果发起共享时直接选择了窗口或屏幕，插件会将其标记为「固定共享」。如需切换，请重新发起共享并选择 **niri Dynamic Cast Target**。只有支持停止操作的 PipeWire 会话才会显示「停止」按钮。

## 共享窗口边框（可选）

在 `~/.config/niri/config.kdl` 末尾添加以下一行，然后运行 `niri validate` 检查配置。使用自定义配置目录时，请按主配置文件的位置调整相对路径。

```kdl
include optional=true "../dms/niri-cast-manager.kdl"
```

在插件设置中启用「标记正在共享的窗口」即可调整边框。默认颜色为 `#ff3030`，默认粗细为 3 个逻辑像素，可调范围为 1 至 8。

边框由 niri 的窗口阴影绘制，不改变应用窗口尺寸。窗口失去焦点后仍保留标记。全屏、窗口重叠或间距过小时，边框可能被遮挡。整屏共享时不绘制屏幕边框。

![共享窗口边框的颜色、粗细与预览](docs/settings-zh_CN.png)

## 快捷键（可选）

插件不会自动修改快捷键。可按需将 [示例绑定](examples/binds.kdl) 加入 niri 配置。

| 示例快捷键 | 操作 |
| --- | --- |
| `Mod+F8` | 共享当前聚焦的窗口 |
| `Mod+F9` | 共享当前聚焦的屏幕 |
| `Mod+F10` | 清空动态共享目标 |

## 更新与卸载

通过 Git 安装的用户可执行以下命令更新插件。

```sh
git -C "${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins/niriCastManager" pull --ff-only
dms ipc call plugins reload niriCastManager
```

卸载时先停用插件，从状态栏移除组件，再删除插件目录。若已配置边框，请同时移除对应的 `include` 行和生成的 `~/.config/dms/niri-cast-manager.kdl` 文件。

## 数据使用

插件读取 niri 和 PipeWire 的会话信息，不录制画面、不保存窗口标题、不发送遥测数据。DMS 保存插件偏好。边框规则写入单独的 KDL 文件，插件不会改写 niri 主配置。

## 开发

文档截图来自模拟共享会话。测试、打包和发布步骤见[开发与发布指南](docs/RELEASING.md)。
