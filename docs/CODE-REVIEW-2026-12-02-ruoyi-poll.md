# ruoyi-poll 模块代码评审（2026-12-02）

## 结论：**打回**

3 条 Critical，其中 C1 会让任务进入「无法归档、也无法撤回、也无法删除」的死结（与 12-02 已踩过的 `weight_json` 死结同一形态）。按流程 Critical 阻断推进，建议先修 C1/C2/C3 再做 D 阶段端到端验收——否则验收只会在真库上重现这批问题。

| 级别 | 数量 | 说明 |
|---|---|---|
| Critical | 3 | 数据不一致 / 归档错分 / 越权投票 |
| Major | 9 | 可真实触发，用户可见或条件性 |
| Minor | 12 | 风格、语义、死代码 |

评审范围：`ruoyi-poll` 全部 9 个 Controller、9 个 Service 实现、support/domain 层、11 个 Mapper XML 与接口、2 个测试类。方法与证据：先分三条线并行通读，再对每条 Critical/Major 逐个打开原始文件行号复核；本文所有行号均为复核时实读。

---

## Critical

### C1 撤回/下发/删除只做「先查票数」不做互斥，与提交并发会留下孤儿结果行，任务卡死

- 位置：`support/PollGuard.java:42-49`；`service/impl/PollTaskServiceImpl.java:212-223`（withdraw）、`:154-208`（dispatch）、`:127-150`（delete）；`resources/mapper/poll/PollBzMapper.xml:232-234`（deleteDetails）
- 证据：
```java
// PollGuard.assertNoVotes —— 纯读，不加锁
int votes = pollGuardMapper.countVotes(taskId);
if (votes > 0) { throw new ServiceException("该任务已有 " + votes + " 张投票…"); }
```
```xml
<!-- 删除不区分是否已提交 -->
<delete id="deleteDetails">
    delete from poll_bz_detail where task_id = #{taskId}
</delete>
```
- 为什么是问题：全模块唯一的行锁是归档用的 `selectPollTaskByIdForUpdate`（`PollTaskMapper.xml:116-119`），`submit`、`withdraw`、`dispatch` 都没有。可复现交错：
  1. 评议人点提交：`markSubmitted` 把明细 `status` 改 1 并持有该行锁；`insertResult` 写结果行；
  2. 管理员此刻点撤回：`countVotes` 在结果表快照里仍是 0（未提交不可见）→ 通过检查 → `delete from poll_bz_detail where task_id=?` 撞上被锁的明细行，**等待**；
  3. 提交先提交事务，撤回的 delete 随后执行，删掉的是已提交的明细行，结果行留下。
- 后果：`progress` 显示 `submitted=0 / resultCount=1`，`finish` 被对账拦住（`PollTaskServiceImpl.java:289-294`）；想补救却发现 `dispatch` 和 `delete` 都被同一个 `assertNoVotes` 挡住（结果行还在）→ **任务永久卡死，只能手工改库**。`dispatch` 与 `submit` 并发同理（`BzDomain.java:245-256` 也是先 delete 再 insert）。
- 修法（两层，缺一不可）：
  1. `withdraw` / `dispatch` / `deletePollTaskByIds` 开头改用 `selectPollTaskByIdForUpdate`，与 `finish` 对齐，把整个生命周期串行到任务行上；
  2. 兜底：`deleteDetails` 加 `and status = 0`，并在 `withdraw` 里校验影响行数——已提交的明细绝不能被撤回删除。
- 验证方式：这一条单测很难覆盖，建议在 D 阶段用两个并发请求（一个 submit、一个 withdraw）打真实库验证；至少要为「deleteDetails 只删未提交」补一条 SQL 级断言。

### C2 冻结权重 JSON 解析失败被静默吞掉，归档按「当前规则」落快照，分数永久错

- 位置：`service/impl/PollTaskServiceImpl.java:377-411`（`:393-396` catch 块）；同一份逻辑复制在 `service/impl/PollResultServiceImpl.java:223-257`（`:239-242`）
- 证据：
```java
catch (Exception ignored)
{
    // 冻结 JSON 损坏时回退到当前规则
}
...
if (out.isEmpty()) { /* 读 poll_weight_rule 当前 6 行 */ }
```
- 为什么是问题：`weight_json` 在 `dispatch` 时冻结（`PollTaskServiceImpl.java:206`），本意是「改规则只影响后续任务」。这里一旦解析异常或解析出空数组，就悄悄换成**当前**规则算总分。管理员事后调过权重的话，归档快照会按新权重永久落库，且页面无任何提示；实时报表同样偏移。归档是不可逆动作，这类错误发现时通常已经出了测评结果。
- 修法：`parseWeights` 在 `weightJson` 非空但解析失败时抛 `ServiceException("任务冻结权重已损坏，禁止归档/统计")`；只有 `weightJson` 为空（准备期）才允许回退当前规则。两份重复实现一并收敛（见 M6）。

### C3 账号同步给整批评议人设同一已知口令 `admin123`

- 位置：`service/impl/PollSyncServiceImpl.java:30`、`:56-60`
- 证据：
```java
/** 演示/联调初始密码 */
private static final String INIT_PASSWORD = "admin123";
...
String password = SecurityUtils.encryptPassword(INIT_PASSWORD);
int rows = pollSyncMapper.insertAccount(row.getGh(), row.getXm(), password);
```
- 为什么是问题：注释自己承认是演示用。但 `run()` 是正式业务入口，建出的是 role=2 评议人账号；工号在名册与导出 Excel 里人人可见，于是任何拿到名单的人都能以任意评议人身份登录并投票，而且事后无法从结果表追查（结果表按设计只存身份、不存工号）。测评系统的匿名性依赖「只有本人能投」，这条直接击穿。
- 修法：初始密码用 `SecureRandom` 逐人生成并强制首登改密；口令/开关从配置读，缺配置时拒绝建号而不是回退默认值；有 CAS 就走 CAS（`docs/db-design/CAS-LOGIN-IMPLEMENTATION-2026-11-26.html` 已有方案）。

---

## Major

### M1 对象列表分页 total 恒等于当前页条数

- 位置：`controller/PollTargetController.java:62-65`；根因 `support/domain/BzDomain.java:67-75`（Gb 同构 `:70-78`）；`ruoyi-common/.../BaseController.java:89`
- 证据：
```java
startPage();
List<PollTargetRow> list = pollTargetService.selectTargetList(parseType(type), query);
return getDataTable(list);
```
```java
List<PollBzTarget> list = targetMapper.selectBzTargetList(toQuery(query));
List<PollTargetRow> rows = new ArrayList<>(list.size());   // Page 被复制成 ArrayList
```
- 为什么是问题：`getDataTable` 用 `new PageInfo(list).getTotal()`，list 不是 `Page` 时 total 取 `list.size()`。域层把 PageHelper 的 `Page` 复制成普通 ArrayList，分页器 total 永远是每页条数（点第 2 页也显示「共 10 条」）。同类列表（任务、名册、同步日志）都直接返回 Mapper 的 `Page`，只有对象列表失真。
- 修法：让 Mapper 直接返回 `PollTargetRow`（resultType 映射），或复制后 `rows = new Page<>(); 保留 total`；顺手把 `batchId` 校验提到 `startPage()` 之前，避免异常路径残留 ThreadLocal 分页参数。

### M2 对象启停接口放过空串与 null，严格模式 500、非严格模式静默改状态

- 位置：`service/impl/PollTargetServiceImpl.java:80-88`
- 证据：
```java
if (StringUtils.isNotEmpty(status) && !"0".equals(status) && !"1".equals(status))
{
    throw new ServiceException("状态只能是 0（启用）或 1（停用）");
}
return domain(type).updateTargetStatus(batchId, id, status);
```
- 为什么是问题：`?status=`（空）或 `status=null` 时 `isNotEmpty` 为 false，校验被跳过，SQL 变成 `set status = ''` / `= null`。`poll_bz_target.status` 是 `tinyint NOT NULL`，严格模式抛 1366（500），非严格模式静默转 0——**把停用对象改回启用**。对比 `PollUserServiceImpl` 同名字段用的是 `!"0".equals && !"1".equals`，是对的。
- 修法：改成无条件 `if (!"0".equals(status) && !"1".equals(status)) throw ...`。

### M3 建届是「先查后插」，无事务、无数据库兜底，可落出两个进行中届

- 位置：`service/impl/PollBatchServiceImpl.java:46-66`（无 `@Transactional`）
- 证据：
```java
if (pollBatchMapper.countRunning(null) > 0)
{
    throw new ServiceException("已有进行中的届，请先结束它再新建");
}
batch.setStatus(0);
return pollBatchMapper.insertPollBatch(batch);
```
- 为什么是问题：业务上「同一时间只能有一个进行中届」是全系统的前提（工作台、`selectCurrentTask` 都按它取数），但它只由这段 check-then-act 维护。`poll_batch` 只有 `uk_batch_name`（`02_business_v31.sql:42`）。双击或两个管理员并发新增，两条都通过检查 → 两个进行中届，之后 `poll_user.currentRoster` 与工作台取到哪一届取决于 id 顺序，可能给用户推错届的待办。
- 修法：方法加 `@Transactional`，并用固定单例行 `select ... for update`（或 `insert ... select ... where not exists`）串行化；能改表的话补一个「status=0 唯一」的函数索引。

### M4 归档行锁顺带锁住届次行，同届其余任务与届编辑全被串行阻塞

- 位置：`resources/mapper/poll/PollTaskMapper.xml:116-119` + 基片段 `:34-35`
- 证据：
```xml
<select id="selectPollTaskByIdForUpdate" resultMap="PollTaskResult">
    <include refid="selectPollTaskVo"/>   <!-- 内含 join poll_batch b on b.id = t.batch_id -->
    where t.id = #{id} for update
</select>
```
- 为什么是问题：`FOR UPDATE` 会锁住 join 命中的所有基表行，这里除任务行还锁了届次行，而它位于归档事务里（后面还要批量写快照）。结果：同届另一个任务归档、届改名、`updateBatchStatus` 都在整个归档期间排队；两个任务先后归档时几乎必然互相等锁（当前是顺序归档所以没暴露，一旦有人点「全部结束」就是长等待）。
- 修法：只锁任务行——`select id from poll_task where id=#{id} for update` 后另查展示字段，或 MySQL 8 用 `for update of t`。

### M5 「没人评」被写成 0 分，报表无法与「真 0 分」区分

- 位置：`service/impl/PollTaskServiceImpl.java:300-306`；配套 `support/ScoreCalculator.java:76-79`、`:138`
- 证据：
```java
BigDecimal total = ScoreCalculator.total(row, weights.get(...));
row.setTotalScore(total == null ? BigDecimal.ZERO : total);   // null → 0
```
- 为什么是问题：`ScoreCalculator` 的契约写得很清楚「无任何有效票返回 null，不返回 0」（类注释第 4 条），`rank()` 也靠 `totalScore == null` 判 noVote 并踢出排名。但归档这一行把它改成 0：零票对象以 0.00 进入快照，`poll_bz_score_snapshot.total_score` 又是 `NOT NULL DEFAULT 0.00`，于是「没人评」与「评了但确实 0 分」在归档后彻底不可分；报告里没人评的对象会以 0 分正经地排最后一名。
- 修法：`ScoreRowVo` 加显式 `noVote` 标记（别用 null 兼职状态位），归档列允许 NULL 或加 `no_vote` 列；`rank()` 改用 `votes == 0 || noVote` 判定。

### M6 GbDomain 与 BzDomain 约 92% 重复：40 个方法里 20 个逐字相同

- 位置：`support/domain/GbDomain.java:51-392` vs `support/domain/BzDomain.java:51-392`（504 / 490 行）
- 证据：
```java
// 两文件 215-219 行逐字一致
@Override
public int countDetails(Long taskId)
{
    return mapper.countDetails(taskId);
}
```
- 为什么是问题：把标识符归一（Gb→Bz、干部→班子）后 diff，只有约 40 行不同。20 个方法完全一致，15 个只差表名/实体类型，5 个真差异（`toRow`/`toQuery`/`toEntity`/`normalize`/`validateRow`）。代价已经在付：C2 的权重解析就是**同一份逻辑抄了两份**，修一处漏一处；任何口径调整（比如统计加 `status` 过滤）都要改两个文件。`importTargets` 里 61 行匿名 `Hooks` 样板也是复制粘贴。
- 修法（分两步，别一次动完）：第一步只上移 20 个纯委托方法 + `normalize` 尾部相同的 21 行默认值逻辑，用现有测试兜住；第二步再抽 Mapper 泛型或模板方法。**不要合并表**——`uk_batch_gh + gh/zw` 与 `uk_batch_mc` 是真实 schema 差异。风险点：`BeanUtils.copyProperties` 字段不匹配是静默忽略，泛型化后必须补一条「快照字段逐个赋值」的断言。

### M7 名册与档案查询把两套明细表 UNION ALL 全量物化后再过滤

- 位置：`resources/mapper/poll/PollUserMapper.xml:73-84`；`resources/mapper/poll/PollArchiveMapper.xml:41-48`
- 证据：
```xml
from (
    select user_id, task_id, status from poll_bz_detail
    union all
    select user_id, task_id, status from poll_gb_detail
) d
join poll_task t on t.id = d.task_id
where t.batch_id = #{batchId} and t.status = 0
```
- 为什么是问题：派生表里没有任何谓词，`batch_id` 条件落在 union **之外**的 `poll_task` 上，优化器无法把它推回各分支，两套明细表按全历史规模物化；名册页还叠加 PageHelper 的 count 查询，等于跑两遍。档案页 `selectUserHistory` 同形，查单人历史也要扫全量。当前数据量可能只有万级不痛，但这是「历史届越多越慢」的结构性问题——正是上次收尾时把 17 个届归档掉的场景。
- 修法：把届/用户过滤下推进每个分支——`select d.user_id, d.task_id, d.status from poll_bz_detail d join poll_task t on t.id = d.task_id where t.batch_id=#{batchId} and t.status=0`，gb 分支同构，再 union；档案页改为先在分支内按 `u.gh` 取 `user_id`。每分支可命中 `idx_task_status`。

### M8 账号同步 `run` 千人级长事务 + 逐人 N+1

- 位置：`service/impl/PollSyncServiceImpl.java:46-83`
- 证据：
```java
for (PollAccountRow row : pending)
{
    int rows = pollSyncMapper.insertAccount(...);
    Long userId = pollSyncMapper.selectUserIdByUserName(row.getGh());   // 每人一次
    pollSyncMapper.insertUserRole(userId, ROLE_EVALUATOR);              // 每人一次
    pollSyncMapper.insertSyncLog(log);                                  // 每人一次
}
```
- 为什么是问题：整个 `run` 一个事务，每个人 4 次往返，名册上千人时是四千次往返的长事务，期间持有 `sys_user` 写锁，登录与名册导入都可能被阻塞；末尾还再查一次 `selectPending` 做全表扫描。
- 修法：按 200~500 条分批提交；一次查出 `gh → user_id` 映射，角色与日志批量插入；事务只包单批。

### M9 工号先判空后 trim，纯空格工号能入库

- 位置：`service/impl/PollUserServiceImpl.java:245-259`
- 证据：
```java
if (StringUtils.isEmpty(u.getGh())) { throw new ServiceException("工号不能为空"); }
...
u.setGh(u.getGh().trim());   // trim 在判空之后
```
- 为什么是问题：Excel 里 `"   "` 能过校验，trim 后是空串落库。这条名册记录按 gh 匹配不到任何 `sys_user`，永远收不到待办，也不会在「未匹配」提示里出现（那个提示查的是 szdw）；再导一条空格工号会撞 `uk_batch_gh` 让整批回滚，报错信息还指不到行。
- 修法：先 trim 再判空（或直接 `isBlank`），报错带行号；`xm`/`szdw` 同样处理。

---

## Minor

| # | 问题 | 位置 | 影响 | 建议 |
|---|---|---|---|---|
| m1 | `itemsOf` 非法类型静默返回干部 5 项 | `constant/PollConstants.java:126-151` | 类型为 null/非法时票面按干部项走，靠 DDL CHECK 兜底 | `else if (GB)` + 末尾抛异常 |
| m2 | Router 把非法 code 报成「不能为空」 | `support/domain/PollDomainRouter.java:44-46` | 排障方向被带偏 | 先判 null，再判 `fromCode == null` 报「不支持的类型：9」 |
| m3 | 任务编辑接口是永远抛异常的死接口 | `controller/PollTaskController.java:82-89` + `PollTaskServiceImpl.java:121-125` | 前端/文档误以为可编辑 | 删接口与 `poll:task:edit` 权限 |
| m4 | 复制名册用 edit 权限但打 INSERT 日志 | `controller/PollBatchController.java:83-90` | 权限模型与操作语义错位 | 改 `poll:batch:add` 或新增 `:copy` |
| m5 | 同步日志手拼 JSON | `service/impl/PollSyncServiceImpl.java:76-77` | 姓名含引号即写入非法 JSON | 用 `JSON.toJSONString` |
| m6 | 建号存在性判断与取 userId 的 `del_flag` 口径不一致 | `resources/mapper/poll/PollSyncMapper.xml:33-43` | 工号曾被软删时：跳过建号 → 取不到 userId → 角色写空 | 两处对齐，或复活账号 |
| m7 | `countVotes` 同时扫两域结果表 | `resources/mapper/poll/PollGuardMapper.xml:20-23` | 另一张表恒为 0，多一次扫描 | 按 task 类型路由，或注释说明 |
| m8 | `deleteSnapshots` 恒返回 1，`insert*` 返回入参 size | `support/domain/BzDomain.java:356-377` | 影响行数造假，幂等/监控失去意义 | 返回真实影响行数或改 `void` |
| m9 | `exportTargets` 缺 batchId 守卫 | `support/domain/BzDomain.java:202-210` | `query=null` 直接 NPE；batchId 空导出空表还提示成功 | 首行加 `requireBatch(query)` |
| m10 | `scoreOf` 两套实现，非法值一个返回 null 一个返回 0 | `support/ScoreCalculator.java:37-44` vs `constant/PollConstants.java:84-88` | 提交路径落 0 分而非报错，拉低均分 | 收敛为一处，非法值抛异常 |
| m11 | 状态判断用魔法值，`assertRunning` 是死代码（0 调用） | `support/PollGuard.java:54-60` | 第二套状态口径，守卫未真正生效 | 统一走 `PollConstants`，删或接入 |
| m12 | update 复用新建的 `normalize` 默认值 | `support/domain/GbDomain.java:107-109, 448-486` | 部分更新会把停用对象静默改回启用、sort 清零 | 拆 `normalizeForInsert/Update` |

---

## 已核实无问题的部分

写清楚这些，是为了让你知道哪些地方不用再反复看：

1. **SQL 注入面为零**：11 个 XML 中 `${}` 出现 0 次（逐文件 `grep -c` 核对），排序与 `in` 条件全部走 `#{}` + `<foreach>`，无字符串拼接。
2. **事务注解**：13 处 `@Transactional` 全部带 `rollbackFor = Exception.class`，多步写都有覆盖；未发现同类内部调用绕过代理（唯一的 `reconcile → progress` 是只读）。
3. **提交幂等**：`markSubmitted` 是条件更新（`PollBzMapper.xml:195-201`：`status=0 and task 进行中 and archive_time is null`），返回 0 行即报「已被提交」，重复提交打不穿；`markSubmitted` 与 `insertResult` 在同一事务内。
4. **归档防重复**：`finish` 用 `for update` 锁任务行后再校验 `archive_time`，重复归档会被拒（锁范围问题见 M4，但正确性没问题）。
5. **权限覆盖**：8 个 Controller 的写接口逐条核对均有方法级 `@PreAuthorize`（Batch 7 / Result 5 / Sync 3 / Target 9 / Task 11 / User 10 / Weight 4 / Archive 3）。`PollEvaluateController` 无注解，但 4 个接口全部按登录人反查当前届名册，读/提交都带 `user_id` 条件，且全局 `anyRequest().authenticated()`，不构成水平越权。
6. **跨届越权**：所有 update/delete 都是 `batch_id + id` 双条件，前端单传 id 改不到别的届。
7. **算分本身是干净的**：全程 `BigDecimal`，只在最后 `divide(...,2,HALF_UP)` 舍入一次；`weightSum=0` 返回 null 不除零；零票来源按规则剔除、权重自动归一；并列名次 1,2,2,4 实现正确；样本不足阈值 5 的边界（0/4/5）正确。问题出在**调用方如何使用 null**（M5），不在算法。
8. **批量写入**：`insertInBatches` 空列表直接返回、批次上界取 min，无越界；分发矩阵为空会明确报错而不是静默成功。
9. **XML 无全表写**：未发现缺 where 的 update/delete，也无 `select *`。

---

## 建议修复顺序

1. **先堵 C1**（任务行锁 + `deleteDetails` 只删未提交）。它是唯一能让任务进入死结的问题，且和上次 `weight_json` 死结同源——都是「没有兜底的状态机」。修完必须在真库上并发验证一次。
2. **C2 + M5** 一起做：都在归档算分链上，一个把错误显式化，一个把 null 语义保留。这两条一改，归档快照的可信度才算立住。同步收敛两份 `parseWeights`。
3. **C3** 独立修，涉及部署配置和密码策略，可能需要和 CAS 一起排期。
4. **M1/M2/M9/M3** 四件小事，半天可完成，都值得顺手补单测。
5. **M6 双域合并**单独排期，先补 characterization 测试再动结构——现在 `service` 层测试是 0，动了就没安全网。
6. **M4/M7/M8** 属于真库压力下的表现问题，放 D 阶段验收时按实测数据决定优先级。

## 评审局限

- 没有可用的 MySQL 客户端，未能 `EXPLAIN` 验证 M7 的执行计划，也没能拿到线上数据量给性能问题定级——M7 的严重度取决于历史明细表规模，请以真实行数校准。
- 并发类结论（C1、M3）来自代码路径推演，未经并发压测复现；C1 的交错在 InnoDB 行锁语义下成立，但建议真库复现一次再动手改，避免修错方向。
- 前端未纳入本次评审（`RuoYi-Vue3`），M1 的分页失真在前端表现为「总数恒等于页大小」，需前端联调确认。
