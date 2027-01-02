<img src="ChatCat.png" alt="抱着手柄的蓝猫" width="104" align="right" />

# ChatCat

ChatCat 是《魔兽世界：无限》的手柄聊天插件。打开聊天即可用右摇杆翻看聊天记录，用十字键切换频道、操作发言人和使用常用项，也能从好友列表和队伍浏览器直接密语或邀请玩家。界面自动跟随客户端语言：简体和繁体中文客户端显示简体中文，其他客户端显示英文。

**当前版本：`2.0.0`** · [English quick start](#english-quick-start) · [安装与更新](#安装与更新) · [按键速查](#按键速查) · [聊天链接](#聊天链接) · [聊天浏览](#聊天浏览) · [好友和队伍浏览器](#好友和队伍浏览器)

## 安装与更新

**安装包**：退出游戏，将 `ChatCat-2.0.0.zip` 中的 `ChatCat` 文件夹直接解压到 `_forever_/Interface/AddOns/`，然后启动游戏并启用插件。

**从源码安装**：

1. 退出游戏，下载并解压 [main 分支 ZIP](https://github.com/Cat-Forever/ChatCat-Forever/archive/refs/heads/main.zip)。
2. 在 `_forever_/Interface/AddOns/` 下新建 `ChatCat` 文件夹。复制根目录的 `ChatCat.toc`、全部 10 个 `.lua` 文件、`LICENSE-ControllerCompanion.txt` 和整个 `Textures` 文件夹。
3. 启动游戏，在插件列表中启用 **ChatCat**。非战斗状态下打开聊天输入框，默认跟随新消息，右摇杆上拨后才锁定浏览。

安装后，文件路径应为 `_forever_/Interface/AddOns/ChatCat/ChatCat.toc`。如果插件列表里找不到它，先检查中间是否多了一层 `ChatCat-Forever-main`。

**更新已有的 ChatCat**：替换整个 `AddOns/ChatCat` 文件夹即可。保留 `WTF` 下的存档，原有设置和最近密语会继续使用。旧版固定好友名单保留在存档中，但不再参与排序。

## 按键速查

以 Xbox / Deck 布局为例，非战斗状态下打开聊天即可操作，不需要先按 R3。

| 按键 | 浏览聊天 | 自绘菜单 |
| --- | --- | --- |
| 右摇杆上下 | 首次上拨选中视口最下面一条消息；再上拨看旧消息，下拨看新消息，按住加速 | 选择上一项 / 下一项 |
| 右摇杆左右 | 左拨删除末尾一个字，右拨清空草稿，回中后才能再次触发 | 不编辑草稿 |
| 十字键 ↑ / ↓ | ↑ 玩家菜单，↓ 常用菜单 | 选择上一项 / 下一项 |
| 十字键 ← / → | 循环切换发言频道，不发送草稿 | 不切换频道 |
| 左摇杆 / L3 | 不接管，保留原生移动和按下操作 | 不接管 |
| R3 | 回到最新消息并解除锁定 | 不改动选中消息 |
| A / B | 原生发送 / 返回 | 确认 / 取消 |
| X / Y | 原生频道列表 / 标签设置 | 不接管 |
| LB / RB | 原生切换聊天标签 | 不接管 |

例如，想回复刚才发言的人：打开聊天框 → 右摇杆向上拨，直到黄箭头指向那条消息 → 十字键 **↑** → **A** 密语。已有草稿不会自动发送。

## 聊天浏览

打开聊天或切换标签时，不锁定滚动、不选中发言人。右摇杆上拨后，黄箭头标记选中消息，新消息不会抢走选中项。按 **R3** 或退出聊天时，自动回到最新消息并解除锁定。打开常用设置或聊天链接不会强制滚到底部。聊天失焦、进入战斗或打开原生菜单时释放快捷键，不修改游戏或 Steam Input 已保存的按键。切换聊天标签后保留手柄输入焦点修复。

- **切换频道**：按「说、队伍、团队、公会、最近密语、交易、寻求组队、大脚世界频道」的顺序循环，跳过未加入或不可用的频道。没有大脚世界频道时改用综合。最近密语只使用最近实际收发过消息的对象，未确认身份时不改选其他联系人。
- **玩家菜单**：只对可识别的其他发言人开放。密语保留草稿；邀请、屏蔽、举报会退出聊天。屏蔽不会解除已有屏蔽，战网账号先弹出原生确认框。举报只打开该条消息的原生表单，不代为提交。设为目标使用发言人的完整角色名，受游戏距离和权限限制，不使用战网昵称或当前目标替代。
- **常用菜单**：依次为重载、Roll点、跟随、聊天链接、自定义项、设置。Roll点使用 1–100 范围，跟随使用当前选中的玩家，不是聊天箭头指向的发言人。系统消息、自己的发言和空标签也可使用。重载会立即重新载入游戏界面。

### 自定义常用项

在聊天框按 **↓ → 设置**，在聊天框上方打开自定义常用项编辑器。按 B 返回原聊天框，保留频道和草稿；正在输入时先按一次 B 结束输入。最多五项，按编辑器顺序显示在「设置」之前，空行跳过。旧版的五个位置全部保留，原「正上」项不再和聊天链接共用位置。每项名称最多 3 个字，旧版长名称显示前 3 个字，内容最多 255 字节。同一游戏账号的角色共享配置。清除一行后记得保存。

| 「直接发送」 | 在菜单按 A 确认后 |
| --- | --- |
| 未勾选（默认） | 常用语追加到草稿；斜杠命令只填入空输入框，等你确认。 |
| 已勾选 | 只发送这一项，不连同草稿一起发出。斜杠命令交给原生聊天框处理。 |
| 已勾选且不可更改 | 内置动作直接执行，例如 `/roll 20`、`/follow`、`/reload`。自定义 `/follow` 跟随当前选中的目标。 |

「启用聊天链接」默认勾选。取消并保存后，隐藏聊天链接入口并停止收集新链接，不会清空记录或影响自定义项。

## 聊天链接

打开聊天框 → 按十字键 **↓** → 选择「聊天链接」→ **A**。以下按键只在聊天链接窗口内生效。此功能改编自 **ControllerCompanion**，不需要安装原插件。窗口语言跟随客户端。

- **LB / RB** 切换聊天、物品、任务、专业、拾取、制作六个分类。十字键上下选择、左右翻页，右摇杆上下滚动。
- 选中装备后，链接物品和当前装备的提示框会根据可用空间并排、分列或上下排列。打开分享菜单时暂时隐藏提示框，返回后恢复。
- **A** 打开分享菜单。选择「插入当前草稿」只在光标处插入链接；选择说、队伍、团队、公会、最近的角色密语对象或已加入频道，会直接发送这条链接，不会发出草稿。**B** 返回或关闭。
- **X** 试穿或结束试穿，试穿时左右拨动右摇杆旋转模型。**Y** 隐藏或显示仅在公共频道出现的链接。按键以 Xbox 布局为例。
- 从启用新版开始收集，不读取旧聊天记录或 ControllerCompanion 存档。账号共享最近 200 条聊天链接，拾取和制作各 100 条。保存链接及来源、时间、次数等信息，不保存周围的聊天正文。可在常用项设置中连续点两次「清空链接记录」。

## 好友和队伍浏览器

在 **队伍查找器 → 队伍浏览器** 中，无需选中任何人，按 **Y** 就能保留筛选条件重新搜索。在队伍浏览器或 **社交 → 好友** 中选中一行后，窗口下方会显示目标姓名和可用操作。仅悬停不会改变目标。

| 选中项 | X 键 | Y 键 |
| --- | --- | --- |
| 在线好友 | 密语好友 | 邀请好友加入自己的队伍 |
| 队伍浏览器 · 未选中或无结果 | 不占用 | 保留筛选条件，重新搜索 |
| 队伍浏览器 · 个人 | 邀请该玩家 | 保留筛选条件，重新搜索 |
| 队伍浏览器 · 队伍 | 密语队长 | 保留筛选条件，重新搜索 |

上表以 Xbox / Deck 布局为例。PlayStation 对应 **□ / △**，Switch 对应 **X（上）/ Y（左）**。以游戏显示的按键图标为准。

- **好友**：未选中或离线时不占用快捷键。好友可以密语但暂时不能邀请时，仍可使用密语键。邀请战网好友时，必须能确认唯一可组队的在线角色，不会随机选角或改为申请加入对方队伍。
- **队伍浏览器**：取消选择或没有搜索结果时，只显示「Y 重新搜索」。搜索期间请等原生刷新按钮恢复可用。切换标签或关闭窗口后，提示条自动隐藏。密语只打开输入框，不自动发送。要从密语返回队伍查找器，请用 **LT / RT** 切换窗口。插件不接管 **B**，按 B 可能同时关闭聊天和队伍查找器。
- **快捷键范围**：输入文字、打开菜单或进入战斗时，插件释放这些快捷键。邀请受队伍人数和游戏权限限制。

## 界面与设置

打开 **游戏菜单 → 选项 → 插件**，用十字键在左侧选中 **ChatCat**，按 **A** 进入右侧设置。点击小地图上的蓝猫图标也能打开同一页。上下选行，A 切换开关，左右调整滑条或切换选项。常规设置即时生效。

非战斗时，选「自定义常用项」打开单页编辑器。

| 常用项编辑器（Xbox 布局） | 操作 |
| --- | --- |
| 十字键上下 / 右摇杆上下 | 选择上一行或下一行，自动跳过锁定项 |
| 十字键左右 | 切换列 |
| A | 切换勾选、按下按钮或开始编辑。文字用键盘输入，再按 A 或 B 结束编辑 |
| LT / RT | 跳到上一组 / 下一组 |
| B | 结束输入或直接关闭编辑器 |

常用项要按「保存常用项」才会写入。取消、关闭窗口或进入战斗会放弃未保存的常用项修改。

## English quick start

Copy `ChatCat.toc`, all ten top-level `.lua` files, `LICENSE-ControllerCompanion.txt` and the `Textures` folder into `_forever_/Interface/AddOns/ChatCat/`. Enable ChatCat and open the chat input outside combat.

- **Browse:** The first upward flick selects the bottom visible message. Scroll up/down to select a message, left to delete the last character or right to clear the draft. Press R3 or close chat to return to the latest message and resume live updates. Left stick movement and L3 remain native. D-pad left/right cycles available destinations. X/Y and LB/RB remain native chat controls.
- **D-pad up:** Open the selected speaker’s menu to whisper, invite, ignore, report or target them. Use up/down to select, A to confirm and B to cancel.
- **D-pad down:** Reload, Roll (1–100), Follow (current player target), Chat Links, up to five custom favorites, then Settings. **Settings** opens the favorites editor directly. Names have a three-character limit. Save before going back to chat with B. Direct send is opt-in for messages and never includes the existing draft.
- **Chat Links:** Use LB/RB for tabs, A to choose a destination, X to try on items, Y to filter public channels and B to go back. Inserting adds to the draft; sending shares just the link. Adapted from ControllerCompanion, no separate installation needed.
- **Language:** Chinese clients use Simplified Chinese; other clients use English.

## 开发与测试

在仓库根目录使用 Lua 5.1 运行：

```sh
lua5.1 tests/wheel.lua
```

入口会一并运行浏览与菜单、设置导航、聊天链接、语言、好友和队伍浏览器测试。测试模拟聊天框、手柄和界面 API；实际图集、缩放和手柄响应仍需在游戏中检查。

`Wheel.lua` 保留旧文件名以兼容已启动客户端的加载清单，现负责聊天输入和自绘菜单，不再绘制轮盘。

## 致谢

聊天链接功能改编自 Mathis Becker 的 ControllerCompanion v1.2.4。`ChatLinks.lua`、`LinkSkin.lua`、`LinksMenu.lua` 中包含其代码。Copyright (c) 2026 Mathis Becker，按 [MIT 许可证](LICENSE-ControllerCompanion.txt) 使用和分发。设置窗口复用这些界面组件，布局与手柄操作参考 ControllerCompanion v2.1.0。

ChatCat 的早期手柄交互实验基于 PadPilot 的 [VoiceWheel](https://www.curseforge.com/wow/addons/padpilot-voicewheel)。自 `1.0.0-zhCN.36` 起，ChatCat 重新实现了启动、设置、命令、小地图、轮盘会话和摇杆交互。感谢原作者的启发。本项目为非官方插件，不代表原作者或暴雪。
