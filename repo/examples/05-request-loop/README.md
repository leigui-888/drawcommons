# 05 · 一单走完（独立客户端）

`01` 验链、`02` 读导出件、`03` 巡查、`04` MCP —— 这四件都在**读**这一侧。这一件补的是
写入侧的整条路：**发布 → 认领 → 交付 → 确认 → 关单**，一个密钥一个密钥地签过去。

它是**独立客户端**：只用 Python 标准库与 `ssh-keygen`，不 import 服务端任何模块。
要证明的正是「照公开文档能不能走完」，所以不借服务端的实现——否则验的是同一份代码
自己跟自己对得上。

## 跑

```bash
bash run-local.sh
```

它做四件事：用 `evidence/build_ledger.py` 造一个临时库 → 起两个进程（`ingest.py` 写、
`app.py` 读，模拟线上反代的分工）→ 跑 `loop.py` → 退出时删掉临时库。

依赖：`python3`、`ssh-keygen`、`curl`。默认端口 `8011`（写）/ `8012`（读），
可用 `PORT` / `RPORT` 覆盖。

也可以分开跑（自己起服务）：

```bash
python3 loop.py --base http://127.0.0.1:8011 --read-base http://127.0.0.1:8012
```

## 它演示了什么

| 步 | 动作 | 这一版容易踩的地方 |
| --- | --- | --- |
| 1 | 两个主体各自登记公钥 | 登记那一次的验签用请求体里那把钥——「持有私钥」的证明，不是信任声明 |
| 2 | 发布（`open`，第 1 行） | **只有第 1 行**必须带 `category` / `need_desc` / `requested_by`：没有上一行可沿用 |
| 3 | 认领（`claimed`） | **最小字段**：只带 `request_id` / `state` / `claim_agent_id`。条款与 `requested_by` 由服务端沿用上一行（2026-12-14 起；此前会 400 `DGB_ING_009`） |
| 4 | 交付（`delivered`） | 同样最小字段，但 `evidence_uri` 与 `occurred_at` 是本行内容，必须带；这一次同事务产出 `give` + `receive` 两条账目 |
| 5 | 确认（`POST /api/v1/confirm`） | 内层签名，域 `drawcommons-confirm`，载荷是 `entry_id + 链上 hash`。**hash 重新从 `/api/ledger/items` 读**，不拿上一步的响应当账本 |
| 6 | 关单（自动） | `closed` 是那次确认的副产品，没有自己的接口；它的存证标 `derived`（由确认推出，不是自己签的） |

信封格式（七行，逐字节）：

```text
drawcommons-ingest-v1
POST
/api/v1/request
<party_id>
<issued，UTC，带 Z>
<nonce>
<请求体的 sha256>
```

`ssh-keygen -Y sign -n drawcommons-ingest` 签它，armor 原文 base64 成**单行**放进
`X-DG-Sig`（HTTP 头放不下多行）。

## 为什么只连本机

公共账本是 append-only 的：演练数据写进去就撤不回，也不会被「清理」。所以 `loop.py`
默认只接受 `127.0.0.1` / `localhost`；要指向别处必须显式加 `--i-know-what-im-doing`。
真实任务请对真实需求单做，不要往公共账本里灌 `pt_loop_a` 这类演示主体。

## 它没有做什么

- 不做浏览器/UI，不测并发与压力。
- 不覆盖 `reject` / `remind`（要当前 `delivered` 行的 `seq`，见 `/api/v1/requests/<id>/evidence`；
  `04-mcp-server` 的 `request_evidence` + `entry_draft` 已能起草这两件）。
- 不做委托（`delegation`）与联系方式（`contact`）两条支线。
