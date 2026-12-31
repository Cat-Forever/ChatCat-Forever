<img src="ChatCat.png" alt="抱着手柄的蓝猫" width="104" align="right" />

# ChatCat

ChatCat 是《魔兽世界：无限》的手柄聊天插件。你可以用右摇杆切换频道、翻看聊天记录，用十字键编辑草稿，也能从好友列表和队伍浏览器直接密语或邀请玩家。界面支持简体中文和英文，默认跟随客户端，也可在设置中手动切换。

**当前版本：`1.0.0.63`** · [English quick start](#english-quick-start) · [安装与更新](#安装与更新) · [按键速查](#按键速查) · [聊天链接](#聊天链接) · [聊天浏览](#聊天浏览) · [好友和队伍浏览器](#好友和队伍浏览器)

## 安装与更新

1. 退出游戏，下载并解压 [main 分支 ZIP](https://github.com/Cat-Forever/ChatCat-Forever/archive/refs/heads/main.zip)。
2. 在 `_forever_/Interface/AddOns/` 下新建 `ChatCat` 文件夹。复制根目录的 `ChatCat.toc`、全部 10 个 `.lua` 文件、`LICENSE-ControllerCompanion.txt` 和整个 `Textures` 文件夹。
3. 启动游戏，在插件列表中启用 **ChatCat**。非战斗状态下打开聊天输入框，轮盘默认自动出现。

安装后，文件路径应为 `_forever_/Interface/AddOns/ChatCat/ChatCat.toc`。如果插件列表里找不到它，先检查中间是否多了一层 `ChatCat-Forever-main`。

**更新已有的 ChatCat**：替换整个 `AddOns/ChatCat` 文件夹即可。保留 `WTF` 下的存档，原有设置和最近密语会继续使用。旧版固定好友名单保留在存档中，但不再参与排序。

## 按键速查

**短按右摇杆（R3）进入聊天浏览，再短按一次返回原轮盘。** 松开时切换，不需要长按。

| 当前界面 | 右摇杆 | 十字键 | 其他快捷键 |
| --- | --- | --- | --- |
| 频道页、密语页 | 指向选项，回中确认 | ↑ 删除末字，↓ 清空草稿 | R3 浏览 |
| 常用页 | 指向选项，回中确认 | ↑ 删除末字，↓ 清空草稿，← 常用项设置 | R3 浏览 |
| 聊天浏览 | 上拨看旧消息，下拨看新消息，按住加速 | 有发言人提示时：← 密语，→ 邀请，↑ 屏蔽，↓ 举报 | X 回到最新，Y 附近目标，R3 退出浏览 |

例如，想回复刚才发言的人：打开聊天框 → 短按 **R3** → 向上拨右摇杆，直到黄箭头指向那条消息 → 按 **十字键左**。输入框会切到对方的密语，已有草稿不会自动发送。

### LB / RB：切轮盘页或聊天标签

- **频道页、常用页**：按 **LB** 或 **RB** 在两页之间切换，不改变聊天标签。翻页会取消尚未确认的选择。密语页向下拨右摇杆并回中返回。
- **聊天浏览**：按 **LB / RB** 切换到停靠栏中上一个 / 下一个标签，包括自建标签。到两端不循环。切换后继续浏览，手柄光标回到输入框，打完字按 **A** 即可发送。聊天框上的切标签和右摇杆滚动提示只在浏览时显示。

插件只临时接管所需按键，不修改已保存的游戏或 Steam Input 配置。聊天框失焦、关闭轮盘或进入战斗时释放聊天快捷键。如果打开聊天前已按住 R3，先松开再按。

## 聊天轮盘

- **频道页**：从正上方开始，顺时针依次为「说」「队伍」「团队」「公会」「密语」「交易」「寻求组队」「大脚世界频道」。左上找不到大脚世界频道时改为「综合」，图标不变。切换频道只改变输入目标，不发送草稿。
- **常用页**：正上默认打开聊天链接，关闭后可自定义。左下跟随选中的玩家，正下重载，右下 Roll 点（1–100）。其余四格可自定义。
- **草稿编辑**：三个轮盘页都能直接用十字键编辑。按上从末尾删除一个字符，汉字、标点和空格都算；按下清空草稿。按住不会连续删除。

当前不可用的频道会置灰，例如未组队时的「队伍」。插件按频道名称查找编号，不会自动加入频道。需要加入大脚世界频道时，可在原生聊天框输入 `/join 大脚世界频道`。

### 最近密语

在频道页向下拨右摇杆并回中，进入密语轮盘，显示 **7 个最近联系人**。再向下拨右摇杆并回中返回频道页。进入时自动选中最近实际收发过密语的对象；如果没有记录或最新对象尚未确认，不会改选其他人。

指向联系人时，圆心显示全名和最近联系排名。回中后切换密语对象，保留草稿并停留在密语轮盘。选人或编辑草稿不会改变排名，新消息也不会在摇杆选人途中改变目标。

每个角色单独记录最近 7 个不同的角色名或战网昵称（BattleTag），不保存聊天正文，也不从历史消息补录联系人。战网信息尚未加载时最多重试 3 次，按实际收发顺序更新。账号身份冲突时停止切换。

### 常用页与自定义项

在常用页按**十字键左**，或打开 **ChatCat 设置 → 自定义常用项**，可以分别设置正左、左上、右上、正右四格。每格名称最多 5 个字，内容最多 255 字节。配置由同一游戏账号的角色共享。要移除一格，点「清除」后保存。

**「启用聊天链接」默认勾选。** 取消勾选后会多出「正上」一行，可设置第五个常用项。点击「保存常用项」或「保存并预览常用页」后生效。关闭时停止收集新链接，已有记录保留。

重新启用聊天链接只会隐藏正上方已保存的常用项，不会删除内容或「直接发送」设置。再次关闭即可恢复。也可在开启时点「取回原正上项」，把它移到其他空位，确认后保存。

| 「直接发送」 | 摇杆回中后 |
| --- | --- |
| 未勾选（默认） | 常用语追加到草稿；斜杠命令只填入空输入框，等你确认。 |
| 已勾选 | 只向当前频道或密语对象发送这一项，不会连同已有草稿一起发出。命令交由原生聊天框处理，仍受游戏权限限制。 |
| 已勾选且不可更改 | 内置动作直接执行。例如用 `/roll 20` 或 `/roll 1 20` 自定义掷骰范围。 |

例如，名称填「集合」，内容填「我到门口了，等你们」，不勾选「直接发送」，就能在发送前补上地点。用「保存并预览常用页」检查位置时，不会发送消息或执行命令。

操作成功后回到频道页。选中空位或插件检测到失败时，停留在常用页。无法确认发送目标时不会切到其他频道，也不会自动重试。

## 聊天链接

打开聊天框 → 按 **LB / RB** 进入常用页 → 右摇杆指向正上方「聊天链接」并回中。此功能改编自 **ControllerCompanion**，不需要安装原插件。窗口沿用 ChatCat 的语言设置。

- **LB / RB** 切换聊天、物品、任务、专业、拾取、制作六个分类。十字键上下选择、左右翻页，右摇杆上下滚动。
- 选中装备后，链接物品和当前装备的提示框会根据可用空间并排、分列或上下排列。打开分享菜单时暂时隐藏提示框，返回后恢复。
- **A** 打开分享菜单。选择「插入当前草稿」只在光标处插入链接；选择说、队伍、团队、公会、最近的角色密语对象或已加入频道，会直接发送这条链接，不会发出草稿。**B** 返回或关闭。
- **X** 试穿或结束试穿，试穿时左右拨动右摇杆旋转模型。**Y** 隐藏或显示仅在公共频道出现的链接。按键以 Xbox 布局为例。
- 从启用新版开始收集，不读取旧聊天记录或 ControllerCompanion 存档。账号共享最近 200 条聊天链接，拾取和制作各 100 条。保存链接及来源、时间、次数等信息，不保存周围的聊天正文。可在常用项设置中连续点两次「清空链接记录」。

## 聊天浏览

打开聊天框，在任一轮盘页短按 **R3** 进入浏览。黄箭头标记当前消息，新消息不会抢走选中项。右摇杆只能上下浏览，左右拨动不执行操作。

浏览时，聊天框底部只显示以下三项。A 发送、B 返回仍可用，退出浏览后恢复原生提示。以 Xbox / Deck 布局为例：

- **X 回到最新**：跳到当前标签的最新一条，继续浏览。
- **Y 附近目标**：尝试将黄箭头所指消息的发言人设为当前目标。只对附近可选中的角色生效，不发送草稿。不会用战网昵称或不完整的角色名猜测目标。
- **R3 退出浏览**：返回原轮盘页，保留滚动位置和草稿。

识别到其他玩家或战网好友时，聊天框上方显示姓名和可用操作。**只有显示提示条时，ChatCat 才会接管十字键。** 浏览自己的发言、战斗记录、系统消息或无法识别发言人的消息时，只显示黄箭头，十字键仍执行原来的快捷键。空标签页也可短按 R3 返回轮盘。

| 十字键 | 操作 | 结果 |
| --- | --- | --- |
| ← | 密语 | 切换到发言人的密语，保留草稿并返回频道轮盘，不自动发送。 |
| → | 邀请 | 退出聊天，邀请该玩家加入自己的队伍。按住不重复邀请。 |
| ↑ | 屏蔽 | 退出聊天，将角色加入屏蔽列表，不会解除已有屏蔽。战网账号会先弹出原生确认框。 |
| ↓ | 举报 | 退出聊天，打开该条发言的原生举报表单，由你选择原因并提交。过期发言不可举报。 |

插件使用游戏提供的发言人信息，不从聊天正文猜测身份。《无限》的角色全名保留两段名字之间的空格，不附加服务器名。无法核实目标或身份发生变化时，不执行玩家操作。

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

- **轮盘**：取消「跟随原生轮盘布局和配色」后，可单独调整大小、不透明度、颜色和位置。选「预览聊天轮盘」可试用右摇杆或拖动轮盘中心，按 B 退出。预览不会发送消息。列表下方也可重置轮盘、小地图图标和常用项窗口的位置。
- **语言**：在「轮盘语言」切换「跟随客户端」「English」「中文」。选择按账号保存，不修改频道目标、角色名、草稿和自定义常用项。
- **常用项**：非战斗时，选「自定义常用项」或在轮盘常用页按 **十字键左**，直接打开单页编辑器。以下操作适用于编辑器：

| 常用项编辑器（Xbox 布局） | 操作 |
| --- | --- |
| 十字键上下 / 右摇杆上下 | 选择上一行或下一行，自动跳过锁定项 |
| 十字键左右 | 切换列 |
| A | 切换勾选、按下按钮或开始编辑。文字用键盘输入，再按 A 或 B 结束编辑 |
| LT / RT | 跳到上一组 / 下一组 |
| B | 结束输入、退出预览或直接关闭编辑器 |

常用项要按「保存常用项」或「保存并预览常用页」才会写入。取消、关闭窗口或进入战斗会放弃未保存的常用项修改。

- **样式**：频道、常用和密语共用原生八格轮盘，每格 45°。缺少绘制接口时使用插件自带的备用贴图。
- **提示条**：聊天浏览、好友和队伍浏览器沿用原生背包底部的提示样式。姓名与操作分两行居中，按键图标跟随游戏识别的手柄布局。

## English quick start

Copy `ChatCat.toc`, all ten top-level `.lua` files, `LICENSE-ControllerCompanion.txt` and the `Textures` folder into `_forever_/Interface/AddOns/ChatCat/`. Enable ChatCat and open the chat input outside combat.

- **Settings:** In **Game Menu → Options → AddOns**, select **ChatCat** with the D-pad and press **A** to focus the right pane. The minimap cat opens the same page. Use A for toggles and left/right for sliders and choices. Choose **Preview chat wheel** to try the wheel and press B to exit.
- **Editor:** Outside combat, choose **Customize Favorites** or press D-pad left on Favorites. Use LT / RT for groups, the D-pad or right stick to move, left/right to select a field, A to activate and B to close. Type with a keyboard. Save favorites before closing.
- **Language:** Set **Wheel language** (轮盘语言) to Auto, English or Chinese. Your choice applies immediately and is saved for the account.
- **Wheel:** Point the right stick at an item, then release to select. Press **LB** or **RB** to switch between Channels and Favorites. Point down on Channels for the seven most recent whisper contacts, then down again to go back.
- **Favorites:** Up opens Chat Links by default. Uncheck **Enable Chat Links** in Favorites settings to customize a fifth slot (Up), then save. This pauses collection without clearing link history. Re-enabling Chat Links hides your saved top favorite without deleting it. The bottom three slots are Follow (lower left), Reload (down) and Roll (lower right).
- **Chat Links:** Adapted from ControllerCompanion, no separate installation needed. Use LB / RB for tabs, A to choose a destination, X to try on items, Y to filter public channels and B to go back. Inserting adds to the current draft; sending shares just the link. Clear the saved history in Favorites settings.
- **Draft:** On any wheel page, D-pad up deletes the last character and D-pad down clears the draft.
- **Browse:** Tap **R3** to enter or leave. Move the stick up or down to read messages, **LB / RB** to switch chat tabs, **X** to jump to the latest message and **Y** to target the selected speaker if they are nearby. A (Send) and B (Back) still work without prompts. When the action bar appears, use the D-pad: left to whisper, right to invite, up to ignore and down to report.

## 开发与测试

在仓库根目录使用 Lua 5.1 运行：

```sh
lua5.1 tests/wheel.lua
```

入口会一并运行设置导航、聊天链接、语言、好友和轮盘绘制测试。测试模拟聊天框、手柄和界面 API；实际图集、缩放和手柄响应仍需在游戏中检查。

`tools/quick_icons.py` 生成骰子、羽笔卷轴和聊天链接图标。重新生成贴图需要 Python、Pillow 和 NumPy，玩家安装插件不需要这些依赖。

## 致谢

聊天链接功能改编自 Mathis Becker 的 ControllerCompanion v1.2.4。`ChatLinks.lua`、`LinkSkin.lua`、`LinksMenu.lua` 中包含其代码。Copyright (c) 2026 Mathis Becker，按 [MIT 许可证](LICENSE-ControllerCompanion.txt) 使用和分发。设置窗口复用这些界面组件，布局与手柄操作参考 ControllerCompanion v2.1.0。

ChatCat 的早期手柄交互实验基于 PadPilot 的 [VoiceWheel](https://www.curseforge.com/wow/addons/padpilot-voicewheel)。自 `1.0.0-zhCN.36` 起，ChatCat 重新实现了启动、设置、命令、小地图、轮盘会话和摇杆交互。感谢原作者的启发。本项目为非官方插件，不代表原作者或暴雪。
