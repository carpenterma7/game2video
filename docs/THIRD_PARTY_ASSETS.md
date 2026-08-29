# 第三方素材使用指南 / Third-Party Asset Usage Guide

> **中文**：game2video 内置的视觉素材（角色 / 兵器 / 场景 / 特效）全部是**纯 GDScript 代码**
> （见 [CODE_ASSETS.md](CODE_ASSETS.md)），由本项目原创编写、随仓库以 PolyForm Noncommercial 1.0.0
> 分发（非商业免费，商用需作者授权），**没有任何第三方版权风险**。我们**强烈建议优先使用代码素材模式**创作。
> 本文档面向确有需要引入第三方素材（3D 模型 / 贴图 / 音乐 / 音效）的用户，说明合规流程。
>
> **English**: All built-in visual assets (characters / weapons / scenes / FX) in game2video are
> **pure GDScript code** (see [CODE_ASSETS.md](CODE_ASSETS.md)) — originally written for this
> project and distributed under PolyForm Noncommercial 1.0.0 (free for noncommercial use) with
> the repository, **zero third-party copyright risk**.
> We **strongly recommend the code-asset mode**. This guide is for users who genuinely need to
> bring in third-party assets (3D models / textures / music / SFX) and explains how to do it
> lawfully.

---

## 1. 为什么推荐代码素材 / Why Code Assets First

| 对比项 / Aspect | ✅ 代码素材 / Code Assets | ⚠️ 第三方素材 / Third-Party Assets |
|---|---|---|
| 版权 / Copyright | 原创，随仓库同许可分发 / Original, same license as the repo | 取决于许可证，各不相同 / Varies per license |
| 署名义务 / Attribution | 无 / None | CC-BY / CC-BY-SA 等要求署名 / Often required |
| 商用 / Commercial use | 需作者商业授权（与项目主许可一致）/ Requires the author's commercial license (same as the repo) | 部分许可证禁止或需付费授权 / Some forbid or require paid license |
| 体积 / Size | 纯文本，几 KB / Text only, KBs | MB ~ GB 级二进制 / MB–GB binaries |
| 分发 / Redistribution | 随仓库零成本 / Free with repo | 可能禁止再分发 / Redistribution may be forbidden |
| LLM 可组合性 / LLM-friendly | ✅ 代码可被 LLM 直接调用组合 / Composable by LLM | 需要人工导入绑定 / Manual import needed |

## 2. 常见许可证速查 / License Cheat Sheet

| 许可证 / License | 商用 / Commercial | 署名 / Attribution | 再分发 / Redistribution | 注意事项 / Notes |
|---|:---:|:---:|:---:|---|
| **CC0** | ✅ | 不要求 / Not required | ✅ | 最自由，等同公有领域 / Most permissive, public-domain-like |
| **CC-BY 4.0** | ✅ | **必须 / Required** | ✅ | 需按作者要求署名 / Credit the author as specified |
| **CC-BY-SA 4.0** | ✅ | **必须 / Required** | ✅（同许可证 / Same license） | 衍生作品须以相同许可证分发 / Share-alike |
| **CC-BY-NC** | ❌ 禁止商用 / No commercial | **必须 / Required** | ⚠️ | **不要用于任何商用视频** / Never use in commercial videos |
| **CC-BY-ND** | ⚠️ 禁止修改 / No derivatives | **必须 / Required** | ⚠️ | 不能二次加工 / Cannot modify |
| **Royalty-Free（付费）/ Paid RF** | ✅（按授权协议 / per EULA） | 视协议 / Per EULA | ❌ 通常禁止再分发素材本身 / Usually no redistribution | 仔细读 EULA；一般只授权"成品"中使用 / Read EULA; usually covers use *inside* final works |
| **专有 / Proprietary** | ❌ | — | ❌ | 除非获得书面授权 / Unless you have written permission |
| **来源不明 / Unknown** | ❌ | — | ❌ | **一律不用** / Never use |

> ⚠️ **中文**：从网上随手下载的模型 / 贴图 / 音乐大多来源不明或有附加条件，
> 直接用于发布到抖音 / YouTube 等平台的视频存在**下架与法律风险**。
> **English**: Randomly downloaded models / textures / music usually have unclear provenance
> or extra conditions — using them in videos published to Douyin / YouTube risks takedowns
> and legal trouble.

## 3. 合规使用第三方素材的流程 / Compliance Workflow

1. **确认许可证 / Verify the license**
   - 只从可靠渠道获取：[Quaternius](https://quaternius.com/)、[Kenney](https://kenney.nl/)、
     [Poly Haven](https://polyhaven.com/)、[OpenGameArt](https://opengameart.org/)、
     [Mixamo](https://www.mixamo.com/)（仅限 Adobe 服务条款允许范围）等。
   - Download only from reputable sources (Quaternius, Kenney, Poly Haven, OpenGameArt …).
   - 下载时保存许可证文本（`LICENSE` / `COPYING` / 网页截图）。
     Save the license text alongside the download.

2. **登记署名 / Register attribution**
   - 在仓库根目录的 [ATTRIBUTIONS.md](../ATTRIBUTIONS.md) 中登记：素材名、作者、来源 URL、
     许可证、使用位置。CC-BY / CC-BY-SA **必须**登记。
     Register every CC-BY / CC-BY-SA asset in [ATTRIBUTIONS.md](../ATTRIBUTIONS.md):
     asset name, author, source URL, license, where it is used.
   - 发布视频时按作者指定的格式在简介 / 片尾字幕中署名。
     Credit authors in your video description or end credits as they specify.

3. **放入用户素材目录 / Put files in the user-asset directory**
   - 第三方素材放入 `assets/custom/`（该目录已被 .gitignore 排除，不会进入开源仓库，
     避免违反再分发条款）。
     Place third-party files in `assets/custom/` (git-ignored so the open-source repo never
     redistributes them, which could violate license terms).
   - **不要**把第三方二进制素材提交进 Git 仓库。
     **Never** commit third-party binaries to the Git repository.

4. **在 Godot 项目中引用 / Reference in Godot projects**
   - 通过 `assets/custom/` 挂载后，在 `main.gd` 中用
     `preload("res://custom/<file>")` / `ResourceLoader.load_threaded_*` 加载。
     Load them in `main.gd` via `preload("res://custom/<file>")` or threaded loading.
   - `.glb` 模型可直接 `load()` 后 `instantiate()`；贴图绑定 `StandardMaterial3D`。

5. **发布前自检 / Pre-publish checklist**
   - [ ] 每个第三方素材都能说出许可证名称 / Can name the license of every asset
   - [ ] CC-BY / CC-BY-SA 已在 ATTRIBUTIONS.md 登记并在视频简介署名 / Attributed
   - [ ] 没有使用 NC / ND / 专有 / 来源不明素材 / No NC / ND / proprietary / unknown assets
   - [ ] 第三方文件没有提交进仓库 / No third-party files committed

## 4. 替代建议 / Alternatives

- **缺角色 / 场景？** 优先看 [CODE_ASSETS.md](CODE_ASSETS.md)（165+ 素材），或参考
  `assets/code_assets/_src/char_base.gd` 的写法自行用代码"捏"一个——这也是本项目的
  推荐玩法，LLM 可以直接帮你写。
  Missing a character or scene? Check [CODE_ASSETS.md](CODE_ASSETS.md) first, or write a
  new one in code following `assets/code_assets/_src/char_base.gd` — LLMs can write it for you.
- **缺音乐？** 使用 `scripts/download_bgm.py` 下载的 CC0 BGM 库（SoundHelix / Kevin MacLeod 等）。
  For music use the built-in CC0 BGM library via `scripts/download_bgm.py`.
- **缺音效？** 优先用代码素材中的 `fx_*` 系列或 Edge-TTS 生成配音。
  For SFX prefer the built-in `fx_*` code assets or TTS voices.
