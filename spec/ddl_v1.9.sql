-- SPDX-License-Identifier: CC0-1.0
-- Copyright 2026 老夫 <2379731846@qq.com>
-- 表结构增量 v1.9（SQLite）—— 运行在 spec/ddl_v1.10.sql（v1.10）之后
--
-- 编号小、落地晚：v1.9 是 11-26 起草时的暂定号，而 v1.10（三表加 `ord`）当天 18:0x
-- 先上线了。线上库到 2026-12-03 已是 v1.10，故真实叠加顺序是
--   … → v1.8 → v1.10 → v1.9
-- 按「v1.8 之后」理解会在一个线上不存在的库状态上演练（D33 记过这个病）。
-- 演练脚本：`_ops/e7/test_ddl_v1.9.py`（空库建链，20 项）、
--           `_ops/e7/rehearse_ddl_v1.9_on_live.py`（线上库副本，13 项含两条反证）。
-- 版本 e7-ddl v1.9 / 2026-11-26
--
-- 本文件只做一件事：**让「一个人让另一个人替他签」在库里有一个位置。**
--
-- 为什么现在做。1.5.1 把身份绑在密钥上，1.5.4 禁止转借，1.4.4 禁止代注册——三条都对，
-- 但三者之间空着一块地方。空着的时候，实际发生的事是「共用一把钥」，而那正是三条要防的。
-- 条款侧见 `_ops/e7/条款草稿-1.25授权委托.md`，技术裁定见 `_ops/e7/裁决-授权委托.md`。
--
-- ---------------------------------------------------------------------------
-- 三条必须先读的边界
-- ---------------------------------------------------------------------------
-- 一、**委托不转移凭证**。被委托人用的是自己的 `party_id` 与自己的公钥；本表只记
--     「谁授权了谁、能做什么、到什么时候」。库里没有任何一列能让一个人持有另一个人的钥。
--
-- 二、**本表不进哈希链**。它是可变状态表（同 `party`）：撤销要能落库。锚值只由三类账目
--     算出（`spec/request.md` §1），登记与撤销一条委托都不改变锚值。这句话必须同时
--     出现在页面上，否则「进库」会被读成「进链」。
--
-- 三、**签名只能证明「谁签的、他声称代谁」，不能证明「委托人真的授权过」**。后者只由
--     本表的状态证明。所以写入面必须「先查本表、再放行」，查不到就拒——这条检查一旦
--     被跳过，代签就退化成「谁都能声称代表谁」。
--
-- 四、**`signed_by` 不进条目哈希。** ALTER 加列本身不动数据，但读面若用 `SELECT *`
--     拼条目，新列就会进 canonical，把 10 条历史 hash 全部重算——**「只追加」被一次
--     加列打破，而且不报错**。这不是推论：2026-12-03 在线上库副本上实测，链尾
--     1d688ee0 → f575dd80，而数据一条没动。现读面已改为 `ledger_store.ENTRY_CONTENT`
--     白名单（新列默认不进哈希），改前改后对同一份库的输出逐字节相同。
--     **要让某列进哈希，必须显式改白名单并因此重新公示锚值——那是需要人签字的动作，
--     不该由一次 DDL 顺手完成。**
--
-- ---------------------------------------------------------------------------
-- 错误码（新增，接 1.23 的 `LEDGER_E_*` 之外另起 `DGB_DEL_*`，与 `DGB_LED_*` 同族）
-- ---------------------------------------------------------------------------
--   DGB_DEL_001  委托人不能是被委托人自己
--   DGB_DEL_002  期限非法（起止倒置，或超过 90 日上限）
--   DGB_DEL_003  链式委托（委托人自己正被他人委托，或双方互委）
--   DGB_DEL_004  撤销是终态，不可回拨
--   DGB_DEL_005  scope 为空或含未知动作
--   DGB_DEL_006  同一对主体已有活跃委托（续期须先撤销再登记，留两道痕）
--   DGB_DEL_007  代签时无有效委托覆盖该动作（应用层判，不在触发器里）

-- ============================================================================
-- 1) 委托登记表
-- ============================================================================
CREATE TABLE delegation(
  delegation_id        TEXT PRIMARY KEY,
  delegator            TEXT NOT NULL,          -- 委托人，party.party_id
  delegate             TEXT NOT NULL,          -- 被委托人，party.party_id
  -- 范围：逗号分隔的固定枚举。**不用 JSON**：JSON 在 SQLite 里只能当字符串查，
  -- 而这里每一个值都要参与「这次动作在不在范围内」的判定，写成枚举才拦得住手误。
  -- 默认只有三项履行确认（1.25.4）。`delivery` 是处分不是记账，`request`／`party` 是表达
  -- 新意愿，三者都必须显式勾选——所以默认值放在这里，应用层漏填时也只会落到最窄的一组。
  scope                TEXT NOT NULL DEFAULT 'confirm,reject,remind',
  starts_at            TEXT NOT NULL,          -- ISO8601 UTC
  expires_at           TEXT NOT NULL,          -- ISO8601 UTC，必填，最长 90 日
  created_at           TEXT NOT NULL,
  revoked_at           TEXT,
  revoked_by           TEXT,                   -- 委托人自己撤，或被委托人退出
  note                 TEXT,                   -- 登记说明，不对外显示
  CHECK (delegator <> delegate),
  CHECK (length(scope) BETWEEN 1 AND 120),
  CHECK (revoked_at IS NOT NULL OR revoked_by IS NULL)
);

-- 同一对主体同时只允许一条活跃委托。续期＝先撤旧、再登新，库里因此留下两道痕：
-- 这样「某天范围悄悄变宽」在数据里看得见，而不是被 UPDATE 悄悄改掉。
CREATE UNIQUE INDEX uq_delegation_active
  ON delegation(delegator, delegate) WHERE revoked_at IS NULL;

CREATE INDEX idx_delegation_delegate ON delegation(delegate) WHERE revoked_at IS NULL;

-- ---------------------------------------------------------------------------
-- 2) 五条触发器：每一条都对应一条会被走的路
-- ---------------------------------------------------------------------------

-- 一、不能自己委托自己。自委托等于把「代签」降级成「本人签」，而它会在读口上
--     显示成「此人做事有人代」，把公开信息弄脏。
CREATE TRIGGER trg_delegation_not_self BEFORE INSERT ON delegation
WHEN NEW.delegator = NEW.delegate
BEGIN
  SELECT RAISE(ABORT, 'DGB_DEL_001: delegator and delegate must differ');
END;

-- 二、期限：起止必须有序，跨度不超过 90 日（与 1.5.2 密钥默认有效期同口径）。
--     不用「expires_at > now()」判，因为库里没有可靠的 now：判据交给应用层，
--     这里只守住「写进来的这段区间本身合法」。
CREATE TRIGGER trg_delegation_window BEFORE INSERT ON delegation
WHEN julianday(NEW.expires_at) IS NULL
  OR julianday(NEW.starts_at) IS NULL
  OR julianday(NEW.expires_at) <= julianday(NEW.starts_at)
  OR julianday(NEW.expires_at) - julianday(NEW.starts_at) > 90.0
BEGIN
  SELECT RAISE(ABORT, 'DGB_DEL_002: delegation window must be 0 < span <= 90 days');
END;

-- 三、禁止链式委托，两个方向都拦：
--     ① A→B 且 B→C（转委托）：B 既是被委托人又是委托人，链式放大；
--     ② A→B 且 B→A（互委）：两个人的笔数可以互相放大，而 1.6.2 第 2 项正拦这个。
--     只拦「活跃」的，撤销过的不算——撤销之后法律关系已经结束。
CREATE TRIGGER trg_delegation_no_chain BEFORE INSERT ON delegation
WHEN EXISTS (
       SELECT 1 FROM delegation d
        WHERE d.revoked_at IS NULL
          AND d.delegate = NEW.delegator
     )
  OR EXISTS (
       SELECT 1 FROM delegation d
        WHERE d.revoked_at IS NULL
          AND d.delegator = NEW.delegate
          AND d.delegate  = NEW.delegator
     )
BEGIN
  SELECT RAISE(ABORT, 'DGB_DEL_003: re-delegation or mutual delegation is not allowed');
END;

-- 四、撤销是终态。撤销之后再把 revoked_at 清空，等于「一条委托先撤后复活」，
--     而复活这件事没有任何记录——同 `party` 的撤回触发器，同一个理由。
CREATE TRIGGER trg_delegation_revoke_final BEFORE UPDATE ON delegation
WHEN OLD.revoked_at IS NOT NULL AND NEW.revoked_at IS NULL
BEGIN
  SELECT RAISE(ABORT, 'DGB_DEL_004: revocation is final; cannot un-revoke');
END;

-- 五、scope 只能是已知动作，且不含空项。
--     写错一个字母（`confrim`）不会报错，只会让这条委托永远不生效——而委托人以为已经授权了。
--     这种失败方式最难查，所以在这里拦。
CREATE TRIGGER trg_delegation_scope_shape BEFORE INSERT ON delegation
WHEN NEW.scope NOT GLOB '*[a-z]*'
  OR NEW.scope LIKE '%,,%'
  OR NEW.scope LIKE ',%'
  OR NEW.scope LIKE '%,'
  OR EXISTS (
       SELECT 1 FROM (
         SELECT TRIM(value) AS v FROM json_each('["' || REPLACE(NEW.scope, ',', '","') || '"]')
       )
        WHERE v NOT IN ('confirm','reject','remind','delivery','request','party')
     )
BEGIN
  SELECT RAISE(ABORT, 'DGB_DEL_005: scope must be a comma list of known actions');
END;

-- ============================================================================
-- 3) 代签者的落点：给需要留「这一条是谁代谁签的」的表加一列
-- ============================================================================
-- 为什么不从 `sig_payload` 第 4 行解析：能解析，但每次读都要拆字符串，且条目表
-- 根本没存载荷。落一列是显式的，读口也能直接索引。
-- 语义：NULL = 本人签；非空 = 代签者 party_id，归属主体仍是行里的那一方。
ALTER TABLE request ADD COLUMN signed_by TEXT
  CHECK (signed_by IS NULL OR length(signed_by) BETWEEN 1 AND 64);

ALTER TABLE ledger_give    ADD COLUMN signed_by TEXT;
ALTER TABLE ledger_receive ADD COLUMN signed_by TEXT;
ALTER TABLE ledger_payback ADD COLUMN signed_by TEXT;

-- 代签者不能等于归属主体：那说明要么漏了解析（把本人签当成了代签），
-- 要么有人把头和 body 拼错了。两种都不该静默落库。
CREATE TRIGGER trg_request_signed_by_shape BEFORE INSERT ON request
WHEN NEW.signed_by IS NOT NULL AND NEW.signed_by = NEW.requested_by
BEGIN
  SELECT RAISE(ABORT, 'DGB_DEL_007: signed_by must differ from the owning party');
END;

-- ============================================================================
-- 4) 公开视图：页面只许查这里
-- ============================================================================
-- 输出规则：谁委托了谁、什么范围、起止、是否已撤销。**不输出 note**——
-- 那是登记时的说明，写的人当它私下备注，不该因为一次登记就公开。
CREATE VIEW v_public_delegation AS
SELECT
  delegation_id,
  delegator,
  delegate,
  scope,
  starts_at,
  expires_at,
  CASE WHEN revoked_at IS NULL THEN 0 ELSE 1 END AS revoked
FROM delegation;
