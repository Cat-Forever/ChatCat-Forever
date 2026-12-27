<img src="ChatCat.png" alt="抱着手柄的蓝猫" width="104" align="right" />

# ChatCat

ChatCat 是《魔兽世界：无限》的手柄聊天插件。你可以用右摇杆切换频道、编辑草稿、翻看聊天记录，也能从好友列表和队伍浏览器直接密语或邀请玩家。界面支持简体中文和英文，默认跟随客户端，也可在设置中手动切换。

**当前版本：`1.0.0.59`** · [English quick start](#english-quick-start) · [安装与更新](#安装与更新) · [按键速查](#按键速查) · [聊天链接](#聊天链接) · [聊天浏览](#聊天浏览) · [好友和队伍浏览器](#好友和队伍浏览器)

## 安装与更新

1. 退出游戏，下载并解压 [main 分支 ZIP](https://github.com/Cat-Forever/ChatCat-Forever/archive/refs/heads/main.zip)。
2. 在 `_forever_/Interface/AddOns/` 下新建 `ChatCat` 文件夹。复制根目录的 `ChatCat.toc`、全部 10 个 `.lua` 文件、`LICENSE-ControllerCompanion.txt` 和整个 `Textures` 文件夹。
3. 启动游戏，在插件列表中启用 **ChatCat**。非战斗状态下打开聊天输入框，轮盘默认自动出现。

安装后，文件路径应为 `_forever_/Interface/AddOns/ChatCat/ChatCat.toc`。如果插件列表里找不到它，先检查中间是否多了一层 `ChatCat-Forever-main`。

**更新已有的 ChatCat**：替换整个 `AddOns/ChatCat` 文件夹即可。保留 `WTF` 下的存档，原有设置和最近密语会继续使用。旧版固定好友名单保留在存档中，但不再参与排序。

## 按键速查

**按下右摇杆就是 R3。** 短按在松开时生效。长按约 0.4 秒进入浏览，松开后再长按一次即可返回。

| 当前界面 | 右摇杆 | 短按 R3 | 长按 R3 |
| --- | --- | --- | --- |
| 频道页、密语页 | 指向选项，回中确认 | 进入草稿编辑 | 进入聊天浏览 |
| 常用页 | 指向选项，回中确认 | 打开常用项设置 | 进入聊天浏览 |
| 草稿编辑 | 向上删除末字，向下清空，回中执行 | 返回轮盘 | 进入聊天浏览 |
| 聊天浏览 | 上拨看旧消息，下拨看新消息，按住加速 | 跳到最新一条，继续浏览 | 返回轮盘，保留滚动位置和草稿 |

例如，想回复刚才发言的人：打开聊天框 → 长按 R3 后松开 → 向上拨右摇杆，直到黄箭头指向那条消息 → 按 **十字键左**。输入框会切到对方的密语，已有草稿不会自动发送。

### LB / RB：切轮盘页或聊天标签

- **频道页、常用页**：按 **LB** 或 **RB** 在两页之间切换，不改变聊天标签。翻页会取消尚未确认的选择。密语页向下返回；编辑时先短按 R3 退出编辑。
- **聊天浏览**：按 **LB / RB** 切换到停靠栏中上一个 / 下一个标签，包括自建标签。到两端不循环。切换后继续浏览，手柄光标回到输入框，打完字按 **A** 即可发送。聊天框上的切标签和右摇杆滚动提示只在浏览时显示。

插件只临时接管所需按键，不修改已保存的游戏或 Steam Input 配置。聊天框失焦、关闭轮盘或进入战斗时释放聊天快捷键。如果打开聊天前已按住 R3，先松开再按。

## 聊天轮盘

- **频道页**：从正上方开始，顺时针依次为「说」「队伍」「团队」「公会」「密语」「交易」「寻求组队」「大脚世界频道」。左上找不到大脚世界频道时改为「综合」，图标不变。切换频道只改变输入目标，不发送草稿。
- **常用页**：正上默认打开聊天链接，关闭后可自定义。左下跟随选中的玩家，正下重载，右下 Roll 点（1–100）。其余四格可自定义。
- **草稿编辑**：短按 R3 后，圆心只显示手柄的原生 R3 图标，上下两格分别是「删除」和「清空」。删除从草稿末尾开始，每次一个字符，汉字、标点和空格都算。

当前不可用的频道会置灰，例如未组队时的「队伍」。插件按频道名称查找编号，不会自动加入频道。需要加入大脚世界频道时，可在原生聊天框输入 `/join 大脚世界频道`。

### 最近密语

从频道页向下进入密语轮盘，显示 **7 个最近联系人**，再向下返回频道页。进入时自动选中最近实际收发过密语的对象；如果没有记录或最新对象尚未确认，不会改选其他人。

指向联系人时，圆心显示全名和最近联系排名。回中后切换密语对象，保留草稿并停留在密语轮盘。选人或编辑草稿不会改变排名，新消息也不会在摇杆选人途中改变目标。

每个角色单独记录最近 7 个不同的角色名或战网昵称（BattleTag），不保存聊天正文，也不从历史消息补录联系人。战网信息尚未加载时最多重试 3 次，按实际收发顺序更新。账号身份冲突时停止切换。

### 常用页与自定义项

在常用页**短按 R3**，或打开 **ChatCat 设置 → 常用项**，可以分别设置正左、左上、右上、正右四格。每格名称最多 5 个字，内容最多 255 字节。配置由同一游戏账号的角色共享。要移除一格，点「清除」后保存。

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

打开聊天框，长按 R3 进入浏览。黄箭头标记当前消息，新消息不会抢走选中项。右摇杆只能上下浏览，左右拨动不执行操作。**短按 R3 回到最新，长按 R3 返回轮盘**，退出时保留当前滚动位置。

识别到其他玩家或战网好友时，聊天框上方显示姓名和可用操作。**只有显示提示条时，ChatCat 才会接管十字键。** 浏览自己的发言、战斗记录、系统消息或无法识别发言人的消息时，只显示黄箭头，十字键仍执行原来的快捷键。空标签页也可长按 R3 返回轮盘。

| 十字键 | 操作 | 结果 |
| --- | --- | --- |
| ← | 密语 | 切换到发言人的密语，保留草稿并返回频道轮盘，不自动发送。 |
| → | 邀请 | 退出聊天，邀请该玩家加入自己的队伍。按住不重复邀请。 |
| ↑ | 屏蔽 | 退出聊天，将角色加入屏蔽列表，不会解除已有屏蔽。战网账号会先弹出原生确认框。 |
| ↓ | 举报 | 退出聊天，打开该条发言的原生举报表单，由你选择原因并提交。过期发言不可举报。 |

插件使用游戏提供的发言人信息，不从聊天正文猜测身份。《无限》的角色全名保留两段名字之间的空格，不附加服务器名。无法核实目标或身份发生变化时，不执行玩家操作。

## 好友和队伍浏览器

在 **社交 → 好友** 或 **队伍查找器 → 队伍浏览器** 中选中一行，窗口正下方就会显示目标姓名和可用操作。无需打开聊天框或长按 R3。仅悬停不会改变目标。

| 选中项 | X 键 | Y 键 |
| --- | --- | --- |
| 在线好友 | 密语好友 | 邀请好友加入自己的队伍 |
| 队伍浏览器 · 个人 | 邀请该玩家 | 保留筛选条件，重新搜索 |
| 队伍浏览器 · 队伍 | 密语队长 | 保留筛选条件，重新搜索 |

上表以 Xbox / Deck 布局为例。PlayStation 对应 **□ / △**，Switch 对应 **X（上）/ Y（左）**。以游戏显示的按键图标为准。

- **好友**：未选中或离线时不占用快捷键。好友可以密语但暂时不能邀请时，仍可使用密语键。邀请战网好友时，必须能确认唯一可组队的在线角色，不会随机选角或改为申请加入对方队伍。
- **队伍浏览器**：取消选择、刷新清空结果、切换标签或关闭窗口后，提示条自动隐藏。密语只打开输入框，不自动发送。要从密语返回队伍查找器，请用 **LT / RT** 切换窗口。插件不接管 **B**，按 B 可能同时关闭聊天和队伍查找器。
- **快捷键范围**：输入文字、打开菜单或进入战斗时，插件释放这些快捷键。邀请受队伍人数和游戏权限限制。

## 界面与设置

非战斗时点击小地图上的蓝猫图标，或打开 **游戏设置 → 插件 → ChatCat → 打开轮盘设置**。也可以在常用页短按 **R3** 直接进入常用项设置。窗口使用游戏原生头像框、任务列表底图和按键提示，不需要安装 ControllerCompanion。

| 设置窗口（Xbox 布局） | 操作 |
| --- | --- |
| 十字键上下 / 右摇杆上下 | 选择上一行或下一行，自动跳过锁定项 |
| 十字键左右 | 调整数值或选项；在常用项中切换列 |
| A | 切换勾选、按下按钮或开始编辑。文字用键盘输入，再按 A 或 B 结束编辑 |
| LB / RB | 切到常规设置 / 常用页，保留未保存的内容 |
| LT / RT | 跳到上一组 / 下一组 |
| B | 退出预览、返回常规设置或关闭窗口 |

常规设置即时生效。常用项要按「保存常用项」或「保存并预览常用页」才会写入。取消、关闭窗口或进入战斗会放弃未保存的常用项修改。

- **语言**：在「常规设置」第一行切换「跟随客户端」「English」「中文」，即时生效，账号共享。默认中文客户端使用简体中文，其他客户端使用英文。切换语言不修改频道目标、角色名、草稿和自定义常用项。
- **轮盘**：默认跟随原生主轮盘的位置、大小和配色。取消「跟随原生主轮盘的位置、大小和配色」后，可拖动预览轮盘，调整缩放、不透明度和选中颜色。
- **样式**：频道、常用和密语共用原生八格轮盘，每格 45°。草稿编辑保留上下半轮。缺少绘制接口时使用插件自带的备用贴图。
- **提示条**：聊天浏览、好友和队伍浏览器沿用原生背包底部的提示样式。姓名与操作分两行居中，按键图标跟随游戏识别的手柄布局。

## English quick start

Copy `ChatCat.toc`, all ten top-level `.lua` files, `LICENSE-ControllerCompanion.txt` and the `Textures` folder into `_forever_/Interface/AddOns/ChatCat/`. Enable ChatCat and open the chat input outside combat.

- **Settings:** Click the minimap cat outside combat, or tap R3 on Favorites. Use LB / RB for tabs, LT / RT for groups, the D-pad or right stick to move, left/right to adjust or select a field, A to activate and B to go back. Type with a keyboard. Save favorites before closing.
- **Language:** The first row of General cycles through Auto, English and Chinese. On a Chinese client, click **语言：跟随客户端** once for English. Your choice applies immediately and is saved for the account.
- **Wheel:** Point the right stick at an item, then release to select. Press **LB** or **RB** to switch between Channels and Favorites. Point down on Channels for the seven most recent whisper contacts, then down again to go back.
- **Favorites:** Up opens Chat Links by default. Uncheck **Enable Chat Links** in Favorites settings to customize a fifth slot (Up), then save. This pauses collection without clearing link history. Re-enabling Chat Links hides your saved top favorite without deleting it. The bottom three slots are Follow (lower left), Reload (down) and Roll (lower right).
- **Chat Links:** Adapted from ControllerCompanion, no separate installation needed. Use LB / RB for tabs, A to choose a destination, X to try on items, Y to filter public channels and B to go back. Inserting adds to the current draft; sending shares just the link. Clear the saved history in Favorites settings.
- **R3:** Tap the right stick button to edit your draft, or to configure custom slots on Favorites. In the editor, up deletes one character and down clears the draft. Tap R3 again to exit.
- **Browse:** Hold R3 to enter or leave. Move the stick up or down to read messages, **LB / RB** to switch chat tabs, and tap R3 for the latest message. When the action bar appears, use the D-pad: left to whisper, right to invite, up to ignore and down to report.

## 开发与测试

在仓库根目录使用 Lua 5.1 运行：

```sh
lua5.1 tests/wheel.lua
```

入口会一并运行设置导航、聊天链接、语言、好友和轮盘绘制测试。测试模拟聊天框、手柄和界面 API；实际图集、缩放和手柄响应仍需在游戏中检查。

`tools/edit_art.py` 生成备用编辑圆心，`tools/quick_icons.py` 生成骰子、羽笔卷轴和聊天链接图标。重新生成贴图需要 Python、Pillow 和 NumPy，玩家安装插件不需要这些依赖。

## 致谢

聊天链接功能改编自 Mathis Becker 的 ControllerCompanion v1.2.4。`ChatLinks.lua`、`LinkSkin.lua`、`LinksMenu.lua` 中包含其代码。Copyright (c) 2026 Mathis Becker，按 [MIT 许可证](LICENSE-ControllerCompanion.txt) 使用和分发。设置窗口复用这些界面组件，布局与手柄操作参考 ControllerCompanion v2.1.0。

ChatCat 的早期手柄交互实验基于 PadPilot 的 [VoiceWheel](https://www.curseforge.com/wow/addons/padpilot-voicewheel)。自 `1.0.0-zhCN.36` 起，ChatCat 重新实现了启动、设置、命令、小地图、轮盘会话和摇杆交互。感谢原作者的启发。本项目为非官方插件，不代表原作者或暴雪。
