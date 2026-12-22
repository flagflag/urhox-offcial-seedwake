# 守灯 · KEEP THE LIGHT

![守灯 · 春汛之夜](docs/captures/M6/DockTitle.png)

春汛之夜，父亲的红帆停在断桥外。短笛响了三声。往常，母亲总会让灯塔闪三下。今晚，整片海峡一盏灯也没亮。

你是小满。母亲最后一班岗的记录沉在海底，分藏在两座观测站里。你得弄清她为什么没闪灯回应，才能把船带回家。

![断桥外等候闪灯回应的红帆](docs/captures/M6/HomewardSail.jpg)

## 启程

实机画面：[双帆开闸](docs/captures/M6/VoyageGate.png) · [西站借泡](docs/captures/M6/VoyageWest.png) · [东站借光](docs/captures/M6/VoyageEast.png) · [侧廊借力](docs/captures/M7/TideRelay.jpg) · [暗河出口](docs/captures/M6/VoyageRise.png) · [东舷踏灯](docs/captures/M7/TideStep.jpg) · [闪灯回应](docs/captures/M6/VoyageReply.png)

**Windows 源码版**　准备支持 Vulkan 的显卡、Python 3.12 与已编译的 UrhoXEditor 源码树。仓库包含游戏脚本、场景和烘焙资源，无需重新烘焙。默认从工程根目录的 `../../UrhoXEditor` 读取工具。其他目录布局可设置 `URHOX_ENGINE` 指向源码根目录，详见 [本地开发指引](LOCAL-DEV.md)。

双击 [Play.cmd](Play.cmd) 或 [启动源码版.cmd](启动源码版.cmd) 即可进入游戏。首次着色器编译需要一点时间，等「白穗测风」出现。旧快捷方式 `Play-beta79.cmd` 和参数 `--beta79` 会提示已切换，始终运行同一源码版。缺少配套工具时直接报出路径。

M6 的[海岸植被与披风](docs/captures/M6/M6Bound_Levee.png)和[逆光发丝](docs/captures/M6/M6Bound_Sunward.png)已并入根目录工程。日常修改使用 `scripts/`、`assets/` 和 `tools/`；[迭代记录](docs/captures/M6/GroveAB.json)、历史视频和已构建的 Web 包不参与本地场景加载。

运行 `.\Play.cmd --doctor` 核对工具和资源路径，`.\Play.cmd --build` 构建本地预览索引并检查场景，`.\Play.cmd --check-assets` 只读检查游戏资产。修改运行时纹理配方后重启游戏即可。地表和断桥的离线贴图按[程序化制作入口](#程序化制作入口)分别重烘。

**在 Windows 上用浏览器试玩**：如果拿到的是 Web 候选 ZIP，请完整解压到空目录，双击其中的 `PlayWeb.cmd`。需要 Python 3、网络和支持 WebGPU 的桌面 Chrome 或 Edge，不需要编辑器。保持命令窗口打开，等场景预热约一分钟。看到望船岬后点击画面，按 W 前进，跟随当前版本的画面提示。退出时关闭命令窗口。

工程目录的 [PlayWeb.cmd](PlayWeb.cmd) 用源码构建器准备预览，要求同仓 `build_agent_wasm/bin` 已生成配套 Web Runtime，缺失时停止。本次 Windows 环境缺此构建。浏览器目标仍需联网获取官方播放器、清单模板及平台依赖。下列 Web 操作均需先满足这些条件。

**在自己的 Tailscale 网络里试玩**：主机连上已启用 HTTPS 的 Tailscale 后，在工程根目录运行 `python -B -u -X utf8 tools\web_preview.py --tailnet`。等终端显示 `Available within your tailnet`，复制 `Private playtest` 后的完整网址，在有权访问主机 8443 端口的设备上打开。只提供客户端和网页运行时，不上传到发行平台。主机和命令需保持运行，按 Ctrl+C 停止。修改资产后重启命令会重新构建；保留本机 `.amp/in/vh-playtest.key` 即可沿用同一网址。请勿公开此文件或链接。

**准备 Web 构建目录**：运行 `python -B -X utf8 tools\web_release.py --directory`。脚本检查资源完整性，输出包含 `.project/project.json` 和 `dist/` 的独立目录，供官方上传器读取。保留其中的 `web-runtime/`，编辑器重新构建会清空版本目录并换回未修复的引擎入口。省略 `--directory` 则生成本机试玩 ZIP。两种方式均不上传。

| 动作 | 键鼠 |
|---|---|
| 移动、环顾 | WASD、鼠标 |
| 步行 | 按住 V + WASD，松开 V 恢复跑步 |
| 蹲行、起身 | C |
| 跳跃、上浮 | 空格 |
| 冲刺、骑乘加速、下潜 | 按住 Shift |
| 滑铲 | 跑动时点按 Shift，或高速奔跑中按 C |
| 上鞍、扬帆、取芯、开主阀、嵌灯 | E |
| 西站借泡、侧廊蓄力、暗河出口上浮 | 松开移动、下潜和上浮键，停一拍 |
| 东站借光 | 横游穿过银鱼群，可分几次游完 |
| 西舷蓄水、东舷踏灯 | 在大圆灯上站稳、走过三盏小灯 |
| 追踪野花、切回主线 | Q |
| 野外写生 | 徒步或潜泳时按住鼠标右键，让机械兽在画面中央停留片刻 |
| 可选的陆地野花册 | F 唤醒，靠近后按 E 采粉 |
| 返回最近落脚点，终章看向信标 | R |
| 暂停、打开守灯手记、恢复鼠标 | Esc |
| 渲染与美术检视台、自由相机 | Tab、F9 |

## 为回港的船点灯

**主线不用打开手记。** 顺利走完只需按 5 次 E，其中水下只有取灯芯这一次。两封信都会自动收好。

**望船岬**　开场可以看完红帆的镜头，也可以直接移动。沿白穗走约 5 米测定风向，朝红白双帆靠近，帆鹿会主动迎上来。靠近鞍座按 E 上鞍，沿桥直行。听到钳响也不用躲，响钳会让路。

桥上有两对雾钟。骑着帆鹿按住 Shift 疾驰穿过，钟圈会转青，海面会传来一声短笛。每敲响一对，就多一条小艇跟着红帆归港。慢骑、不敲钟也能通关。靠近闸心按 E 扬帆，停稳也能开闸。到桥头会自动下鞍，可以直接走入海，也可以跳下去。

![穿过第二对雾钟，两圈青光亮起](docs/captures/M6/HomewardBells.jpg)

**海底旧站**　入水时先松开冲刺键，再按住 Shift 下潜。松开后可以悬停，按空格上浮。两个观测站任选先后。

- 西站借泡：在金色铜壳旁的泡泡鱼中间停一拍。它们会用气泡托起记录器，听听里面的三声短笛。
- 东站借光：横游穿过铜壳前的银鱼群，灯鳐会顺着你游过的地方照亮三道铜肋。漏了一段就游回来，已亮的灯不会熄灭。

![泡泡鱼在铜壳旁吐出气泡](docs/captures/M6/VoyageWest.png)

横渡两站之间的断拱，上层可以借流加速。也可以潜下去，从三簇管珊瑚上方游过。每一簇第一次发声时，都会送你一颗小灯。取芯和闪灯回应时，你会再听到自己游出的旋律。不凑齐也能通关。首次穿过中段时选择的水层，会在第二封信和闪灯回应时留下灯鳐印或气泡印。

**灯室与暗河**　提前游进展厅，没收到信的那一侧会有光沿着展柜往回跑。两封信收齐后，跟着光游到航图前，靠近铜环按 E 取走灯芯。从巨屏左边或右边绕过去都行。

等泡泡鱼跟上来，试试松手停一拍。它们会围过来鼓起肚子。这时朝想去的方向划水，鱼群会送你一程，松开就减速。也可以一直按平常的速度游。

![停下来等泡泡鱼围拢，下一次划水就能借力](docs/captures/M7/TideRelay.jpg)

沿蓝灯游过三座泵。第二座泵上层快、下层缓。出了最后一座泵，松开移动键停一拍，鱼群会托你上浮。也可以直接按住空格，朝金色灯带游上岸。

![鱼群接力穿过暗河](docs/captures/M6/VoyagePumps.png)

**山腹铸厂**　在主进水阀旁按 E，走出地面刻度圈。人在圈内时泵站会等你，没有倒计时。先收到哪边的信，哪一侧的地灯就先亮。

- 西舷：像在西站借泡一样，走上大圆灯，松手站稳一拍。
- 东舷：像横穿东站的鱼群一样，走过三盏小灯。先踩哪一盏都行，漏了就折返，不用跳。

![西舷的灯绕着脚边蓄水](docs/captures/M7/TideStill.jpg)

![东舷的三盏灯，踩过的灯会飞向阀门](docs/captures/M7/TideStep.jpg)

**双月升起**　三盏胸灯都亮后，铁蟹让出航道。到主轴下的灯座按 E 嵌入灯芯，走到圆台中央自动上升。100 座灯塔亮起后，按 E 用三次闪光回应父亲的船，或静静等船入港。再听一次短笛，留意它跟开场有什么不同。只有在 Esc 手记里两次确认「重新启程」才会清空旅程。

![两对雾钟都敲响后，红帆带着两条小艇进港](docs/captures/M6/HomewardFleet.jpg)

## 野花册与守灯手记

五种野花都可以跳过。按 Q 可以追踪附近的野花。水下也可以直接跟着漂走的光点游，靠近花心会自动写生。留意花旁的光点，它们会拼出[帆影](docs/captures/M7/TideSail.jpg)或[双月](docs/captures/M7/TideMoons.jpg)。陆地野花在约 20 米内按 F 唤醒，再靠近花心按 E 采粉。收入野花册的花会在终章的升降台上开放。

按 Esc 打开**守灯手记**。W / S 切换野花册、海底来信和操作指南，A / D 翻页，也可以直接点页签。选中本区未采集的花按 Q，会合上手记并指向这株花。再次按 Q 返回主线。手记可重读两封信和泵站值班簿，回到落脚点会保留本次旅程的收集进度。

![从东站走上层水路，西站来信盖上了灯鳐印](docs/captures/M6/HomewardLetter.jpg)

| 野花册 | 寻找位置 |
|---|---|
| 二月兰、风葵 | 启程时转身，沿身后的花坡与山脊寻找。骑上帆鹿之前返回银芒丛 |
| 海灯花 | 沉没展厅以西，穿过西侧观测站后方两根穹顶基座之间的缺口，潜到约 10 米深 |
| 紫珊瑚 | 拿到灯芯后，从巨屏右边出去，贴着外墙绕到东边的海带林 |
| 炉心花 | 三阀泄压后，在启动升降台前去炼铸厅西侧的炉口找一朵红花 |

## 检视与重玩

Tab 打开检视台后，可以拖动时间、预览天气、对照渲染通道。右侧的「机械兽图鉴」可以转动模型，切换自然姿态和行为观察。按住鼠标右键在野外写生，分别记录帆鹿、灯鳐和铁蟹。建议在上鞍前写生帆鹿。

「复位闸门与机械兽」会保留泄压进度、野花册、图鉴与已读记录。若在门洞内操作，会回到桥上的安全位置。F9 切入自由相机后，用空格或鼠标右键升降、Shift 加速、滚轮调焦。再次按 F9 回到角色。Esc 菜单可回落脚点、重新启程或退出。落脚点只在本次旅程内有效。重新启程会清空本轮进度。

展厅屏幕会把原生解码的 180 帧影像缓存在显存中，按原有 30 fps 循环播放。帧数据占约 633 MiB。需要降低显存占用时用 `.\Play.cmd -vh-loopcache=0` 直接解码循环。首次解码和连续上传的开销会因机器而异。

## 实机短片

仓库提供录制工具，不附带历史成片。录制后在 `docs/pv/` 查看 `PV_4K_60fps_Master.mp4`、`PV_1080p_60fps_Share.mp4`（各 75 秒）和 `PV_Vertical_15s_Highlight.mp4`（9∶16，15 秒）。

三版均为 60 fps。观看成片不需要安装引擎。新版导演版《三声回响》用 13 个机位重演引航主线：从泡泡鱼与灯鳐的水下近景切到白穗测风、双帆开闸，再随她跃海，穿过双站取回灯芯。鱼群的三声回响在东舷踏灯与片尾百灯中重现。片名在升灯后出现，片中不插播白模或拆甲演示。导演版按镜头调度角色，不是连续操作录像。


- **重新录制**　双击启动后按 Tab，点「录制实机 PV」，或在根目录运行 `.\Play.cmd --record-pv`。录制会结束当前游玩，读取本地场景和资产。请保留启动器窗口，让录制、转码和检查一并完成。所有版本检查通过后才开始替换文件。缺少部分版本、缺少记录或旧成片的 SHA-256 已变时会暂停。
- **所需空间**　C 盘预留 121 GB 可用空间。4,500 帧原生 3840×2160 无损帧占约 112 GB。录制成功会清理该次缓存。固定步长为 1/60 秒，实际耗时随机器而变。
- **制作环境**　使用本地源码版 Runtime、Python 3.12、NumPy、SciPy、psutil 和 PATH 中的 FFmpeg 9.0、ffprobe。程序从 SoundSynth 导出分轨，每帧对应 800 个 48 kHz 采样点。竖屏版重新选取焦点，保留原始纵向视野，另编 15 秒配乐。
- **核对**　录制成功后，运行 `.\Play.cmd --check` 或 `.\Play.ps1 --check` 可在本机只读核对场景依赖、地形和三版视频。它会比对拍摄时的项目指纹，提示录制后是否改过场景或制作源。`docs/pv/Projection.json` 记录片源、事件帧、声轨、编码参数、逐帧检查和成片哈希。要比对原始声音和画面，可在录制命令追加 `--keep-rushes` 并运行 `python -B tools/cutcheck.py --full --vmaf`。`--full` 另取逐帧完整像素指纹，并比对整轨和每半秒起算的一秒音频窗。`--vmaf` 会追加分享版与全部 4,500 张原始画面的对照。保留模式会留下当次临时帧供检查，默认模式更适合日常使用。

## 程序化制作入口

游玩和录制使用已烘焙的 [Yulan.mdl](assets/Models/Yulan.mdl)。头脸、眉睫、雀斑和琥珀眼来自原版 V6，使用原配的[皮肤](assets/Materials/YulanSkin.xml)和[眼睛](assets/Materials/YulanIris.xml)材质贴图。衣装、发辫和玉兰簪保留 V7。只有重新制作模型时才需要本地的 V6 和 V7 高模原件。

要换回整套 [Neris.mdl](assets/Models/Neris.mdl)，将 [Diver.lua](scripts/_proc/Diver.lua) 的 `outfit` 设为 `"Neris"`，在已有 `Neris.skin` 缓存的情况下运行 `python -B tools/neris.py outfit`。这一步只替换场景里的主角并同步预制体。

下列操作会重建对应的项目文件，仅在修改制作源时执行。所有命令均从根目录运行，脚本位于 [scripts/_proc](scripts/_proc)。角色重绑需要 Pillow、Numba、Blender 5.2 和未随仓库分发的 `.cache/tripo/Neris_Tripo_H35.glb` 原件。首次 `--bake` 如果没有 `Neris.skin` 缓存，也会触发重绑并检查原件的 SHA-256。

| 制作内容 | 入口与次序 |
|---|---|
| 真实地形、海床与开洞 | `python -B scripts/_proc/Coast.py` 内部调用 WorldTerrainCLI。再运行 `python -B scripts/_proc/Habitat.py` 重建种植点与林下遮蔽、银芒远景覆盖图。只再生覆盖图可加 `--cover-only` |
| 土路、草地、岩壁和潮滩 | 修改 [Strata.lua](scripts/_proc/Strata.lua) 或 [Headland.xml](assets/Materials/Headland.xml) 的 `WTDetail` 首值后，运行 `python -B tools/tideforge.py --strata`。源码版按地面实际尺寸生成纹理，Pillow 打包成 [八张贴图](assets/Textures/Strata)。重启游戏即可，不用重建地形或场景。`Coast.py` 不再覆盖这些贴图 |
| 断桥与机械兽的金属、釉面 | 修改 [Tideforge.lua](scripts/_proc/Tideforge.lua) 后运行 `python -B tools/tideforge.py`，用源码版 TextureBaker Graph 和 Pillow 写入 [九张贴图](assets/Textures/Tideforge)，并用同仓构建器补齐元数据。机械兽按自身 UV 读取釉面和铜材，磨损会随关节运动。无需重烘场景，游戏直接读取成图 |
| 榕树、棕榈和林下蕉叶 | `python -B tools/tideforge.py --bark` 用源码版生成树皮与地衣。`python -B scripts/_proc/Foliage.py` 用 NumPy、SciPy 和 Pillow 生成叶色、法线、透光和粗糙度贴图。两步可独立执行，重启游戏即可。只有修改 [树形](scripts/_proc/Woodland.lua) 时才需要按下方场景流程重建模型和林地边界 |
| 星空、体积云、粒子、展厅影像 | 分别运行 `scripts/_proc/` 中的 `SkyNoise.py`、`Westerly.py`、`Squall.py`、`Transmission.py` |
| 人物与动作 | `.\.Play.cmd --tailor --bake` 从 H3.5 原件生成分区 PBR、119 根骨骼和 18 段动作，再按 `outfit` 重建场景。选择 `Yulan` 时复用已烘焙的玉兰模型，重新适配 V6 和 V7 原件的步骤见 [yulan.py](tools/yulan.py) |
| 场景与通用模型 | `.\Play.cmd --bake` 运行 `Bake.lua`，写入 `assets/Scenes/Main.xml`、模型和关联元数据 |
| 红帆、船队与雾钟 | 场景烘焙时由 [Packet.lua](scripts/_proc/Packet.lua) 生成船体、帆具、吊架、雾钟和光圈。帆布色纹和风摆见 [Suncloth.shader](assets/Shaders/BLGL/Suncloth.shader)。[Homeward.lua](scripts/Game/Homeward.lua) 在游戏中按船首尾的实时浪高、敲钟次数与灯塔进度驱动同一支船队 |
| 景物反射 | 场景稳定后用 `.\Play.cmd --survey-probes` 采集三处 HDR 六面图并预滤波。结果写入 `assets/Reflections` |
| UUID 校验与补齐 | `.\Play.cmd --meta` 只调用指定版本的 `project_builder.py --meta-only` |

### 小满的原版蒙皮与共用步态

当前 18 段动作共用 119 根骨骼。行走和潜行的双步周期分别为 0.78 秒和 0.72 秒，移速仍为每秒 1.70 米和 1.72 米。蹲下时左手移向披风扣，骑乘、持弓和松弦各用独立的手指姿势。下方影像与检测数据记录的是早期原版蒙皮，不代表当前动作。

[原版与优化版左右对比](docs/captures/M5/NerisCompare.mp4) · [四套步态对比图](docs/captures/M5/NerisCompare.jpg)

左侧为重绑前的角色，右侧为优化版。两边用相同机位和速度跑同一段山路，保留各自的步频。前 10 秒依次是走路、小跑、冲刺和潜行，最后 4 秒以 0.25 倍速回放冲刺，可观察屈肘摆臂与脚掌着地。

[四套步态实拍](docs/captures/M5/NerisTrail.mp4) · [18 段动作图](docs/captures/M5/NerisPoses.jpg) · [蒙皮和接触检测](docs/captures/M5/NerisMotion.json)

Blender 在原网格上绑定骨骼，使用多姿势约束调整肩、肘、髋和衣物接缝的权重，再通过 `Neris.skin` 写入原生 MDL。[Motion.py](scripts/_proc/atelier/Motion.py) 读取 `tools/neris_expedition.npz` 中的 make-motion 拟合数据，按 82% 散步和 18% 快走混合行走与潜行的上身动作，脚掌着地和滚动单独求解。小跑混合这套数据与 CMU 动捕，冲刺沿用 CMU 动捕。

游玩只读烘焙好的 `.ani`。要重新生成 `tools/neris_strides.npz` 中的 [CMU Graphics Lab 动捕](https://mocap.cs.cmu.edu/)（NSF #0196217）拟合数据，将 [16.asf](https://mocap.cs.cmu.edu/subjects/16/16.asf)、[16_15.amc](https://mocap.cs.cmu.edu/subjects/16/16_15.amc)、[16_35.amc](https://mocap.cs.cmu.edu/subjects/16/16_35.amc)、[09.asf](https://mocap.cs.cmu.edu/subjects/09/09.asf)、[09_01.amc](https://mocap.cs.cmu.edu/subjects/09/09_01.amc) 放进 `.cache/mocap/`，先运行 `python -B tools/neris_mocap.py .cache/mocap`，再按上表重建人物。[CMU 使用说明](https://mocap.cs.cmu.edu/faqs.php)允许复制、修改和再分发数据。

用 `python -B tools/neris.py light --tag Gallery --width 3840` 逐机位拍摄。下列前四条命令分别记录当前角色的原地动作、转身、实际上下坐骑和山路匀速移动。最后一条检查器只适用于 H3.5 整套原装网格，须先换回 `Neris` 再录制四组动作。每次复测选用新标签，在最后一条中按相同顺序引用。

```powershell
python -B tools/neris.py cycle --tag Steps
python -B tools/neris.py turn --tag Turns
python -B tools/neris.py ride --tag Outrider
python -B tools/neris.py trail --tag Footfalls
python -B tools/neris_check.py Steps Turns Outrider Footfalls
```

检查器读取渲染后的骨骼矩阵、工程内两个 MDL、三张角色贴图及原始 GLB，报告位于 `.cache/verdant/Steps-motion.json`。`mid_stance` 用原地动作估算支撑中段的前后速度误差；`trail` 在场景内按目标速度直线移动根节点，测量同一阶段脚踝在世界水平面上的速度，并检查发辫、披风、衣摆和前臂的穿插。两项均不代表整步滑动距离或玩家急转表现。[角色动作图](docs/captures/M5_Hero/Rig_18.jpg)和[检测记录](docs/captures/M5_Hero/Motion_Tripo.json)已随角色更新，重绑前的表现见上方左右对比。

本地制作档案另存于 `docs/FINAL_REPORT.md`、`docs/STATUS.json`、`docs/BLOCKERS.md` 和 `TASK_BRIEF.md`，不随公开仓库分发。
