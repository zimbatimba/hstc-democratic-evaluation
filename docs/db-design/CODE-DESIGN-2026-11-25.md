# oripoll2 v3.1 代码设计方案（2026-11-25）

> 基线：数据库 v3.1（`pollcz` 已建 46 表并导入 1,516 / 222 / 49,440 / 29,652 数据）、后端 Spring Boot 4.1.2 + JDK 21、前端 Vue 3.5 + Element Plus 2.13。
> 依据：`MODULES-2026-11-22.md`（10 个模块、10 条决策）、`DATABASE-GUIDE-2026-11-22.md`、`BUSINESS-RULES-2026-11-25.md`、现有 `ruoyi-poll` 代码。
> 状态：**方案，未动代码**。本文只回答“怎么改、改成什么、分几步、怎么验收”。

---

## 0. 结论

1. **保留若依框架，重写 `ruoyi-poll` 业务模块**，不做旧表兼容层。现有 5,139 行业务代码里，可复用的只有评价项文案、Excel 工具、页面骨架和菜单机制。
2. 核心变化是**双域（班子 / 干部）**：对象、待办、结果、快照各两套表，子表只存 `bigint` 代理键。代码上用 **`PollDomain` 接口 + `BzDomain` / `GbDomain` 两个实现** 隔离，不写 MyBatis 泛型基类。
3. 新增 4 个现在没有的能力：**权重管理、结束即归档（快照）、排名/样本不足/参评率、账号同步留痕**；CAS 登录单独排期（P2）。
4. 接口按 `MODULES` 的决策重命名（`/poll/user` → `/poll/roster`，对象按 `/poll/target/{bz|gb}`），前后端同批改；这是本方案最大的一处破坏性变更。
5. 工作量约 **30~36 人日**：后端 20~24、前端 8、联调与迁移 4。按 6 个可验收的阶段推进，每阶段都以 `pollcz` 的真实数据回归。

---

## 1. 现状盘点

### 1.1 规模

| 部分 | 文件 | 行数 | 说明 |
|---|---|---|---|
| 后端 `ruoyi-poll` | 51 个（Java + XML） | 5,139 | 7 Controller / 6 ServiceImpl / 7 Mapper / 7 实体 |
| 前端 `views/poll` + `api/poll` | 15 个 | 1,885 | 8 个页面 + 7 个 api 文件 |

### 1.2 现有接口（改造前）

| 模块 | 路径 | 现状问题 |
|---|---|---|
| 届 | `/poll/batch/list`、`/copy/{id}`、`DELETE /{id}` | 无独立页面、无结束动作、复制只复制名册/对象 |
| 名册 | `/poll/user/*` | `id` 是工号 varchar；无锁定校验；导入是“查一次插一次” |
| 对象 | `/poll/target/list`、`/importData`、`/export` | 班子/干部挤在 `poll_target` 一张表，靠 `targetType` 区分 |
| 任务 | `/poll/task/*`、`/dispatch/{id}`、`/reconcile/{id}` | 无撤回、无结束归档、进度口径混 |
| 测评 | `/poll/evaluate/list/{targetType}`、`/form/{detailId}`、`/submit` | `userId` 是工号字符串；明细/结果单表 |
| 结果 | `/poll/result/list`、`/items`、两个导出 | 无排名、无样本不足、无参评率、已归档仍实时算 |
| 档案 | `/poll/archive/user/{userId}`、`/target/{targetId}` | 按业务码查，跨届能力弱 |
| 权重 | 无接口 | 只能改库 |
| 账号同步 | 无 | 无 `sys_user_sync`、无预建号 |

### 1.3 与 v3.1 的断层（必须改）

| # | 断层 | 影响 |
|---|---|---|
| 1 | `PollUser.id`、`PollTaskDetail.userId/targetId`、`PollResult.targetId` 都是 `String` | v3.1 全部是 `bigint`，所有 Mapper/实体/VO 要换类型 |
| 2 | `PollTarget` 单表 | v3.1 拆成 `poll_bz_target` / `poll_gb_target`，且班子没有 `gh` |
| 3 | 结果/明细单表 | v3.1 拆成 4 张，SQL 与事务要按类型路由 |
| 4 | 无快照表实体 | 归档能力为零，`archive_time` 永远为空 |
| 5 | 无 `ScoreCalculator` | 算分散在 `PollEvaluateServiceImpl`，`calcTotalScore` 与列表逻辑重复 |
| 6 | 无 `PollGuard` | 下发后仍能改名册/对象/权重 |
| 7 | 无权重/同步模块 | 文档里的 M4/M9 是空白 |

### 1.4 可直接复用

- `PollConstants.itemsOf()` 的 10 项 / 5 项文案（D3 保留中文列名，前端零改名）；
- `ExcelUtil` + `@Excel` 注解的导入导出机制；
- 现有 `evaluate/form.vue` 的表单交互、`task/index.vue` 的下发/对账弹窗、`result/index.vue` 的表格结构；
- 若依的菜单/权限/日志/定时任务/`AjaxResult`/`TableDataInfo`。

---

## 2. 设计原则与关键决策

| # | 决策点 | 选择 | 理由 |
|---|---|---|---|
| D1 | 改造方式 | 重写 `ruoyi-poll`，不做旧表兼容层 | 旧表只剩 3 张且已迁移；兼容层会让两套模型长期并存 |
| D2 | 双域实现 | `PollDomain` 接口 + `BzDomain`/`GbDomain` 两个实现，内部包各自 Mapper | 避免 MyBatis 泛型/动态表名；SQL 全部显式可读 |
| D3 | ID 类型 | 全链路 `Long`（Java）/ `bigint`（库） | 与 v3.1 对齐；前端 ID 数值远小于 2^53，JS 安全 |
| D4 | 登录身份 | `SecurityUtils.getUsername()` 是工号 → 先查 `poll_user.id` | 明细/结果都用代理键，登录后只解析一次，放 Request 级缓存 |
| D5 | API 风格 | 按 `MODULES` 重命名；对象/测评按 `bz / gb` 分路径 | 语义清晰、权限点稳定；前后端同批切换 |
| D6 | 事务边界 | 下发、提交、归档、导入各一个事务；查询无事务 | 与业务不变式一一对应 |
| D7 | 并发控制 | 提交用 `update ... where status=0` 抢状态 + 唯一键兜底；归档用 `select for update` | 不引入分布式锁 |
| D8 | 只增不改 | result / snapshot / `sys_user_sync` 不做 update 接口 | 匿名与冻结语义 |
| D9 | 归档算分 | 归档时 Java 解析 `sub_items_json` 聚合并批量写快照 | 30k 行内存可控；比 SQL 解析 JSON 好维护 |
| D10 | 账号同步 | 本期做“同步日志 + 手动预建 + 待建号”；CAS 后置 | 与 `MODULES` 决策 4 一致 |
| D11 | 旧数据 | 开发/联调直接用 `pollcz`；旧库 `oripoll2` 不动 | 出问题可切回旧 jar + 旧库 |
| D12 | 删除策略 | 名册/对象只 `status=1` 停用；有票的届/任务拒绝删除 | 保护历史明细不悬空 |

**待拍板（见 §12）**：API 是否真的改名、CAS 是否本期、自动建号给什么角色。

---

## 3. 目标架构

### 3.1 包结构

```text
com.ruoyi.poll
├── constant/
│   ├── PollConstants.java        # 评价项文案、等次折算分（保留）
│   └── PollEnums.java            # TargetType(BZ/GB)、Identity、Level、TaskStatus、BatchStatus
├── controller/
│   ├── PollBatchController        /poll/batch
│   ├── PollRosterController       /poll/roster
│   ├── PollTargetController       /poll/target/{type}
│   ├── PollWeightController       /poll/weight
│   ├── PollTaskController         /poll/task
│   ├── PollEvaluateController     /poll/evaluate
│   ├── PollResultController       /poll/result
│   ├── PollArchiveController      /poll/archive
│   └── PollSyncController         /poll/sync
├── service/
│   ├── IPollBatchService / impl
│   ├── IPollRosterService / impl
│   ├── IPollTargetService / impl
│   ├── IPollWeightService / impl
│   ├── IPollTaskService / impl
│   ├── IPollDispatchService / impl
│   ├── IPollEvaluateService / impl
│   ├── IPollScoreService / impl
│   ├── IPollArchiveService / impl
│   └── IPollSyncService / impl
├── service/domain/
│   ├── PollDomain.java           # 双域统一接口
│   ├── BzDomain.java             # 包 PollBz*Mapper
│   ├── GbDomain.java             # 包 PollGb*Mapper
│   └── PollDomainRouter.java     # TargetType -> PollDomain
├── domain/
│   ├── entity/                   # 15 个，与表一一对应
│   ├── dto/                      # SubmitBo、WeightBatchBo、ImportRow、TargetQuery
│   └── vo/                       # TargetVo、PendingVo、FormVo、ScoreRowVo、ItemStatVo…
├── mapper/                       # 15 个（4 公共 + 5×2 域 + sys_user_sync）
├── support/
│   ├── ScoreCalculator.java      # 纯函数：加权、归一、排名、样本判定
│   ├── PollGuard.java            # 生命周期与锁定校验
│   ├── RosterContext.java        # 工号 -> poll_user.id，Request 级
│   └── PollExcelSupport.java     # 导入解析、失败清单
└── task/
    └── PollAccountSyncJob.java   # 定时预建号（加入 JOB_WHITELIST）
```

### 3.2 分层职责

| 层 | 职责 | 禁止 |
|---|---|---|
| Controller | 参数校验、权限、调用 Service、返回 `AjaxResult`/`TableDataInfo` | 写 SQL、算分 |
| Service | 业务规则、事务边界、生命周期校验 | 拼 SQL、直接返回 Entity |
| `PollDomain` | 按类型选表、执行 SQL、Entity ↔ VO 转换 | 业务规则判断 |
| Mapper | 单表/固定 join 的 SQL | 动态表名、业务分支 |

### 3.3 双域路由（核心设计）

```java
public interface PollDomain {
    TargetType type();

    List<TargetVo> listTargets(TargetQuery q);
    TargetVo getTarget(Long batchId, Long id);
    int insertTarget(TargetVo vo);
    int updateTarget(TargetVo vo);
    int updateTargetStatus(Long batchId, Long id, Integer status);
    int deleteTargets(Long batchId, List<Long> ids);
    long countTargets(Long batchId);

    List<PendingVo> selectPending(Long userId);
    FormVo selectForm(Long detailId, Long userId);
    int markSubmitted(Long detailId, Long userId, Date submitTime);
    int countDetailByTask(Long taskId);
    int countSubmitted(Long taskId);
    List<UnsentVo> selectUnsubmitted(Long taskId);
    int insertDetails(List<DetailRow> rows);
    int deleteDetailsByTask(Long taskId);

    void insertResult(ResultRow row);
    int countResultByTask(Long taskId);
    List<ScoreAggRow> aggregateScores(Long taskId);
    List<ItemJsonRow> selectResultItems(Long taskId);
}
```

- `BzDomain` / `GbDomain` 各注入自己的 5 个 Mapper，SQL 全显式；
- `PollDomainRouter.domain(TargetType)` 返回实现，Service 只依赖接口；
- **不做** `BaseMapper<T>` / `${table}` 拼接，避免 MyBatis 泛型与注入风险。

### 3.4 实体与 VO

| 实体（15） | 对应表 |
|---|---|
| `PollBatch` | `poll_batch` |
| `PollUser`（保留类名，字段改 `gh`/`id`） | `poll_user` |
| `PollWeightRule` | `poll_weight_rule` |
| `PollTask` | `poll_task` |
| `PollBzTarget` / `PollGbTarget` | `poll_bz_target` / `poll_gb_target` |
| `PollBzDetail` / `PollGbDetail` | `poll_bz_detail` / `poll_gb_detail` |
| `PollBzResult` / `PollGbResult` | `poll_bz_result` / `poll_gb_result` |
| `PollBzScoreSnapshot` / `PollGbScoreSnapshot` | 成绩快照 |
| `PollBzItemSnapshot` / `PollGbItemSnapshot` | 分项快照 |
| `SysUserSync` | `sys_user_sync` |

关键 VO：

| VO | 用途 | 关键字段 |
|---|---|---|
| `TargetVo` | 对象列表/详情（两域统一） | id, batchId, targetType, deptType, mc, szdw, zw, gh, sort, status |
| `RosterVo` | 名册列表 | id, gh, xm, szdw, currentIdentity, status, submitted/total |
| `PendingVo` | 我的待办 | detailId, taskId, targetId, mc, szdw, zw, identityType, sort |
| `FormVo` | 填表页 | detailId, targetType, mc, szdw, zw, items |
| `ScoreRowVo` | 结果行 | targetId, mc, szdw, deptType, votes, 三档票数/均分, totalScore, rank, sampleInsufficient, noVote |
| `ItemStatVo` | 分项统计 | itemNo, name, votes, levels[A-E] |
| `ParticipationVo` | 参评率 | targetId, expected, submitted, rate |
| `TaskVo` | 任务列表 | id, batchId, batchName, targetType, status, archiveTime, progress |
| `ReconcileVo` | 对账 | total, submitted, resultCount, consistent |

---

## 4. 数据库访问设计

### 4.1 Mapper 清单（15 个）

| Mapper | 主要方法 | SQL 要点 |
|---|---|---|
| `PollBatchMapper` | list/get/insert/update/countUsers/countTargets/delete | 届列表带“两个任务是否都结束” |
| `PollUserMapper` | list/getByGh/getById/insert/update/updateStatus/delete/selectUnits/count | `uk_batch_gh` 幂等；`selectUnits` 用 `idx_batch_szdw` |
| `PollWeightRuleMapper` | list/selectByDeptType/batchUpsert | 6 行批量保存 |
| `PollTaskMapper` | list/get/selectCurrent/insert/update/finish/selectByBatchType | `uk_batch_type`；`archive_time/by` |
| `PollBzTargetMapper` / `PollGbTargetMapper` | list/get/insert/update/status/delete/count | bz 按 `(batch_id, mc)`；gb 按 `(batch_id, gh)` |
| `PollBzDetailMapper` / `PollGbDetailMapper` | pending/form/markSubmitted/count/progress/unsent/batchInsert/delete | join 目标表 + 任务状态 |
| `PollBzResultMapper` / `PollGbResultMapper` | insert/countByTask/aggregate/selectItems | 聚合按 `task_id`，`idx_task_target` |
| `PollBzScoreSnapshotMapper` / `PollGbScoreSnapshotMapper` | batchInsert/deleteByTask/listByTask | `uk_task_target` |
| `PollBzItemSnapshotMapper` / `PollGbItemSnapshotMapper` | batchInsert/deleteByTask/listByTask | `uk_task_target_item` |
| `SysUserSyncMapper` | insert/list/count | 只增不改 |

### 4.2 关键 SQL

**① 登录取名册 id**

```sql
select id from poll_user
where batch_id = #{batchId} and gh = #{gh} and status = 0;
```

**② 我的待办**

```sql
select d.id detail_id, d.task_id, d.target_id, d.identity_type,
       t.mc, t.szdw, t.zw, t.sort
from poll_bz_detail d
join poll_bz_target t on t.id = d.target_id
join poll_task tk on tk.id = d.task_id
where d.user_id = #{userId} and d.status = 0 and tk.status = 0
order by t.sort, d.id;
```

**③ 表单（带归属校验）**

```sql
select ... from poll_bz_detail d
join poll_bz_target t on t.id = d.target_id
join poll_task tk on tk.id = d.task_id
where d.id = #{detailId} and d.user_id = #{userId} and d.status = 0 and tk.status = 0;
```

**④ 提交抢状态**

```sql
update poll_bz_detail
set status = 1, submit_time = #{now}
where id = #{detailId} and user_id = #{userId} and status = 0;
```

影响 0 行 → 已提交/无权，抛业务异常。随后同事务 `insert poll_bz_result`。

**⑤ 下发矩阵（bz 为例，gb 同构）**

```sql
select #{taskId} as task_id, u.id as user_id, t.id as target_id,
       case when u.current_identity = 'LEADER' then 'LEADER'
            when t.szdw = u.szdw then 'BEN'
            else 'MID' end as identity_type
from poll_user u
join poll_task tk on tk.id = #{taskId}
join poll_bz_target t on t.batch_id = tk.batch_id and t.status = 0
where u.batch_id = tk.batch_id and u.status = 0
  and (u.current_identity = 'LEADER'
       or u.current_identity = 'MID'
       or t.szdw = u.szdw);
```

**⑥ 结果聚合**

```sql
select target_id,
       count(*) as votes,
       sum(identity_type = 'BEN')    as ben_votes,
       sum(identity_type = 'MID')    as mid_votes,
       sum(identity_type = 'LEADER') as leader_votes,
       avg(case when identity_type = 'BEN'    then overall_score end) as ben_avg,
       avg(case when identity_type = 'MID'    then overall_score end) as mid_avg,
       avg(case when identity_type = 'LEADER' then overall_score end) as leader_avg
from poll_bz_result
where task_id = #{taskId}
group by target_id;
```

**⑦ 已归档读快照**

```sql
select s.*, t.mc, t.szdw, t.dept_type
from poll_bz_score_snapshot s
join poll_bz_target t on t.id = s.target_id
where s.task_id = #{taskId}
order by s.total_score desc;
```

**⑧ 对象参评率**

```sql
select t.id target_id, t.mc,
       count(d.id) as expected,
       sum(d.status = 1) as submitted
from poll_bz_target t
left join poll_bz_detail d on d.target_id = t.id and d.task_id = #{taskId}
where t.batch_id = #{batchId} and t.status = 0
group by t.id, t.mc;
```

**⑨ 锁定判定（PollGuard）**

```sql
select exists(
  select 1 from poll_bz_detail d join poll_task tk on tk.id = d.task_id where tk.batch_id = #{batchId}
  union all
  select 1 from poll_gb_detail d join poll_task tk on tk.id = d.task_id where tk.batch_id = #{batchId}
) as locked;
```

### 4.3 索引使用对照

| 查询 | 走哪个索引 |
|---|---|
| 登录取 id | `uk_batch_gh` |
| 我的待办 | `idx_user_status` + 目标表主键 |
| 进度/对账 | `idx_task_status` |
| 对象进度/未交 | `idx_task_target` |
| 结果聚合 | `idx_task_target` |
| 快照读取 | `uk_task_target` |
| 分项快照 | `uk_task_target_item` |
| 跨届查人 | `idx_gh`（gb） |

不新增索引；4 万行量级足够。

### 4.4 批量与分页

- 下发/归档批量写：`BATCH_SIZE=500`，`insert into ... values (...),(...)`；
- 列表分页：`PageHelper.startPage()` + `getDataTable()`；
- 导入：单事务、每 500 行 flush，失败行收集后返回，不整批回滚已成功行？——**设计为整批事务**，失败即全回滚并返回失败清单，避免半套数据；>5,000 行拒绝。

---

## 5. 接口设计

统一返回：`AjaxResult`（单对象）/ `TableDataInfo`（分页）。时间格式 `yyyy-MM-dd HH:mm:ss`。

### M1 届次 `/poll/batch`

| 方法 | 路径 | 权限 | 说明 |
|---|---|---|---|
| GET | `/list` | `poll:batch:list` | 列表 |
| GET | `/{id}` | `poll:batch:list` | 详情 |
| POST | `` | `poll:batch:add` | 新建；检查“同时只有一个进行中届” |
| PUT | `` | `poll:batch:edit` | 改名/年份；已下发拒绝 |
| POST | `/{id}/finish` | `poll:batch:edit` | 两个任务都结束才允许 |
| POST | `/copy/{id}?fromBatchId=` | `poll:batch:edit` | 复制名册+对象，id 重新生成 |
| DELETE | `/{id}` | `poll:batch:remove` | 有票/已下发拒绝 |

### M2 名册 `/poll/roster`

| 方法 | 路径 | 权限 |
|---|---|---|
| GET | `/list?batchId=&gh=&szdw=&status=` | `poll:roster:list` |
| GET | `/units?batchId=` | `poll:roster:list` |
| GET | `/{id}` | `poll:roster:query` |
| POST / PUT | `` | `poll:roster:add` / `edit` |
| PUT | `/{id}/status` | `poll:roster:edit` |
| DELETE | `/{ids}?batchId=` | `poll:roster:remove` |
| POST | `/importData?batchId=` | `poll:roster:import` |
| POST | `/importTemplate` | `poll:roster:import` |
| POST | `/export?batchId=` | `poll:roster:export` |

写接口统一先过 `PollGuard.assertEditable(batchId)`。

### M3 对象 `/poll/target/{type}`（`type` ∈ `bz|gb`）

| 方法 | 路径 | 权限 |
|---|---|---|
| GET | `/{type}/list?batchId=` | `poll:target:list` |
| GET | `/{type}/{id}?batchId=` | `poll:target:query` |
| POST / PUT | `/{type}` | `poll:target:add` / `edit` |
| PUT | `/{type}/{id}/status` | `poll:target:edit` |
| DELETE | `/{type}/{ids}?batchId=` | `poll:target:remove` |
| POST | `/{type}/importData?batchId=` | `poll:target:import` |
| POST | `/{type}/importTemplate` | `poll:target:import` |
| POST | `/{type}/export?batchId=` | `poll:target:export` |

### M4 权重 `/poll/weight`

| 方法 | 路径 | 权限 |
|---|---|---|
| GET | `/list` | `poll:weight:list` |
| PUT | `` | `poll:weight:edit` |
| GET | `/frozen/{taskId}` | `poll:weight:list` |

保存校验：每个 `dept_type` 三个权重和 = 1.00（容差 0.001），权重 ∈ (0,1]。

### M5 任务 `/poll/task`

| 方法 | 路径 | 权限 |
|---|---|---|
| GET | `/list?batchId=&targetType=` | `poll:task:list` |
| GET | `/current/{type}` | 登录 |
| POST / PUT | `` | `poll:task:add` / `edit` |
| POST | `/{id}/dispatch` | `poll:task:dispatch` |
| POST | `/{id}/withdraw` | `poll:task:dispatch` |
| GET | `/{id}/progress` | `poll:task:list` |
| GET | `/{id}/reconcile` | `poll:task:list` |
| POST | `/{id}/finish` | `poll:task:edit` |
| POST | `/{id}/unsent/export` | `poll:task:export` |
| DELETE | `/{ids}` | `poll:task:remove` |

### M6 测评 `/poll/evaluate`（登录即可）

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/pending?type=bz / gb` | 我的待办（分页） |
| GET | `/form/{type}/{detailId}` | 表单 |
| POST | `/submit` | `{type, detailId, overall, subItems}` |
| GET | `/progress` | 我的完成率 |

### M7 结果 `/poll/result`

| 方法 | 路径 | 权限 |
|---|---|---|
| GET | `/score?taskId=` | `poll:result:list` |
| GET | `/items?taskId=&targetId=` | `poll:result:list` |
| GET | `/participation?taskId=` | `poll:result:list` |
| POST | `/export?taskId=` | `poll:result:export` |
| POST | `/items/export?taskId=` | `poll:result:export` |

### M8 档案 `/poll/archive`

| 方法 | 路径 | 说明 |
|---|---|---|
| GET | `/user/{gh}` | 按工号跨届：应评/已交 |
| GET | `/target/gb/{gh}` | 干部历届得分（两跳） |
| GET | `/target/bz/{id}?batchId=` | 班子当前届（注明不可跨届） |

### M9 账号同步 `/poll/sync`

| 方法 | 路径 | 权限 |
|---|---|---|
| GET | `/log` | `poll:sync:list` |
| GET | `/pending?batchId=` | `poll:sync:list` |
| POST | `/run?batchId=` | `poll:sync:run` |

CAS 相关 `/cas/login`、`/cas/callback` 列入 P2，不在本期接口表。

---

## 6. 核心流程设计

### 6.1 生命周期与锁定

| 阶段 | 判定 | 允许 | 禁止 |
|---|---|---|---|
| 准备期 | 该届无 detail | 届/名册/对象/权重/任务 | 投票 |
| 开放期 | 有 detail 且任务 `status=0` | 投票、催票 | 改名册/对象/权重 |
| 冻结期 | 任务 `status=1` | 只读、导出 | 一切写 |
| 归档后 | `archive_time` 非空 | 读快照 | 重算（除非重跑归档） |

`PollGuard` 三个方法：

```java
void assertEditable(Long batchId);   // 名册/对象/权重/届写入口
void assertTaskRunning(Long taskId); // 下发/提交
void assertNoVotes(Long taskId);     // 撤回/删除
```

### 6.2 下发（`IPollDispatchService.dispatch`）

```text
@Transactional
1. task = selectByIdForUpdate(taskId)
2. 校验：status=0、无 result（countResultByTask=0）
3. 校验：名册 > 0、目标 > 0、权重 6 行齐全
4. matrix = domain(task.targetType).buildMatrix(taskId)
5. 为空 -> 抛“没有匹配到对象”
6. deleteDetailsByTask(taskId)
7. 按 500 分片 insertDetails
8. update poll_task.weight_json = 当前 6 行序列化
9. 返回 total
```

### 6.3 提交（`IPollEvaluateService.submit`）

```text
@Transactional
1. userId = RosterContext.currentId()          // gh -> poll_user.id
2. detail = domain(type).selectForm(detailId, userId)
3. 校验 overall ∈ A~E；subItems 键 ∈ itemsOf(type)
4. rows = domain(type).markSubmitted(detailId, userId, now)
5. rows == 0 -> 抛“已提交或无权”
6. domain(type).insertResult(taskId, targetId, identity, UUID32, score, json)
```

并发：第 4 步的 `status=0` 条件 + `uk_task_user_target` 双保险；同一明细两个请求只有一个成功。

### 6.4 算分（`ScoreCalculator`，纯函数）

```java
public final class ScoreCalculator {
    /** 0.2~1.0 折算分，非法等次返回 null */
    BigDecimal scoreOf(String level);
    /** 三来源加权 + 零票来源归一；无任何有效票返回 null */
    BigDecimal total(Long deptType, Map<Identity, BigDecimal> weights,
                     Map<Identity, BigDecimal> avgs, Map<Identity, Integer> votes);
    /** 排名：降序、同分并列（1,1,3）；无票不参与 */
    void rank(List<ScoreRowVo> rows);
}
```

规则：

- 只对 `votes>0 && avg!=null && weight!=null` 的来源加权；
- `weightSum` 为 0 → 返回 `null`（无有效评价），不是 0；
- 总分 `HALF_UP` 保留 2 位；
- 某来源 `votes < 5` → `sampleInsufficient=true`（不改变分数）；
- 同分并列：排名 = 1 + 比它高的人数。

算例（写进单测）：`0.4×0.92+0.2×0.88+0.4×0.90=0.904→0.90`；`0.3×0.85+0.3×0.80+0.4×0.90=0.855→0.86`；中层零票时 40/40 → 50/50。

### 6.5 归档（`IPollArchiveService.finish`）

```text
@Transactional
1. task = selectByIdForUpdate(taskId)
2. 校验 status=0；若 archive_time 非空 -> 已归档，直接返回
3. reconcile：submitted == resultCount，否则抛
4. delete 两张快照 where task_id（幂等）
5. scoreRows = domain.aggregateScores(taskId)   // 三档票数/均分
6. total = ScoreCalculator.total(...)           // 用 task.weight_json
7. batchInsert score_snapshot（含 dept_type、votes、三档均分、total）
8. itemRows = 解析全部 result.sub_items_json，按 (target, item_no) 计数 A~E
9. batchInsert item_snapshot
10. update poll_task set status=1, archive_time=now, archive_by=操作人
11. 若同届两任务都已结束 -> update poll_batch set status=1
```

归档后 `/poll/result/score` 走快照，与归档前实时结果必须逐行相等（验收项）。

### 6.6 对账与三个比率

| 指标 | 公式 | 接口 |
|---|---|---|
| 对账 | `submitted == resultCount` | `/poll/task/{id}/reconcile` |
| 个人完成率 | 我的已交 / 我的应评 | `/poll/evaluate/progress` |
| 对象参评率 | 对象有效票 / 对象应收 | `/poll/result/participation` |
| 全校参与率 | 全校已交 / 全校应评 | `/poll/task/{id}/progress` |

### 6.7 导入 / 导出

| 场景 | 规则 |
|---|---|
| 名册导入 | 列：工号/姓名/单位/身份/状态；按 `(batch_id, gh)` upsert；工号/姓名/单位必填；身份空按 BEN |
| 班子导入 | 列：名称/单位/单位类型/排序；按 `(batch_id, mc)` upsert |
| 干部导入 | 列：工号/姓名/单位/单位类型/职务/排序；按 `(batch_id, gh)` upsert |
| 失败处理 | 整批事务；返回 `新增/更新/失败` 与失败行清单（可下载） |
| 结果导出 | 汇总 xlsx；分项长表 xlsx；不含工号、不含票根 |
| 未交导出 | 任务维度：对象/单位/姓名/工号/身份（仅管理员） |

### 6.8 账号同步（P1 范围）

- 手动预建：名册 `gh` 不在 `sys_user` → 建号（`user_name=gh`、`nick_name=xm`、随机 BCrypt、角色按决策）、写 `sys_user_sync(source='JOB', action='CREATE')`；
- 待建号列表：`poll_user` left join `sys_user` where null；
- 同步日志：分页查 `sys_user_sync`；
- 幂等：`where not exists`；只建不删。

---

## 7. 前端改造

| 页面 | 变化 |
|---|---|
| `batch/index.vue` | 新增：届列表、新建、结束、复制 |
| `roster/index.vue` | 原 `user/index.vue` 改名；加锁定提示、失败清单下载 |
| `target/index.vue` | 两个 tab（班子/干部），字段按类型显隐 |
| `weight/index.vue` | 新增：6 行权重、行内校验、冻结查看 |
| `task/index.vue` | 加撤回、结束归档、进度卡、对账弹窗 |
| `evaluate/index.vue` + `form.vue` | 按 `type` 分菜单；移动端响应式（1500+ 人手机填） |
| `result/index.vue` | 加排名、样本不足/无有效评价标记、参评率、归档标识 |
| `sync/index.vue` | 新增：日志、待建号、手动执行 |

API 文件按模块重建；菜单 SQL 新增 `poll:batch/roster/weight/sync` 权限点，重排 2000~2032。

---

## 8. 迁移与切换

### 8.1 环境

| 环境 | 库 | 用途 |
|---|---|---|
| 开发 | 本机 `pollcz_dev`（从 `pollcz` 复制） | 快速重启用例 |
| 联调 | `guocai/pollcz`（已含真实数据） | 每阶段验收 |
| 回滚 | 旧 jar + `oripoll2`（旧表未动） | 出问题切回 |

后端配置只改 `application-druid.yml` 的 url/user，**不改结构**。

### 8.2 分支与同步

- 从 `xiangmu` 的 `boot4` 拉 `feature/poll-v31`；
- D 盘开发目录无 git：改完同步回 `xiangmu\RuoYi-Vue-springboot4` 再提交；
- 每阶段一个小 commit，tag `poll-v31-phaseN`。

### 8.3 阶段验收（每阶段都跑）

1. `mvn -DskipTests package` 通过；
2. 启动连 `pollcz`，`/poll/*` 冒烟；
3. 数据核对：45/177、9,656/39,784、5,771/23,881；
4. 回归清单：登录、名册、对象、任务、测评、结果、导出。

### 8.4 切换与回滚

- 旧代码只读冻结，不再改 `oripoll2`；
- 新代码在 `pollcz` 通过全链路后，生产切换 = 换 jar + 改库名；
- 回滚 = 旧 jar + 旧库，5 分钟内完成；
- `pollcz` 的 FAKE 票只用于演示，正式环境导入前清。

---

## 9. 测试方案

| 层 | 内容 | 工具 |
|---|---|---|
| 单元 | `ScoreCalculator` 三个算例、零票归一、并列排名、样本阈值 | JUnit 5 |
| 单元 | `PollGuard` 四阶段判定 | Mockito |
| 集成 | 下发 → 我的待办 → 提交 → 对账 → 归档 → 读快照 | Spring Boot Test + `pollcz_dev` |
| 并发 | 同一 detail 两个线程提交，只成功一次 | 线程池 + 断言 |
| 数据 | 归档前后 `/score` 逐行相等；总分和 4,838.2 / 20,015.8 | SQL 断言 |
| 性能 | 下发 4 万行 < 10s；结果页 < 2s；归档 < 10s | 计时 |
| 前端 | 移动端 375px 填表、导出下载、权限菜单 | 手工 + 截图 |

验收基线（来自 `pollcz`）：

| 项 | 期望 |
|---|---|
| 名册 / 对象 | 1,516 / 45+177 |
| 待办 | 9,656 + 39,784 |
| 票 | 5,771 + 23,881 |
| 对账 | 两任务 `submitted == result` |
| 总分和 | 4,838.2 / 20,015.8 |

---

## 10. 工作量与里程碑

| 阶段 | 内容 | 人日 | 交付 |
|---|---|---|---|
| P0 | 分支、`pollcz_dev`、配置切换、旧代码冻结 | 1 | 可启动的空壳 |
| P1 | 枚举、15 实体、15 Mapper、`PollDomain` 双域、`ScoreCalculator`、`PollGuard` | 4 | 编译通过 + 单测 |
| P2 | 届、名册、对象、权重（M1~M4） | 5 | 四个管理页接口 |
| P3 | 任务、下发、撤回、进度、对账、归档（M5） | 5 | 全链路后端 |
| P4 | 测评端（M6） | 3 | 待办/表单/提交 |
| P5 | 结果、排名、分项、参评率、导出（M7） | 4 | 结果页接口 |
| P6 | 档案 + 账号同步（M8/M9，不含 CAS） | 2 | 档案/同步接口 |
| P7 | 前端 8 个页面 + 菜单 SQL | 8 | 可点通 |
| P8 | 联调、数据回归、性能、修缺陷 | 4 | 验收报告 |
| **合计** | | **36** | 含 15% 缓冲约 30~36 |

CAS 另计 4~6 人日（P2 排期）。

关键路径：P1 → P3 → P5；P2/P4 可并行；P7 依赖 P2/P3 的接口定型。

---

## 11. 风险

| # | 风险 | 影响 | 应对 |
|---|---|---|---|
| 1 | API 改名导致前端大面积改 | P7 超期 | 先冻结接口表；前端按模块并行；旧路径不保留 |
| 2 | 双域复制粘贴漏改 | 班子/干部结果不一致 | 两域共用 VO + 同一套单测跑两遍；SQL 对照 review |
| 3 | Long/String 迁移遗漏 | 运行期类型转换错 | 编译期强类型；全局搜 `String targetId/userId` |
| 4 | 归档 JSON 解析与实时口径不一致 | 分数对不上 | 同一 `ScoreCalculator`；归档前后逐行比对 |
| 5 | 权重归一边界 | 零票对象算成 0 | 明确返回 null，页面显示“无有效评价” |
| 6 | 导入 upsert 撞唯一键 | 半套数据 | 整批事务 + 唯一键幂等 |
| 7 | 菜单/权限点重建漏项 | 403 | 菜单 SQL 与接口表一一核对 |
| 8 | 演示库 FAKE 票 | 正式环境匿名失效 | 正式导入前清票；代码不依赖票根格式 |

---

## 12. 需要拍板

1. **API 是否按本方案改名**（`/poll/user` → `/poll/roster`、对象按 `/{bz|gb}` 分路径）。改名更清晰，但要求前端同批重写；如果只想先让后端跑起来、前端少改，可以保留旧路径，工期约省 3~4 人日。
2. **CAS 本期做不做**。建议不做，先做“同步日志 + 手动预建”；CAS 涉及统一认证对接、nonce/ticket 校验，至少 4~6 人日。
3. **自动建号给什么角色**。建议 `role_id=2`（评议人，只能看测评菜单）；若组织部要求“首次登录必须改密码”，再补强制改密逻辑。
4. **前端是否与后端同批交付**。同批则按 36 人日排；先后端后前端则先交接口 + Swagger，前端另排 8 人日。

确认这 4 条后，按 P0→P1 开工；P1 结束我会给出可编译的骨架和一份 `ScoreCalculator` 单测结果。

## 13. 实现修订（v3.2，2026-11-26）

> 本节记录按"高内聚低耦合"目标对 §3.2/§3.3 的落地修正，代码以本节为准。

### 13.1 接口隔离：PollDomain 拆成 3 个窄接口

原设计把对象/明细/结果/快照 19 个方法塞进一个 `PollDomain`，实现时膨胀到 33 个，违背接口隔离：
调用方被迫依赖大量用不到的方法，加一个域内方法要两个实现都改。

修订后按职责拆分：

| 接口 | 方法数 | 职责 | 依赖方 |
|---|---|---|---|
| `TargetStore` | 9 | 对象列表/详情/增改/启停/删除/导入导出 | `PollTargetServiceImpl` |
| `DetailStore` | 12 | 下发矩阵/明细计数/我的待办/表单/提交/未交 | `PollTaskServiceImpl`、`PollRosterEvalServiceImpl` |
| `ResultStore` | 10 | 实时聚合/归档快照读写/参评率 | `PollTaskServiceImpl.finish`、`PollResultServiceImpl` |
| `PollDomain` | 2（type/label） | 组合接口，仅需要全部能力时依赖 | `PollDomainRouter` |

`PollDomain extends TargetStore, DetailStore, ResultStore`，Service 一律依赖窄接口。

### 13.2 返回契约：去掉 Map<String,Object>

原设计只规定 `AjaxResult`/`TableDataInfo`，未约束载荷类型，实现中 7 个接口返回无类型 Map，前端靠约定、Swagger 无法生成、改字段无编译期保护。

修订后全部显式 VO，字段名与旧 JSON 保持一致（前端零改动）：

| 接口 | VO |
|---|---|
| `/poll/task/{id}/progress`、`/reconcile` | `PollTaskProgressVo` |
| `/poll/evaluate/progress` | `PollMyProgressVo`（含 bz/gb） |
| `/poll/result/items` | `PollItemStatVo`（含 Item/Level 内部类） |
| `/poll/result/participation` | `PollParticipationResultVo` |
| `/poll/weight/frozen/{id}` | `PollFrozenWeightVo` |

### 13.3 消除重复逻辑

原两个域实现各 514/528 行，其中 34 个方法逐行同构（约 870 行复制）。修订后：

- `PollDomainSupport`：分批写入、百分比、公共字段校验；
- `TargetImporter`：导入的"循环+行号+失败汇总+upsert 计数"模板，用 `Hooks<T>` 注入域差异；
- 快照实体转换统一用 `BeanUtils.copyProperties`（两域实体字段同名），替代手写 13 行 setter；
- 域实现只保留：实体↔VO 转换、唯一键（班子 mc / 干部 gh）、必填规则、Excel 列结构。

剩余 `return mapper.xxx()` 直接转发各 17 行（两域 34 行）属于声明式接线，mapper 签名不变时无需维护。

### 13.4 其他修订

- **常量单一真相源**：删除 `PollConstants.TARGET_TYPE_BZ/GB`，统一用 `PollEnums.TargetType`；`itemsOf(long)` 委托 `TargetType.fromCode`。
- **权限补全**：`/poll/task/current/{type}` 增加 `@PreAuthorize("@ss.hasPermi('poll:task:list')")`。
- **§3.2 表述修正**：原文"Domain 禁止业务规则判断"与 D2"域内封装双域差异"矛盾。正确口径是——**跨域业务规则在 Service（生命周期、锁定、对账、归档顺序），域内规则在 Domain（必填、唯一键、评价项数量、Excel 版式）**。
- **PageHelper 约束**：`startPage()` 必须紧邻目标查询；若 Service 在列表查询前还有别的查询，必须在 Service 内开启分页（M6 曾因 Controller 先 startPage 导致分页套到 `selectCurrentTask` 的 `limit 1` 上报错）。

### 13.5 量化结果

| 指标 | 修订前 | 修订后 |
|---|---|---|
| `Map<String,Object>` 返回 | 7 | **0** |
| `List<?>` / `Object` 类型擦除 | 4 | **0** |
| 按类型分支（`isBz`/`switch`） | 46 | **1**（仅 Router） |
| 域对象接口方法数 | 33（单接口） | 9 / 12 / 10（三个窄接口） |
| 域实现中"有逻辑的重复" | ~300 行 | 0（集中到 Support/Importer） |