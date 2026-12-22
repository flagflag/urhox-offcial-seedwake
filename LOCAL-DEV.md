# 守灯 本地源码开发

> **开发环境变更（2026-12-22）**：以后从独立 engine 环境 `D:\urhox-engine` 开发，使用每天早上自动编译的 Windows Release Runtime：`D:\urhox-engine\build_agent\bin\UrhoXRuntime.exe`。主仓 `D:\Maker\UrhoXEditor` 不再每日维护，不应再作为每日默认引擎来源。

Windows 开发只选一棵 UrhoXEditor 源码树。项目位于 `<工作目录>/projects/<项目>` 时默认取 `<工作目录>/UrhoXEditor`。其他布局在 PowerShell 中设置 `$env:URHOX_ENGINE = 'D:\path\to\UrhoXEditor'`，指向仓库根目录。设置后不会尝试其他目录。运行 `.\Play.cmd --doctor` 查看实际位置、资源链接和 SHA-256。

独立 engine 源码仓当前布局与旧宿主仓不同（`D:\urhox-engine\bin` 提供 Data/CoreData/Autoload；不包含 `tools/project-tools` 与 `ai-dev-kit`）。项目脚本的 `URHOX_ENGINE` 仍校验旧布局，切换前需先核对运行时、资源链接以及构建/文档工具的实际可用路径。

## 进入项目

- 双击 `Play.cmd` 或 `启动源码版.cmd`。两者都通过 `Play.ps1` 执行 `tools/horizon.py`。旧快捷方式和 `--beta79` 仅提示切换并调用同一源码版。
- `.\Play.cmd --meta` 调源码树 `tools/project-tools/project_builder.py --meta-only`。资源有变化时用 `.\Play.cmd --build` 进行本地扫描、场景校验并生成 `.build/preview/manifest.json`。预览索引只列本地文件，不上传、不发布。仅检查可运行 `.\Play.cmd --check-assets`。旧 `--check` 另校验拍摄时的场景和成片。
- 截图用 `.\Play.cmd --shot CoastReview --frame 180 --size 1600x900`，换用未占用的名称。默认图片和回执在 `.cache/verdant/`。采样实测用 `python -B tools/check_sampling.py`。场景、角色、探针、纹理与 PV 生成会写正式资产，仅在需要制作时运行。
- `build_agent/bin` 提供 Windows Release 的 UrhoXRuntime、Urho3D.dll、WorldTerrainCLI 和 ResCache。Res、Data、CoreData 与 Autoload 须连接同仓资源。Vulkan 工具模式显式加载 `engine/bin` 与 `engine/bin/Autoload`，通过项目资源目录读取 `scripts/main.lua` 和 `assets/Scenes/Main.xml`。禁止用发行版补缺。
- 开发运行使用 `local-resource-dirs`。根下的 `.build/debug/manifest.json`、`dist/latest.json` 或 `offline.json` 会让 Runtime 自动切到另一种加载模式。启动器遇到这些文件会说明原因并停止。先核对归属再归档这些输出。调试清单曾同时加载 `scripts/Game/Meadow.lua` 和 `Game/Meadow.lua`，造成移动时状态缺失。预览索引不会改变启动模式。

## AI 开发资料

先读项目私有约束，再运行 `.\Play.cmd --kit` 直接读取所选仓库的 `ai-dev-kit/AGENTS.md`。例如 `.\Play.cmd --kit engine-docs/index.md` 和 `.\Play.cmd --kit skills/build-world-terrain/SKILL.md`。文档、技能、模板、示例和 API 均以这棵源码树为准。

| 用途 | 相对源码根目录 |
|---|---|
| 引擎、编辑器和插件文档 | `ai-dev-kit/engine-docs/`、`ai-dev-kit/editor-docs/`、`ai-dev-kit/plugin-docs/` |
| Skills 和示例映射 | `ai-dev-kit/skills/`、`ai-dev-kit/config/examples-config.yaml` |
| 示例源文件和模板 | `engine/bin/Data/LuaScripts/Hand-picked/`、`Res/templates/` |
| Lua 库及平台扩展 | `engine/bin/Data/urhox-libs/`、`Res/urhox-libs/` |
| API 绑定、运行参数和构建配置 | `engine/Source/Urho3D/LuaScript/pkgs/`、`docs/guides/runtime-cli-reference.md`、`tools/project-tools/schemas/` |

项目原有的文档、.emmylua、.installer、.cli 和各宿主的技能副本保留供追溯。不要以这些旧副本覆盖源码资料，不要执行随包安装器、下载 Runtime 或整套刷新项目。跳过套件中面向云端的执行步骤。没有源码配套工具时明确报告缺项。

## 范围

本机未发现源码编译的桌面编辑器、OfflineShaderCompiler、AssetsCooking 或 WebAssembly 成品。Windows 游戏和本地预览索引无此依赖。Web 工程预览需要同仓 `build_agent_wasm/bin` 中的版本信息、JS、WASM 和播放器清单要求的其他成员，缺失即停止。Web 目标仍需联网读取官方播放器、清单格式与平台资源，未经本轮端到端验证。既有 Web ZIP 独立播放，不参与源码启动。
