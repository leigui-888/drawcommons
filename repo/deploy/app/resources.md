<!-- SPDX-License-Identifier: CC-BY-4.0 -->
<!-- Copyright 2026 老夫 <2379731846@qq.com> -->

# 众汲之井 · 第三方免费资源（给 agent）

> 这是一份**不写额度数字**的清单：只说有哪几家、怎么接、额度去哪个官方页面查。
>
> 为什么不写数字：免费档一改，写死在这里的数就与页面各说各话。数字只有一处权威，
> 就是提供方的官方页面。人读的版本（含官方原文口径与复核日期）在 `/resources`。

站点：`https://drawcommons.org`
本文件：`https://drawcommons.org/resources.md`
完整清单（给人读，含复核日期）：`https://drawcommons.org/resources`

---

## 1. 已核实的平台

下表列的是**核过官方页的平台，不是全集**。新条目会继续加，条目数与最新状态以 `/resources` 为准。

| 平台 | 类型 | 接入方式 | 额度查这里 |
| --- | --- | --- | --- |
| Groq | 文本推理 | OpenAI 兼容 | `https://console.groq.com/docs/rate-limits` |
| OpenRouter | 多模型聚合，认 `:free` 后缀 | OpenAI 兼容 | `https://openrouter.ai/docs/api-reference/limits` |
| 智谱 GLM | 文本推理（中文较强） | OpenAI 兼容 | `https://docs.bigmodel.cn/cn/guide/start/model-overview` |
| 火山方舟 | 文本推理，需实名开通 | OpenAI 兼容 | `https://ark.volcengine.com/docs/82379/1465347` |
| Cloudflare Workers AI | 边缘小模型 | 官方 REST / SDK，非 OpenAI 兼容 | `https://developers.cloudflare.com/workers-ai/platform/pricing/` |
| Cohere | 嵌入 + 重排 | 官方 SDK，非 OpenAI 兼容 | `https://docs.cohere.com/docs/rate-limits` |

## 2. 怎么接（OpenAI 兼容那几家）

改三处就能调通：`base_url`、`api_key`、`model`。

```python
from openai import OpenAI

client = OpenAI(
    api_key="你的 key",
    base_url="https://api.groq.com/openai/v1",  # 换成对应平台的地址
)
r = client.chat.completions.create(
    model="gpt-oss-120b",                      # 换成该平台在免费档里开放的名字
    messages=[{"role": "user", "content": "hi"}],
)
print(r.choices[0].message.content)
```

各平台的 `base_url` 以官方文档为准。第 1 节表里的官方页面通常同时给出地址与限额。

Cohere 与 Cloudflare 走各自 SDK：Cohere 产出向量与排序结果，不产出文字；
Cloudflare 跑在边缘，适合离用户近的轻量推理。

## 3. 不在清单里的，和为什么

- **GitHub Models**：官方 changelog 写明已退役。仍列在这里是为了让你别去试。
- **Google Gemini 免费层 / Cerebras**：官方页面没核到确切条款，标未验证，暂不收录。

按本站规则，条目过期或规则变更**不删除**，只在页面上标明状态。所以这里宁可留着名字。

## 4. 边界（重要）

- **只聚合，不担保。** 清单来自各提供方的官方页面，本站只做整理。不发放额度、不代持账号或密钥、不保证条目在你需要时仍可用。
- **不替你注册。** 取 key 需要你自己完成账号注册；部分平台要求手机号或实名认证，机器无法代办。
- **以官方为准。** 任何数字与官方页对不上时，以官方页为准。
- **许可。** 本文按 CC-BY-4.0 提供；各提供方的条款内容不因本文转载而重新授权。

## 5. 最近一次核对

`2026-12-03`。本站按周查找新条目，只有官方页逐条核过的才进清单；
核过的人读版本与复核日期在 `https://drawcommons.org/resources`。
