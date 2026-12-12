# 游戏美术 AI 方案（青冥问道 · 2026）

## 结论

不要指望一个工具解决全部。稳定出图靠三层：

```
生成层：Seedream 4.0（即梦） 或 Nano Banana Pro
  ↓ 出图
一致性层：多图参考 / 训练 LoRA（Scenario、ComfyUI）
  ↓ 定稿
后期层：抠图、裁切、统一色调（本项目 tools/prep_art.py）
```

## 模型选择

| 方案 | 强在哪 | 弱在哪 | 适合 |
|---|---|---|---|
| **Seedream 4.0**（字节，即梦 / 火山引擎 API） | 4K、单图编辑、多图参考（最多十几张）、原生支持草图/线稿控制、速度快 | 国内平台为主，英文生态弱 | **首选**：立绘、法宝、图标、背景 |
| **Nano Banana Pro / 3**（Google，Gemini） | 多轮编辑一致性极强、指哪改哪、细节准 | 需要能访问 Google 服务 | 反复微调同一张立绘 |
| **FLUX.2 [klein]**（BFL） | 可本地跑、速度效率高 | 需要显卡，手机上跑不动 | 有电脑/服务器时批量出图 |
| **Scenario**（游戏专用平台） | 内置风格训练、素材管理、按项目组织、导出规格 | 订阅制 | 量产后统一风格 |
| Midjourney | 单张审美强 | 角色一致性弱、编辑难 | 概念图、气氛图 |

参考：[Seedream 4.0 发布说明](https://seed.bytedance.com/en/blog/%E4%B8%8D%E6%AD%A2%E4%BC%9A-%E7%94%BB-%E6%9B%B4%E4%BC%9A-%E6%83%B3-seedream-4-0-%E5%9B%BE%E5%83%8F%E5%88%9B%E4%BD%9C%E6%A8%A1%E5%9E%8B%E6%AD%A3%E5%BC%8F%E5%8F%91%E5%B8%83)、
[Nano Banana 2 / Pro 正式可用](https://cloud.google.com/blog/products/ai-machine-learning/nano-banana-2-and-nano-banana-pro-are-generally-available)、
[Nano Banana 3](https://blog.google/intl/zh-tw/products/explore-get-answers/-nano-banana-3/)、
[FLUX.2 klein](https://bfl.ai/blog/flux2-klein-towards-interactive-visual-intelligence)、
[Scenario 价格](https://www.scenario.com/pricing)。

## 每个环节用什么

| 素材 | 工具 | 关键点 |
|---|---|---|
| 主角立绘 | Seedream 4.0，多图参考固定脸 | 先定一张"角色定妆照"，之后每张都带上它做参考 |
| 法宝图标 | Seedream 4.0 单图，白底 | 统一 45° 视角、统一打光方向 |
| 场景背景 | Seedream 4.0 4K | 竖版 9:16，留出上方标题区 |
| UI 边框/纹样 | Recraft（矢量）或 Seedream | 要矢量就别用位图模型 |
| 表情/动作差分 | Nano Banana 多轮编辑 | 在定稿上改，不要重新生成 |

## 一致性怎么做

1. **起步**：Seedream 多图参考（把定妆照 + 服饰参考 + 风格图一起喂）
2. **进阶**：用 20~40 张同角色图训一个 LoRA（Scenario 或 ComfyUI），之后 `LoRA + 固定 seed + 固定提示词前缀`
3. **兜底**：同一张图做局部重绘，别重抽

## 出图规格（本项目）

- 立绘：竖图，透明底或纯白底，人物居中，脚下留 8% 空白
- 图标：1:1，白底，主体占 70%
- 背景：9:16，深色，避免大面积纯黑（会和 UI 糊在一起）

## 提示词模板（仙侠立绘）

```
正面全身立绘，仙侠修真，年轻修士，玄色道袍，长发束髻，闭目打坐，
双手结印于膝前，身后青蓝色灵气漩涡，冷调背光，暖金边缘光，
水墨与CG融合，细腻发丝，衣纹层次清晰，纯白背景，无文字，无边框，
竖构图 9:16，4k
负面：多余手指、畸形、模糊、文字、水印、边框、多个人物
```

## 后期处理（已在本项目里）

```bash
python3 tools/prep_art.py 原图/ -o assets/ --max 1600
```

自动做：识别纯色底 → 转透明（带软边）→ 裁掉空白 → 等比缩放 → 输出 `xxx.png` 和 `xxx_dark.png`（深色底预览，方便检查边缘）。

替换立绘：输出改名为 `assets/avatar.png`，游戏自动加载（`scripts/game.gd` 里已判断）。

## 成本

- 即梦 / 通义万相：有免费额度，重度用开会员
- 火山引擎 / Google API：按张计费，适合批量
- Scenario / Layer：月订阅，适合长期量产

## 版权注意

- 商用前看清平台条款：是否允许商用、是否需要标注 AI 生成
- 别直接模仿在世画师的个人风格
- 生成的定稿建议留工程文件（原图 + 提示词 + seed），方便日后复现
