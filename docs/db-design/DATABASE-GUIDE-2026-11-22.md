# oripoll2 数据库详细介绍（v3.1）

> 版本：2026-11-22 v3.1
> 配套：`ddl-2026-11-22-v3.sql`（内容为 v3.1）、`migrate-2026-11-22-v3.sql`、`check-2026-11-22-v3.sql`、`fix-orphan-20010010.sql`、`er-oripoll2-v3.1.png`、`DESIGN-2026-11-22-v3.md`
> 状态：设计已定，**尚未对实库执行**。本文是给接手开发 / 运维 / DBA 看的完整说明。

---

## 目录

1. 系统是什么
2. 设计目标与非目标
3. 全局模型
4. 命名与规范约定
5. 表详解（16 张）
6. 关系与不变式
7. 关键流程（SQL 级）
8. 索引与性能
9. 数据质量与约束
10. 迁移与上线
11. 运维规则
12. 已知边界与后续
13. 术语与字段对照

---

## 1. 系统是什么

学校中层干部民主测评系统。一次测评叫「一届」，一届下固定两个任务：

- **评班子**：45 个中层领导班子，全校评议人按身份投票；
- **评干部**：177 名中层干部，同样按身份投票。

评议人来自一份按届维护的名册（当前 1,516 人），身份分三类：

| 身份 | 含义 | 派发规则 |
|---|---|---|
| `LEADER` | 校领导 | 评全部对象 |
| `MID` | 中层干部 | 评全部对象：外单位记 MID，本单位记 BEN |
| `BEN` | 本单位教职工 | 只评本单位对象 |

投票匿名；分数按「单位类型 × 身份」的权重加权；任务结束后把成绩冻结成快照，之后不再重算。

当前实库规模（2024 届）：

| 项 | 数量 |
|---|---|
| 届 | 1 |
| 名册 | 1,516 |
| 对象 | 222（45 班子 + 177 干部） |
| 任务 | 2 |
| 待办明细 | 49,440（9,656 + 39,784） |
| 匿名票 | 29,652（5,771 + 23,881） |
| 权重规则 | 6 行（2 单位类型 × 3 身份） |

---

## 2. 设计目标与非目标

**目标**

1. **届维度**：同一批人、同一批单位，每年可以重新评一次；往届数据不受影响。
2. **匿名**：数据库层面拼不出「谁投了谁」。
3. **冻结**：下发冻权重、结束冻成绩；改规则、改名册、改单位都不影响往届。
4. **可迁移**：老库 49,440 条待办 + 29,652 张票能完整搬过来，并且能逐项对账。
5. **可审计**：账号同步、归档操作、状态变更都留痕。
6. **规范**：按阿里 MySQL 规约落地，偏离项有明确理由。

**非目标（这版故意不做）**

- 不做单位编码（学校没有这个编码，见 §12.1）；
- 不建物理外键与级联（阿里规约强制；用逻辑外键 + 巡检）；
- 不软删除（用 `status` 停用，禁止物理删除，见 §11）；
- 不分库分表（最大表一届 5 万行，远低于阈值）；
- 不引入存储过程、触发器、业务视图。

---

## 3. 全局模型

16 张表，分四个域：

| 域 | 张数 | 表 | 职责 |
|---|---|---|---|
| 共用 | 4 | `poll_batch` / `poll_user` / `poll_weight_rule` / `poll_task` | 届、名册、权重、任务 |
| 班子 | 5 | `poll_bz_target` / `_detail` / `_result` / `_score_snapshot` / `_item_snapshot` | 评班子一条流水线 |
| 干部 | 5 | `poll_gb_target` / `_detail` / `_result` / `_score_snapshot` / `_item_snapshot` | 评干部一条流水线 |
| 账号 | 2 | `sys_user` / `sys_user_sync` | 若依账号 + 同步留痕 |

ER 图：`er-oripoll2-v3.1.png`。

一条主线：

```text
建届 → 导名册 + 导对象 → 建两个任务 → 下发（冻权重）
     → 投票（写 detail 状态 + 匿名 result）→ 结束（对账 + 写两张快照）→ 报表/档案
```

班子和干部两条流水线**结构完全同构**，差异只有两列：干部对象表多 `gh`（工号）和 `zw`（职务）。

---

## 4. 命名与规范约定

### 4.1 统一约定

| 项 | 约定 |
|---|---|
| 表名 | 小写下划线，模块前缀 `poll_` / `sys_`，单数 |
| 主键 | `id bigint NOT NULL AUTO_INCREMENT`，`PRIMARY` |
| 唯一索引 | `uk_<字段>`，如 `uk_batch_gh` |
| 普通索引 | `idx_<字段>`，如 `idx_task_status` |
| 时间 | `datetime`，`create_time` / `update_time` 由库默认值维护 |
| 分数 | `decimal`，不用 float/double |
| 字符集 | `utf8mb4` + `utf8mb4_general_ci`（与存量 38 张表一致） |
| 注释 | 每表、每列都有 `COMMENT` |
| 外键 | **不建物理外键**，只建索引 + 应用层校验 + 巡检 SQL |

### 4.2 与阿里规约的偏离（都有理由）

| 规约 | 本项目 | 理由 |
|---|---|---|
| 主键 `bigint unsigned` | 用 signed `bigint` | 存量 `poll_task`、`poll_batch`、`sys_user` 都是 signed，混用会让 join 两侧类型不一致 |
| 表必备三字段 | 只增不改的表只有 `create_time` | 投票凭证 / 归档快照 / 审计流水不允许“可改”，见 §6.2 |
| 字段用英文 | 保留 `mc` / `szdw` / `zw` / `xm` / `gh` | 全链路（Java 实体、Mapper、Vue、导出模板）都已绑定，改名收益/风险不匹配 |
| 每表都有 `update_time` | 同上，只增不改表豁免 | 同上 |

### 4.3 v3.1 增补（2026-11-22 评审后）

| 增补 | 作用 |
|---|---|
| `poll_bz_target.uk_batch_mc` | 同届班子不重名；导入可按 `(batch_id, mc)` 幂等 upsert |
| `poll_*_detail.idx_task_target` | 对象维度进度、未交名单、孤儿巡检 |
| 19 个 `CHECK` | 状态 / 类型 / 分数 / 序号的值域 |
| `gh`、`user_name` 统一 `varchar(64)` | 关联字段长度对齐，CAS 账号超 30 也不怕 |

---

## 5. 表详解

> 约定：`PK` 主键、`UK` 唯一键、`FK` 逻辑外键（库里无约束）。
> “写入方”指主要写这张表的代码路径。

### 5.1 `poll_batch` 届次

一届一行。名称唯一；`status` 0 进行中、1 已结束。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | 主键 |
| `batch_name` | varchar(100) | N | — | UK | 届名称，全局唯一 |
| `batch_year` | varchar(10) | Y | NULL | | 年份标签，如 `2024` |
| `status` | tinyint | N | 0 | | 0 进行中 / 1 已结束 |
| `create_time` | datetime | N | now | | |
| `update_time` | datetime | N | now | | 自动更新 |

索引：`PRIMARY(id)`、`uk_batch_name(batch_name)`；约束：`ck_batch_status`。
写入：管理端建届、结束届。删除：禁止；只能结束。

### 5.2 `poll_user` 评议人名册

按届存；同一个人每届一行，`id` 每届新生成。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | 主键 |
| `batch_id` | bigint | N | — | FK | → `poll_batch.id` |
| `gh` | varchar(64) | N | — | UK | 工号，= `sys_user.user_name`；同届唯一、跨届可重复 |
| `xm` | varchar(50) | N | — | | 姓名快照 |
| `szdw` | varchar(100) | Y | NULL | | 所在单位名称快照（无编码） |
| `current_identity` | varchar(20) | Y | BEN | | BEN / MID / LEADER |
| `status` | tinyint | Y | 0 | | 0 正常 / 1 停用 |
| `create_time` | datetime | N | now | | |
| `update_time` | datetime | N | now | | 自动更新 |

索引：`PRIMARY`、`uk_batch_gh(batch_id, gh)`、`idx_gh(gh)`、`idx_batch_szdw(batch_id, szdw)`；约束：`ck_user_status`。

注意：
- `idx_gh` 支撑“按工号查历届”；
- 登录后拿 `user_name`（= `gh`）先查本届 `id`，后续所有明细都用 `id`；
- 停用用 `status=1`，不要删行（删了历史明细就悬空）。

### 5.3 `poll_weight_rule` 权重规则

两套域共用，6 行。改规则不影响已下发任务（权重已冻进 `poll_task.weight_json`）。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `dept_type` | tinyint | N | — | UK 组合 | 1 教学科研 / 2 党政教辅 |
| `identity_type` | varchar(20) | N | — | UK 组合 | BEN / MID / LEADER |
| `weight` | decimal(5,2) | N | — | | 如 0.40 |
| `create_time` | datetime | N | now | | |
| `update_time` | datetime | N | now | | |

索引：`PRIMARY`、`uk_dept_identity(dept_type, identity_type)`；约束：`ck_weight_range`（0 < w ≤ 1）。

### 5.4 `poll_task` 测评任务

一届两行：`target_type=1` 评班子、`2` 评干部。权重和归档元数据都挂在这里。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `batch_id` | bigint | N | — | FK | → `poll_batch.id` |
| `target_type` | tinyint | N | — | UK 组合 | 1 班子 / 2 干部 |
| `status` | tinyint | Y | 0 | | 0 进行中 / 1 已结束 |
| `create_time` | datetime | N | now | | |
| `create_by` | varchar(64) | Y | NULL | | 创建人账号 |
| `update_time` | datetime | N | now | | |
| `weight_json` | text | Y | NULL | | 下发时冻结的权重快照 |
| `archive_time` | datetime | Y | NULL | | 结束并归档的时间 |
| `archive_by` | varchar(64) | Y | '' | | 归档操作人 |

索引：`PRIMARY`、`uk_batch_type(batch_id, target_type)`；约束：`ck_task_type`、`ck_task_status`。
注意：`uk_batch_type` 保证“一届同类型只有一个任务”；`idx_batch` 因与 uk 前缀重复已删。

### 5.5 `poll_bz_target` 班子对象

45 行/届。没有工号、没有单位编码；唯一身份就是 `id`。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | 每届新生成 |
| `batch_id` | bigint | N | — | FK | → `poll_batch.id` |
| `dept_type` | tinyint | N | — | | 1 教学科研 / 2 党政教辅 |
| `mc` | varchar(200) | N | — | UK 组合 | 班子名称，同届唯一 |
| `szdw` | varchar(100) | N | — | | 所在单位名称快照 |
| `sort` | int | N | 0 | | 展示顺序 |
| `status` | tinyint | N | 0 | | 0 启用 / 1 停用 |
| `create_time` | datetime | N | now | | |
| `update_time` | datetime | N | now | | |

索引：`PRIMARY`、`uk_batch_mc(batch_id, mc)`、`idx_batch_szdw(batch_id, szdw)`；约束：`ck_bz_target_dept`、`ck_bz_target_status`。
注意：`uk_batch_mc` 是 v3.1 新增，让班子导入可以幂等；重名会直接报错，逼业务把名称分清。

### 5.6 `poll_bz_detail` 班子待办

“谁该评谁”的矩阵，9,656 行/届。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `task_id` | bigint | N | — | FK | → `poll_task.id` |
| `user_id` | bigint | N | — | FK | → `poll_user.id` |
| `target_id` | bigint | N | — | FK | → `poll_bz_target.id` |
| `identity_type` | varchar(20) | N | — | | 派发时的身份快照 |
| `status` | tinyint | N | 0 | | 0 未交 / 1 已交 |
| `submit_time` | datetime | Y | NULL | | 提交时间 |
| `create_time` | datetime | N | now | | 下发时间 |
| `update_time` | datetime | N | now | | |

索引：`PRIMARY`、`uk_task_user_target(task_id, user_id, target_id)`、`idx_task_status`、`idx_user_status`、`idx_task_target`；约束：`ck_bz_detail_status`、`ck_bz_detail_submit`（已交必须有提交时间）。
写入：下发（批量 insert）、提交（status/submit_time）、重下发（先删后插）。
读取：我的待办（`user_id + status`）、进度（`task_id + status`）、对象进度（`task_id + target_id`）。

### 5.7 `poll_bz_result` 班子结果（匿名）

5,771 张票/届。**没有 `user_id`**，和待办之间没有任何可 JOIN 的字段。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `task_id` | bigint | N | — | FK | → `poll_task.id` |
| `target_id` | bigint | N | — | FK | → `poll_bz_target.id` |
| `identity_type` | varchar(20) | N | — | | 投票人身份快照（只到身份） |
| `ticket_code` | varchar(32) | N | — | UK | 匿名票根（历史 18~32 位，新票 32 位） |
| `overall_score` | decimal(3,1) | N | — | | 0.2~1.0 |
| `sub_items_json` | text | Y | NULL | | 分项选择 JSON |
| `create_time` | date | N | — | | 只到天，防与提交时间配对 |

索引：`PRIMARY`、`uk_ticket_code`、`idx_task_target(task_id, target_id)`；约束：`ck_bz_result_score`。
注意：`ticket_code` 列级 `utf8mb4_bin`（区分大小写）；结果表只增不改，没有 `update_time`。

### 5.8 `poll_bz_score_snapshot` 班子成绩归档

任务结束时写，45 行/任务。当前为空（还没归档过）。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `task_id` | bigint | N | — | FK | → `poll_task.id` |
| `target_id` | bigint | N | — | FK | → `poll_bz_target.id` |
| `dept_type` | tinyint | N | — | | 算分时的单位类型（复核权重口径） |
| `votes` | int | N | 0 | | 总票数 |
| `ben_votes` / `mid_votes` / `leader_votes` | int | N | 0 | | 三档票数 |
| `ben_avg` / `mid_avg` / `leader_avg` | decimal(4,2) | Y | NULL | | 三档均分（无票为 NULL） |
| `total_score` | decimal(4,2) | N | 0.00 | | 加权总分 |
| `create_time` | datetime | N | now | | 归档时间 |

索引：`PRIMARY`、`uk_task_target(task_id, target_id)`；约束：`ck_bz_score_total`。
注意：存 `dept_type` 是为了复核“当时按哪套权重算的”；读快照时不再 join 规则表。

### 5.9 `poll_bz_item_snapshot` 班子分项归档

45 × 10 = 450 行/任务。当前为空。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `task_id` | bigint | N | — | FK | → `poll_task.id` |
| `target_id` | bigint | N | — | FK | → `poll_bz_target.id` |
| `item_no` | tinyint | N | — | UK 组合 | 1~10 |
| `a_cnt`~`e_cnt` | int | N | 0 | | A 好 / B 较好 / C 一般 / D 较差 / E 差 |
| `create_time` | datetime | N | now | | 归档时间 |

索引：`PRIMARY`、`uk_task_target_item(task_id, target_id, item_no)`；约束：`ck_bz_item_no`。

### 5.10 `poll_gb_target` 干部对象

177 行/届。与班子同构，多两列。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `batch_id` | bigint | N | — | FK | → `poll_batch.id` |
| `gh` | varchar(64) | N | — | UK 组合 | 工号；同届唯一，跨届可重复 |
| `dept_type` | tinyint | N | — | | 1 教学科研 / 2 党政教辅 |
| `mc` | varchar(200) | N | — | | 姓名快照 |
| `szdw` | varchar(100) | N | — | | 所在单位名称快照 |
| `zw` | varchar(100) | Y | NULL | | 现任职务 |
| `sort` | int | N | 0 | | 展示顺序 |
| `status` | tinyint | N | 0 | | 0 启用 / 1 停用 |
| `create_time` / `update_time` | datetime | N | now | | |

索引：`PRIMARY`、`uk_batch_gh(batch_id, gh)`、`idx_gh`、`idx_batch_szdw`；约束：`ck_gb_target_dept`、`ck_gb_target_status`。
注意：`gh` 是业务唯一键，**不是外键**；子表不存它。

### 5.11 `poll_gb_detail` / `poll_gb_result` 干部待办与结果

与 §5.6 / §5.7 完全同构，只把目标表换成 `poll_gb_*`。数据量：39,784 待办、23,881 票。

### 5.12 `poll_gb_score_snapshot` / `poll_gb_item_snapshot` 干部归档

与 §5.8 / §5.9 同构；`item_no` 为 1~5（`ck_gb_item_no`）。当前为空。

### 5.13 `sys_user` 账号（若依框架表）

沿用若依结构，**只加唯一索引、只放宽 `user_name` 长度**，不改其他列。

| 关键字段 | 说明 |
|---|---|
| `user_id` | PK |
| `user_name` | 工号，= `poll_user.gh`；v3.1 从 30 放宽到 64，并加 `uk_user_name` |
| `nick_name` | 姓名，CAS 登录时覆盖 |
| `dept_id` | 仅 2 行有值（若依 demo 部门），业务不使用 |
| `status` / `del_flag` | 若依语义：`0` 正常 / `1` 停用；`2` 删除 |
| `password` | 自动建号时写随机 BCrypt |

注意：`sys_dept` 只有 10 行若依 demo，45 个真实单位不在里面，业务不要依赖它。

### 5.14 `sys_user_sync` 账号同步留痕

只增不改；不建外键，账号删了留痕还要在。

| 字段 | 类型 | 空 | 默认 | 键 | 说明 |
|---|---|---|---|---|---|
| `id` | bigint | N | 自增 | PK | |
| `user_name` | varchar(64) | N | — | | 账号/工号 |
| `action` | varchar(10) | N | — | | CREATE / UPDATE |
| `source` | varchar(20) | N | CAS | | CAS 惰性登录 / JOB 定时任务 |
| `before_json` / `after_json` | text | Y | NULL | | 仅变更字段 |
| `message` | varchar(300) | Y | NULL | | 备注 / 失败原因 |
| `create_time` | datetime | N | now | | 同步时间 |

索引：`idx_user_time(user_name, create_time)`、`idx_source_time(source, create_time)`。

---

## 6. 关系与不变式

### 6.1 关系

| 父 | 子 | 基数 | 键 |
|---|---|---|---|
| `poll_batch` | `poll_user` | 1:N | `batch_id` |
| `poll_batch` | `poll_task` | 1:N | `batch_id` |
| `poll_batch` | `poll_bz_target` / `poll_gb_target` | 1:N | `batch_id` |
| `poll_task` | `poll_*_detail` | 1:N | `task_id` |
| `poll_task` | `poll_*_result` | 1:N | `task_id` |
| `poll_user` | `poll_*_detail` | 1:N | `user_id` |
| `poll_*_target` | `poll_*_detail` | 1:N | `target_id` |
| `poll_*_target` | `poll_*_result` | 1:N | `target_id` |
| `poll_*_detail` | `poll_*_result` | **无** | 匿名：没有可 JOIN 的字段 |

### 6.2 不变式

1. **匿名**：`result` 不得出现 `user_id` / `gh`；`detail` 不得存 `ticket_code`；`result.create_time` 只到天。
2. **同届**：`detail.user_id`、`detail.target_id`、`result.target_id` 必须属于 `task.batch_id` 那一届。
3. **同域**：班子明细只能指向 `poll_bz_target`，干部只能指向 `poll_gb_target`。
4. **对账**：每个任务 `detail.status=1` 的行数 == `result` 行数。
5. **唯一**：同届工号唯一、同届班子名称唯一、票根全局唯一、`(task,user,target)` 唯一。
6. **冻结**：任务结束后 `weight_json` / 快照只读，不再重算（重复归档按 `(task,target)` 覆盖）。

### 6.3 状态机

| 表 | 字段 | 取值 | 流转 |
|---|---|---|---|
| `poll_batch` | `status` | 0 进行中 / 1 已结束 | 两个任务都结束后置 1（现有逻辑） |
| `poll_task` | `status` | 0 进行中 / 1 已结束 | 手动结束；结束即归档 |
| `poll_*_detail` | `status` | 0 未交 / 1 已交 | 提交时 0→1，不可逆 |
| `poll_user` / `poll_*_target` | `status` | 0 启用 / 1 停用 | 停用不影响历史 |

---

## 7. 关键流程（SQL 级）

### 7.1 下发矩阵

一条 SQL 算出「谁该评谁」，写入 `detail`，同时把权重冻进 `task.weight_json`：

```sql
SELECT #{taskId} AS task_id,
       u.id      AS user_id,
       t.id      AS target_id,
       CASE WHEN u.current_identity = 'LEADER' THEN 'LEADER'
            WHEN t.szdw = u.szdw              THEN 'BEN'
            ELSE 'MID' END AS identity_type
FROM poll_user u
JOIN poll_task tk ON tk.id = #{taskId}
JOIN poll_bz_target t
  ON t.batch_id = tk.batch_id AND t.status = 0
WHERE u.batch_id = tk.batch_id AND u.status = 0
  AND (u.current_identity = 'LEADER'
       OR t.szdw = u.szdw
       OR u.current_identity = 'MID');
```

> 派发规则用 `szdw` 文本等值，前提是名册和对象来自同一份导入。单位改名/写法不一致会漏派，巡检见 §9.4。

下发前会检查该任务是否已有票；有票拒绝重下发。下发动作是「先删后插」，所以 `detail.id` 不保证稳定。

### 7.2 我的待办

登录账号（`sys_user.user_name` = 工号）先换成本届 `poll_user.id`：

```sql
SELECT id FROM poll_user WHERE batch_id = ? AND gh = ?;
```

再用 `user_id` 查：

```sql
SELECT d.id, d.target_id, t.mc, t.szdw, t.zw
FROM poll_bz_detail d
JOIN poll_bz_target t ON t.id = d.target_id
JOIN poll_task tk ON tk.id = d.task_id
WHERE d.user_id = ? AND d.status = 0 AND tk.status = 0;
```

### 7.3 提交（一个事务）

1. `UPDATE poll_bz_detail SET status=1, submit_time=NOW() WHERE id=? AND status=0`；
2. `INSERT INTO poll_bz_result (task_id,target_id,identity_type,ticket_code,overall_score,sub_items_json,create_time)`，票根 `UUID` 去横线，时间 `CURDATE()`。

两步同一事务；结果表不写 `user_id`，所以事务提交后也无法从票反查人。

### 7.4 结果汇总

- **未归档**：实时聚合 `result`，按 `task_id + target_id` 分组；
- **已归档**：直接读 `score_snapshot` / `item_snapshot`，不再扫票。

两条路径对前端是同一个接口，由 `task.archive_time` 是否为空切换。

### 7.5 归档

`status 0→1` 时，先跑对账（`submitted == result_cnt`），通过后在同一个事务里：

```sql
DELETE FROM poll_bz_score_snapshot WHERE task_id = ?;
INSERT INTO poll_bz_score_snapshot (...) SELECT ... FROM poll_bz_result WHERE task_id = ? GROUP BY target_id;
-- item_snapshot 同理，item_no 从 sub_items_json 解析
UPDATE poll_task SET archive_time = NOW(), archive_by = ? WHERE id = ?;
```

幂等：重复点结束 = 重算；已归档则跳过（不重算）。

### 7.6 账号同步

| 通道 | 触发 | 数据源 | 写入 |
|---|---|---|---|
| 惰性登录 | CAS 回调 | `serviceValidate` 的 `cas:user` + attributes | 缺号建号、补 `nick_name`、写 `sys_user_sync(source=CAS)` |
| 定时任务 | `sys_job` cron | 当前届名册 `poll_user` | 批量预建缺号账号，只建不删，写 `source=JOB` |

`sys_user_sync` 是审计表，登录链路不读它。

---

## 8. 索引与性能

### 8.1 索引清单

| 表 | 索引 | 支撑 |
|---|---|---|
| `poll_user` | `uk_batch_gh`、`idx_gh`、`idx_batch_szdw` | 登录取 id、跨届查人、按单位取名册 |
| `poll_task` | `uk_batch_type` | 一届两任务 |
| `poll_bz_target` | `uk_batch_mc`、`idx_batch_szdw` | 同届重名校验、单位匹配 |
| `poll_gb_target` | `uk_batch_gh`、`idx_gh`、`idx_batch_szdw` | 同上 + 跨届 |
| `poll_*_detail` | `uk_task_user_target`、`idx_task_status`、`idx_user_status`、`idx_task_target` | 防重、进度、我的待办、对象进度 |
| `poll_*_result` | `uk_ticket_code`、`idx_task_target` | 票根唯一、结果汇总 |
| `poll_*_score_snapshot` | `uk_task_target` | 归档读取 |
| `poll_*_item_snapshot` | `uk_task_target_item` | 分项读取 |
| `sys_user_sync` | `idx_user_time`、`idx_source_time` | 账号/来源追溯 |

刻意不建：`idx_task_user`（uk 前缀覆盖）、`idx_batch`（组合索引前缀覆盖）、`idx_target_type`（查询都带 batch）。

### 8.2 容量

| 表 | 一届 | 5 年 | 说明 |
|---|---|---|---|
| `poll_*_detail` | 4.9 万 | 25 万 | 最大表 |
| `poll_*_result` | 3 万 | 15 万 | |
| `poll_*_target` | 222 | 1,110 | |
| `poll_user` | 1,516 | 7,580 | |

远低于阿里规约 500 万行 / 2GB 的分表阈值，不需要分区。

### 8.3 查询画像

- 我的待办：`user_id + status`，每人约 33 条；
- 任务进度：`task_id + status`，每任务 2~4 万条；
- 结果汇总：`task_id + target_id`，每个对象 130~230 张票；
- 对象档案：干部 `gh → id 列表 → result`（两跳），班子只能单届。

---

## 9. 数据质量与约束

### 9.1 三层防线

| 层 | 手段 | 能挡住什么 |
|---|---|---|
| 库 | 唯一键、CHECK、NOT NULL | 重复、越界、空值 |
| 应用 | 写入校验（batch / target_type / 状态机） | 跨届、跨域、重复提交 |
| 巡检 | `check-2026-11-22-v3.sql` B3/B4/B4b | 孤儿、跨届、错配 |

### 9.2 为什么没有物理外键

阿里规约强制不建；实库业务表本来 0 个（Quartz 15 个是框架自带）。代价是“引用完整性靠约定”，所以补了三道闸 + 巡检。**不要手工 DELETE 业务表。**

### 9.3 20010010 案例（真实事故）

2024 届有个干部被从名册和对象表删了，但明细/结果里还留着他的 346 行、含 114 张票。直接迁移会静默丢票，`task 1` 的 `submitted` 从 5771 掉到 5744。

处理：`fix-orphan-20010010.sql` 按老库补回两行（名册 + 干部对象），修完 222 个对象（45 + 177）、孤儿 0、两任务对账恢复一致。

教训：**业务表禁止物理删除**；对象/名册只能 `status=1` 停用。

### 9.4 巡检项

| 编号 | 检查 | 期望 |
|---|---|---|
| B3 | 明细/结果的 user/target 是否存在 | 0 |
| B4 | 明细的参评人是否属于任务那一届 | 0 |
| B4b | 明细/结果的对象是否属于任务那一届 | 0 |
| B5 | 分数 0.2~1.0、票根长度 18~32 | 是 |
| B7 | `submitted == result_cnt` | 相等 |
| A8 | 约束数量 14/14/19 | 相等 |

---

## 10. 迁移与上线

### 10.1 顺序

1. **备份**：`mysqldump` 全库 + 业务表轻量备份；
2. **修数据洞**：`fix-orphan-20010010.sql`（幂等）；
3. **演练**：备份还原成 `oripoll2_dryrun`，跑 fix → DDL → migrate → check；
4. **停机窗口**：DDL 秒级、回填秒级，整体 2 分钟内；
5. 正式执行 `ddl-2026-11-22-v3.sql`；
6. 执行 `migrate-2026-11-22-v3.sql`；
7. 执行 `check-2026-11-22-v3.sql`，A/B/C 全绿；
8. 老表改名保留一周（`poll_target_old_20261122` 等），代码切新表；
9. 确认无回滚需求后再删老表。

### 10.2 对账口径（已演练通过）

| 项 | 老库 | 新库 |
|---|---|---|
| 班子对象 | 45 | 45 |
| 干部对象 | 177 | 177 |
| 班子待办 | 9,656 | 9,656 |
| 干部待办 | 39,784 | 39,784 |
| 班子票 | 5,771 | 5,771 |
| 干部票 | 23,881 | 23,881 |
| 班子总分 | 4,838.2 | 4,838.2 |
| 干部总分 | 20,015.8 | 20,015.8 |
| `submitted == result` | 是 | 是 |

### 10.3 回滚

DDL 回滚段在 `ddl-2026-11-22-v3.sql` §六；数据回滚 = 还原备份；老表保留一周是第二道保险。

---

## 11. 运维规则

1. **禁止物理删除** `poll_user` / `poll_*_target` / `poll_result`；停用改 `status`。
2. **导入用 upsert**：名册按 `(batch_id, gh)`、干部按 `(batch_id, gh)`、班子按 `(batch_id, mc)`；不要 `delete + insert`，否则自增 id 变化会让历史明细悬空。
3. **不要手工改库**；确需修数，先跑 `check` 前后对比。
4. **归档后只读**：结果页读快照，不再重算；要重算只能重跑归档（幂等）。
5. **巡检周期**：每次导入后、每次归档后、迁移前后各跑一遍 `check`。
6. **账号**：CAS 建号走 `sys_user_sync` 留痕；不要手工插 `sys_user`。

---

## 12. 已知边界与后续

### 12.1 单位维度（`poll_unit`）——唯一的结构性欠账

现状：单位只有 `szdw` 文本，派发靠文本等值，班子没有跨届身份。

后补方案：

```sql
CREATE TABLE poll_unit (
  id bigint AUTO_INCREMENT PRIMARY KEY,
  unit_name varchar(100) NOT NULL,
  dept_type tinyint NOT NULL,
  sort int NOT NULL DEFAULT 0,
  status tinyint NOT NULL DEFAULT 0,
  create_time datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  update_time datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  UNIQUE KEY uk_unit_name (unit_name)
);
-- 再给 poll_user / poll_*_target 加 unit_id，szdw 保留为快照
```

代价：只回填 222 + 1,516 行，不动 5 万行明细；派发 SQL 从 `t.szdw = u.szdw` 改成 `t.unit_id = u.unit_id`。**不阻塞本次迁移**，可单独立项。

### 12.2 其他

| 项 | 说明 |
|---|---|
| 审计列 | `BaseEntity` 有 `createBy/updateBy`，但 Mapper 没落库；要用就连代码一起加 |
| 权重重算 | 归档后改权重不影响往届；是否允许手动重算未定 |
| 学生登录 | CAS 身份是否放行未定 |
| 同步建号角色 | 定时任务建号给什么角色，一直跳过 |
| 字符集 | 不追 `utf8mb4_0900_ai_ci`，与存量 38 张表保持一致 |

---

## 13. 术语与字段对照

| 缩写 | 含义 |
|---|---|
| `bz` | 班子（领导班子） |
| `gb` | 干部 |
| `mc` | 名称（班子名 / 人名） |
| `szdw` | 所在单位 |
| `zw` | 职务 |
| `xm` | 姓名 |
| `gh` | 工号 |
| `BEN` | 本单位教职工 |
| `MID` | 中层干部 |
| `LEADER` | 校领导 |
| 届 | 一次测评活动（`poll_batch`） |
| 任务 | 届下的评班子 / 评干部（`poll_task`） |
| 对象 | 被评的班子或干部（`poll_*_target`） |
| 待办 | 谁该评谁（`poll_*_detail`） |
| 票 | 匿名结果（`poll_*_result`） |
| 快照 | 归档后的成绩（`poll_*_score_snapshot` / `_item_snapshot`） |
