# README

# 众汲之井 2.0 · 仓库许可归属

> **本 README 回答两件事**：这个仓库里的东西你能不能合法用、按什么条件用；以及**从哪里开始用**。
> 十分钟上手在 [`examples/README.md`](examples/README.md)，四个能直接跑起来的示例在 `examples/`。
> 当前是 beta（协议 v2.2-r1 公示中、未生效）。账本里是结构验证样例与一单系统联调，条数以 `/ledger` 页为准——不在这里写死，写死就会过期。

## 1. 你要的东西在哪

| 你想做什么 | 看哪个目录 | 许可 | 你需要做什么 |
| --- | --- | --- | --- |
| **十分钟接入，先跑起来** | `examples/`（先读 `examples/README.md`） | Apache-2.0 | 保留版权与许可声明 |
| 用代码起一套服务 | `src/` | Apache-2.0 | 保留版权与许可声明、NOTICE |
| 照原样部署线上那套账本服务 | `deploy/` | Apache-2.0 | 保留版权与许可声明、NOTICE |
| 实现本项目的接口/schema | `spec/`（**先读 `spec/README.md`**：一份条目规范，不含金额字段） | **CC0-1.0** | **什么都不用做** |
| 拿资源清单做自己的应用 | `data/` | CC-BY-4.0 | 署名 |
| **不信我们，自己验一遍** | `../REPRODUCE.md`（仓库根） | — | 三条判据，无需联网与凭据 |
| 转载或改写文档 | `repo/*.md`（`docs/` 为预留路径，当前无此目录） | CC-BY-SA-4.0 | 署名 + 改编同样开放 |
| 说"我们兼容众汲之井" | — | 见 `TRADEMARK.md` | 遵守认证条件（免费、公开、不拒绝合规申请） |

## 2. 许可归属表（逐文件，机器可读）

第一列是路径模式，按**从上到下第一个匹配**生效。新增目录必须在此表登记，否则 CI 判"无许可归属"。

```licenses
licenses/SOURCES.md             CC-BY-SA-4.0
LICENSE*                        NOASSERTION
DCO                             CC-BY-SA-4.0
NOTICE                          CC-BY-SA-4.0
CONTRIBUTING.md                 CC-BY-SA-4.0
CREDITS.md                      CC-BY-SA-4.0
credits.json*                   CC-BY-SA-4.0
REVIEWS.md                      CC-BY-SA-4.0
reviews.json*                   CC-BY-SA-4.0
allowed_signers*                CC0-1.0
MANIFEST.sha256                 CC0-1.0
README.md                       CC-BY-SA-4.0
TRADEMARK.md                    CC-BY-SA-4.0
src/**                          Apache-2.0
examples/index.html             CC-BY-SA-4.0
examples/README.md              CC-BY-SA-4.0
examples/**/*.md                CC-BY-SA-4.0
examples/**/*.py                Apache-2.0
examples/**/*.mjs               Apache-2.0
examples/**/*.sh                Apache-2.0
examples/**/*.toml              Apache-2.0
examples/**/*.json              Apache-2.0
examples/**/*.license           Apache-2.0
scripts/**                      Apache-2.0
deploy/app/data/**              CC-BY-4.0
deploy/**                       Apache-2.0
spec/**                         CC0-1.0
data/**                         CC-BY-4.0
docs/**                         CC-BY-SA-4.0
```

四条约定：

1. **`LICENSE*` 判 `NOASSERTION`**：许可文本本身不是被许可的作品，不该被自己的条款覆盖。
2. **规范目录一律 CC0**，不接受例外。若某个 `spec/` 文件需要 CC-BY-SA，它就不该放在 `spec/`。
3. **不允许 `CC-BY-NC`、`CC-BY-ND`、`GPL`、`AGPL` 出现在任何一格**。出现即视为许可缺陷，
按 `CONTRIBUTING.md` §5 处理。
4. **`docs/` 与 `data/` 是预留路径。** 表里为它们预置了许可，但当前仓库**尚无这两个目录**
（现有文档在 `repo/` 根下的 `.md`，现有数据在 `repo/deploy/app/data/`）。新增目录仍须按第一条
在本表登记——预置许可不等于预置目录。

> **本表只覆盖 `repo/` 这棵授权树。** 仓库根下的 `spec/ddl_w4.sql` 与 `evidence/*.py`
> 不在表内（它们位于授权树之外），其许可由**文件头 SPDX 声明**给出：根 `spec/` 为
> `CC0-1.0`、`evidence/` 为 `Apache-2.0`。`repo_lint.py` 的 R11 逐文件核对这两处的头，
> 值不符与缺失都会报红。改这两处的许可等于改许可决定，须同步本表、`NOTICE` 与 R11 的
> `TOP_DIRS`。

## 3. 文件头规则

| 文件类型 | 要求 | 示例 |
| --- | --- | --- |
| `.py` `.sh` `.yaml` | 前 3 行内 `SPDX-License-Identifier:` + 版权行 | `src/ledger_hash.py` |
| `.json` 等无法写注释的格式 | 同名 `.license` 伴生文件 | `spec/entry.schema.json.license` |
| `.md` | 以归属表为准，不强制头 | — |

JSON 不能写注释，这不是可以通融的技术细节：**没有伴生文件，一个 .json 文件就没有许可归属**，而"没有归属"在法律上等于"保留所有权利"。本仓库用 **5 个**伴生文件解决这个问题：`spec/entry.schema.json.license`、`spec/request.schema.json.license`、`credits.json.license`、`reviews.json.license`、`examples/04-mcp-server/server.json.license`，一个 JSON 一个，缺一即有文件没有归属。

## 4. 名称与许可分离

**代码/规范/数据的许可，不包含名称与商标的使用权。** 这是两套规则，写在两处：

|   | 覆盖什么 | 由谁管 | 文件 |
| --- | --- | --- | --- |
| 著作权许可 | 复制、修改、分发、商用 | Apache-2.0 / CC0 / CC-BY / CC-BY-SA | 本文件 §2 |
| 名称与标识 | 能否自称"众汲之井"、能否使用兼容性标识 | 商标规则 | `TRADEMARK.md` |

分离的原因：许可越开放，越需要名称受控。代码 CC0 之后，**唯一还能阻止"别人拿你的代码冒充你"
****的东西就是名称**。把名称放进许可里，要么污染许可（加限制即不再是开源），
要么放弃防冒充（许可不限制即无法阻止）。

## 5. 当前状态（2026-11-18 复核）

| 项 | 状态 |
| --- | --- |
| 归属表 | ✅ **29 条路径模式**，覆盖全部 104 个已跟踪文件；`repo_lint` 的 R3（覆盖率）、R4（逐件声明）、R5（`spec/` 必须 CC0）据此判定 |
| 四份许可文件 | ✅ **4/4 全文**（2026-11-12 补齐，D-06 销项）。Apache-2.0 在 `LICENSE`，三份 CC 正文在 `licenses/`，各带溯源头与正文 SHA-256 |
| 逐文件清单 | ✅ `MANIFEST.sha256`（103 条）：`sha256sum -c MANIFEST.sha256` 可逐字节复验。清单由 `evidence/regen_repo_manifest.py` 生成，不手写 |
| 文件头/伴生文件 | ✅ R4 **20/20**：15 个头声明 + 5 个 `.license` 伴生（`spec/entry.schema.json`、`spec/request.schema.json`、`credits.json`、`reviews.json`、`examples/04-mcp-server/server.json`）。计数以 `repo_lint` 实跑为准，不手写 |
| 仓库体检 | ✅ `repo_lint` **16/16**（2026-11-12 首次全绿；此前 R2 缺全文、R9 缺清单） |
| 名录 | ✅ `CREDITS.md` + `credits.json`，由 R12/R13 双向校验（见下） |
| 发布签名 | ✅ 从 `v2.1-rc5` 起 tag 带 SSH 签名；公钥 `allowed_signers`，指纹由 R14 与 `CREDITS.md` §10 对齐。**仓库内这一层不是独立信任根**；仓库外的 DNS TXT 与 GitHub 公钥 2026-11-12 已落地并实测一致（见 §10.3） |
| 第三方内容 | 无（NOTICE 已声明） |
| 名称 | ⚠️ **未注册、不主张商标权**；事前查询 2026-11-10 已出件（蓝档）；正式 R1+R2 报告原定 2026-11-27，**未到**；2026-12-01 按事前查询判**黄档**：继续用现名，备名「器不私属」同病因不启用，拼音为备选，注册等 S2 主体成立后由它申请。禁止使用 ®／「已注册商标」等表述（线上已核无违规） |
| 仓库托管与公开 | ✅ 只读裸仓公开：`https://drawcommons.org/repo.git` |
| 接入示例 | ✅ 4 个（验链 / 消费 / 巡检 / MCP），均零依赖；2026-11-12 对着线上实测通过（MCP 自检 17/17，2026-11-26 起 31/31——0.2.0 加了两个 tool） |

> **2026-11-18 全表复核**：本表逐条重验过，不再停在 11-12 口径。
> 归属表 29 条规则覆盖 **104/104**（`repo_lint` R3 实跑）；子清单 **103** 条 `sha256sum -c` 全过；
> R4 实跑 **20/20**（15 头声明 + 5 伴生）；`repo_lint` **16/16**；4 份许可全文、4 个接入示例、
> 只读裸仓匿名 `ls-remote` 均可现场复现。两处信任根 11-18 复测仍与仓库内指纹一致——
> DNS TXT（走第三方解析器 223.5.5.5）、GitHub `leigui-888` 公钥、`allowed_signers` 三处同为
> `SHA256:3vOTR4UHVjuwcOywJRalSKEA+G+Ckln6SVF4Zep9MZE`。
> 两处更正是靠实跑纠正的，不是改日期：R4 由 **13/13（10 头 + 3 伴生）改为 20/20（15 头 + 5 伴生）**；
> 名称由「未检索」改为「11-10 已出事前查询、11-27 正式回件」——**后半句 2026-12-01 更正**：
> 回件未到，按事前查询判黄档，见上表。
> 复核方法与逐条结果见 `_ops/L1-L9 处置记录与 09 并入清单（2026-11-18）.md` §9。

> **名录不是「致谢页」。** `CREDITS.md` 登记三类人（著作权贡献者 / 数据贡献者 / 支持者），
> 因为这三类的法律基础和救济方式完全不同——支持者没有著作权，只有约定。把三者混成一张
> 感谢名单，是对支持者承诺了法律上不存在的东西。
