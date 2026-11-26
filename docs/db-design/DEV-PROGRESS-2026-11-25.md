# oripoll2 v3.1 模块开发进度（2026-11-25）

> 用途：上下文压缩/换轮后恢复现场。以本文 + 代码 + 本地库为准。
> 开发依据：`PROMPT-MODULE-DEV-2026-11-25.md`（一轮一个模块）、`MODULES-2026-11-22.md`、`DATABASE-GUIDE-2026-11-22.md`。

## 0. 环境现状

| 项 | 值 |
|---|---|
| 后端代码 | `D:\RuoYi-Vue-springboot4`（无 git） |
| 前端代码 | `D:\RuoYi-Vue3-master` |
| 测试库 | 本机 `pollcz`（从 `pollcz_e2e` 克隆，46 表 / 1,516 名册 / 45+177 对象 / 49,440 待办 / 29,652 票） |
| 数据源 | `application-druid.yml` → `localhost:3306/pollcz`，root |
| 旧库 | `oripoll2` 原样保留（回滚用），未改 |
| 远程 | `guocai / 192.168.12.36:3307 / pollcz` 未动 |
| 后端进程 | 8080，M2 构建启动（pid 每次重启会变） |
| 登录 | `admin / admin123`；本地 `sys_config` 的 `sys.account.captchaEnabled=false`（联调前改回 true） |
| 菜单补丁 | `db-design/sql/poll-m1-menu-20261125.sql`、`poll-m2-menu-20261125.sql`，已打到本地 pollcz |

## 1. 构建 / 启动 / 冒烟命令

```powershell
$env:JAVA_HOME = "D:\idea\IntelliJ IDEA 2024.3.7\jbr"
$mvn = "D:\idea\IntelliJ IDEA 2024.3.7\plugins\maven\lib\maven3\bin\mvn.cmd"

# 停旧进程（释放 jar）后构建
& $mvn -f "D:\RuoYi-Vue-springboot4\pom.xml" -pl ruoyi-admin -am -DskipTests -q package

# 启动
& "$env:JAVA_HOME\bin\java.exe" -jar "D:\RuoYi-Vue-springboot4\ruoyi-admin\target\ruoyi-admin.jar"

# 前端构建
cmd /c "cd /d D:\RuoYi-Vue3-master && D:\nodejs\npm.cmd run build:prod"
```

冒烟要点：

- 登录 `POST /login` 拿 token（验证码已关）；
- 真实届 `batchId=1` 已下发，名册/对象/权重写入会被 `PollGuard` 拒绝，这是正确行为；
- 要验证写接口，用临时届：`update poll_batch set status=1 where id=1;` → `POST /poll/batch` 建临时届 → 测完删届 → `update poll_batch set status=0 where id=1;` 复原。

## 2. 模块状态

| 模块 | 状态 | 关键产物 |
|---|---|---|
| M10 公共支撑 | 完成 | `constant/PollEnums.java`、`support/ScoreCalculator.java`、`support/PollGuard.java`、`domain/vo/ScoreRowVo.java`、`mapper/PollGuardMapper.java` + XML |
| M1 届次 | 完成 | `PollBatch` 实体、`PollBatchMapper` + XML、`PollBatchServiceImpl`、`PollBatchController`（`/poll/batch`）、`views/poll/batch`、菜单 2030~2033 |
| M2 名册 | 完成 | `PollUser` 实体（id bigint + gh）、`PollUserMapper` + XML、`PollUserServiceImpl`、`PollUserController`（`/poll/roster`）、`api/poll/roster.js`、`views/poll/roster`、菜单 2004/2013~2017/2025 |
| M3 对象 | 完成 | `PollBzTarget` / `PollGbTarget` 实体、两套 Mapper + XML、`PollTargetServiceImpl`（按 TargetType 分支）、`PollTargetController`（`/poll/target/{bz|gb}`）、`api/poll/target.js`、`views/poll/target`（两个 tab）、菜单 2011/2018/2020~2024 |
| M4 权重 | 完成 | `PollWeightRuleMapper` 扩展（按组合取行、只改权重、冻结任务查询）、`IPollWeightService`/`Impl`、`PollWeightController`（`/poll/weight`）、`PollFrozenTaskVo`、`api/poll/weight.js`、`views/poll/weight`、菜单 2050/2051 |
| M5 任务与下发 | 完成 | 8 个域实体、`PollBzMapper`/`PollGbMapper`（detail/result/两张 snapshot）、`PollTaskMapper` 归档字段与 `finishTask/forUpdate`、`PollTaskServiceImpl`（下发/撤回/进度/对账/归档）、`PollTaskController`（`/poll/task`）、`api/poll/task.js`、`views/poll/task`、菜单 2005/2007~2009/2019/2055 |
| M6 在线测评 | 完成 | `IPollRosterEvalService`/`PollRosterEvalServiceImpl`（待办/表单/提交/进度）、`PollEvaluateController` 改 `/pending`、`/form/{type}/{id}`、`/submit`、`/progress`；`PollBzMapper`/`PollGbMapper` 补 pending/form/markSubmitted/insertResult/countMy*；`api/poll/evaluate.js`、`evaluate` 页面按 `?type=` 适配 |
| M7 结果统计 | 完成 | `IPollResultService`/`PollResultServiceImpl`（实时/快照双路径、`ScoreCalculator.rank`）、`PollResultController`（`/score`、`/items`、`/participation`、两个导出）；两套 Mapper 补 score/snapshot/item/participation 查询；`ScoreRowVo` 补 Excel 注解；`api/poll/result.js`、`views/poll/result` 重写 |
| M8 档案 | 完成 | `IPollArchiveQueryService`/`Impl`、`PollArchiveMapper` + XML、`PollArchiveController`（`/user/{gh}`、`/target/gb/{gh}`、`/target/bz/{id}`）、`api/poll/archive.js`、名册/对象页抽屉 |
| M9 账号同步 | 完成（P1，CAS 后置） | `SysUserSync` 实体、`PollSyncMapper` + XML、`IPollSyncService`/`Impl`、`PollSyncController`（`/poll/sync/pending`、`/log`、`/run`）、`api/poll/sync.js`、`views/poll/sync`、菜单 2060/2061 |

## 3. 已验证结果

- M10：算分 14/14 用例 PASS；守卫 SQL 在 v3.1 数据上 1 / 5,771 / 23,881。
- M1：`/poll/batch` 列表/详情 200；新增/改名/结束/删除全 200；已下发届改名被拒；复制 1,516 人 / 45 班子 / 177 干部。
- M2：`/poll/roster` 列表 total=1,516、单位 46 个、详情 200；临时届新增/修改/停用/删除全 200；重复工号被拒；Excel 导入「新增 1 条」成功；导出 52 KB、模板 3.8 KB；已下发届写入被守卫拒绝。
- M3：`/poll/target/bz|gb` 列表 45 / 177、详情 200；已下发届新增被守卫拒绝；临时届班子/干部新增、重复名称/工号拒绝、修改、停用、删除全 200；两类 Excel 导入各「新增 1 条」，单位类型/状态/职务转换正确；导出 5.7 KB / 12 KB、模板 3.8 KB。
- M4：`/poll/weight/list` 6 行、两类合计各 1.00；`frozen-tasks` 2 条；`frozen/1` 解出 6 个权重；和=1.5、权重 1.5/-1、缺行均被拒；合法保存 200，提示「已有 2 个任务冻结权重…」。
- M5：`/poll/task/list` 2 条、当前班子任务 id=1；进度 9,656 / 5,771 / 5,771、完成率 59.77、对账一致；干部 39,784 / 23,881 一致；重复下发/撤回/删除有票任务均 500。临时届全链路：单用户单对象 → 下发 1 条 → 进度 1/0 → 撤回清 1 → 再下发 1 → 造 1 票 → 结束归档 200；任务 status=1、archive_time 有值、archive_by=admin；成绩快照 votes=1、ben_votes=1、total=1.00；分项快照 10 行，item1 A=1、item2 B=1。
- 备注：归档分项用例第一次因 PowerShell 内联 SQL 把 `\"` 写进 JSON 导致解析失败，改用 UTF-8 SQL 文件后验证通过（不是代码问题）。
- M6：临时评议人账号 `T920001` 登录 → 待办 1 条（detail 9663）→ 表单 10 项 → 提交 200 → 重复提交 500「已提交或无权提交」→ 进度 1/1、100%；库中 detail status=1、result 1 行、票根 32 位、score=1.0、JSON `{"ztpj":"A","item1":"A","item2":"B"}`。
- M6 修复：`startPage()` 不能在 Controller 先开（Service 会先查 `selectCurrentTask`，PageHelper 套到自带 `limit 1` 的 SQL 上导致语法错误）；改为 Service 内「先解析名册、再 startPage、再查待办」，并去掉 Controller 的 startPage。
- M7：实时 `score/1` 45 行、`score/2` 177 行；`participation/1` 应收 9,656 / 已收 5,771 / 59.77% / 45 个对象；`items` 10 项、forms 112；两个导出 7.6 KB / 22.9 KB。临时届单票：实时总分 1.00、排名 1；归档后同值；分项 item1 A=1、item2 B=1；参评率 100%。
- M7 修复：向 `PollGbMapper.xml` 追加结果 SQL 时重复带入 `GbScoreResult` 映射，启动报“Result Maps collection already contains key”，删掉重复块后正常。
- M8：`/archive/user/20010001` 返回 2 条（LEADER，班子 23/45、干部 120/177）；`/target/gb/20010009` 117 票、总分 0.80；`/target/bz/{id}` 112 票、总分 0.87；未知工号返回空。临时届归档后：`/target/bz/{id}` 总分 1.00、票数 1、archived=true；`/archive/user/T940001` 1/1、100%。
- M9：batch1 待建号 0（本地账号已齐）；临时届 `T950001` 待建 1 → `run` 新建 1、剩余 0 → 再 run 幂等 0；`sys_user` 建号成功、`sys_user_role` 角色 2、`sys_user_sync` 一条 CREATE/JOB；新账号 `T950001/admin123` 登录 200；日志接口 total=1。
- 整体验收（M9 后）：batch/list、roster/list、target/bz+gb/list、weight/list、task/list、task/1/progress、result/score、result/participation、archive/user、sync/pending、sync/log **12/12 PASS**；前端 `build:prod` exit 0。
- 前端 `npm run build:prod` 两次均 exit 0。

## 4. 已知修正与注意事项

- `PollUserServiceImpl.updatePollUser` 早期要求传 gh 导致 500，已改为 `normalizeForUpdate`（工号不可改、不校验 gh）。
- M2 复用了菜单 2004，删除了 2006「更新完成情况」；旧 `/poll/user` 路径已不存在，旧 `views/poll/user` 仅保留未挂菜单。
- 旧模块 M3~M9 的 Mapper 仍指向 `poll_target` / `poll_task_detail` / `poll_result`，调用会报表不存在；这是迁移中间态，逐模块替换。
- 所有菜单补丁只打到本地 `pollcz`；远程未执行。
- 没有 git：D 盘改完要同步回 `C:\Users\cz136\Desktop\xiangmu` 才能提交。

## 5. 收尾与后续

M10 → M9 十个模块已全部完成，且每模块都做过编译 + 启动 + 接口冒烟。整体验收 12/12 PASS，前端构建通过。

后续建议（不在本轮范围内）：

1. **浏览器逐页回归**：登录、届/名册/对象/权重/任务/测评/结果/档案/同步，含移动端填表。
2. **CAS 登录**：本期只做手动预建号；CAS 需要统一认证对接、ticket/nonce 校验，单独排期。
3. **全量归档演练**：在 `pollcz` 副本上对 45/177 全量对象跑一次结束归档，核对快照与实时逐行一致（不要直接归档现网 2024 届）。
4. **清理旧代码**：旧 `PollTarget`/`PollTaskDetail`/`PollResult` 实体与 Mapper、旧 `PollEvaluateServiceImpl` 的算分方法、旧 `PollArchiveServiceImpl`，在确认无引用后删除。
5. **远程部署**：把各模块菜单 SQL（M1~M9 的 8 个补丁）打到远程 `pollcz`，并把本地验证码配置恢复 `true`。
6. **同步回快照仓库**：D 盘无 git，改动要同步回 `C:\Users\cz136\Desktop\xiangmu` 再提交/推送。
7. **改回数据源**：`application-druid.yml` 目前指向本地 `pollcz`，上测试/生产前按目标环境调整。

## 6. UI 重构（2026-11-25 晚，按原型对齐）

- 设计基准：`db-design/prototype/index.html` + `shot-*.png`（`--bg #f0f2f5`、白 panel、4px 圆角、`0 1px 3px` 阴影、`#409eff`、页标题竖条、统计卡、进度条）。
- 新增 `src/views/poll/poll-ui.scss`：只在 `.poll-page` 作用域内定义页头/搜索卡/表格卡/统计卡/任务卡/进度条/提示条，并收敛 Element 表格、按钮、标签、弹窗细节；在 `main.js` 引入，不影响若依其他模块。
- 改造 8 个页面：届次、名册、对象、权重、任务、我的测评、测评表单、结果统计、账号同步（9 个视图）。
  - 结果页：4 张统计卡 + 按总分降序 + 无票垫底 + 10 条/页分页；
  - 任务页：班子/干部两张进度卡 + 完成率进度条 + 任务列表；
  - 名册页：身份标签、评班子/评干部进度条、表格卡片化；
  - 测评列表：两套完成率卡 + 待评表；填表页：总体评价框 + 10/5 项评分表；
  - 权重/同步/届次/对象：统一搜索卡、表格卡、提示条。
- 验证：`npm run build:prod` exit 0；无头 Edge（1440×1100，浅色 + 深色）逐页截图，截图在 `D:\oripoll\_db\ui-shots`。
- 深色主题：初版只写死浅色，dark 下出现「黑壳 + 白卡 + 黑表头」混搭；已把卡片/表头/提示条/标签颜色全部改成 CSS 变量，并补 `html.dark .poll-page` 深色变量（卡片 #1d1e1f、表头 #262727、边框 #363637、文字 #e5eaf3/#cfd3dc），浅色/深色两套均截图验证。
- 未做：移动端适配（按约定不做）、全局侧边栏/默认菜单未动（仍为若依原生）。

## 7. 收尾四件事（2026-11-26）

### 7.1 浏览器逐页回归 — 12/12 通过

- 方式：Edge 无头（CDP，1440×1000，浅色）+ 真实后端 8080 + Vite dev 8081；登录 cookie 注入；每个页面断言页头/表格行数/弹窗/抽屉/进度条，并收集 console error。
- 覆盖：登录页、首页、届次(+新增弹窗)、名册(+档案抽屉)、对象(干部 tab + 档案抽屉)、权重(+冻结权重)、任务(+进度弹窗)、结果(4 统计卡+降序+分页+分项+参评率)、账号同步(日志 tab)、我的测评(班子/干部)、测评表单(10 项×5 等次=50 单选，不提交)。
- 结果：**12/12 PASS，0 控制台错误**；报告 `D:\oripoll\_db\ui-regression\report.json`，截图 17 张同目录。
- 脚本：`D:\oripoll\_db\ui-regression.mjs`（可重复执行；断言用轮询等待，避免 Vite 首访编译竞态）。
- 环境备注：本机 Redis 需先启动（`D:\redis\redis-server.exe`，**不带**带密码的 conf，否则后端 `NOAUTH` 起不来）；后端启动前 8080 必须空闲。

### 7.2 全量归档演练 — 通过（副本库，真实库未动）

- 演练库：`pollcz_archive_drill`（`mysqldump pollcz` 全量克隆，后端以 `--server.port=8082 --spring.datasource.druid.master.url=...` 独立实例跑）。
- 基线：task1 应评 9,656 / 已交 5,772 / 结果 5,772；task2 39,784 / 23,882 / 23,882；两任务均一致。
- 归档：task1 **469ms**、task2 **532ms**，均返回 200；任务 status=1、archive_time 写入、archive_by=admin；届次 status 自动置 1。
- 快照产出：`poll_bz_score_snapshot` 45 行、`poll_bz_item_snapshot` 450 行（10 项 × 45）、`poll_gb_score_snapshot` 177 行、`poll_gb_item_snapshot` 885 行（5 项 × 177），`total_score` 无空值。
- 一致性：**快照路径 vs 实时路径按 targetId 逐行比对，45 + 177 行差异 0**（votes / totalScore / rank / mc 全等）；分项逐等次票数差异 0。
- 守卫：归档后再下发 500「任务已结束」、删除 500「已归档，不能删除」、重复归档 500「任务已归档」；归档后导出 7.2KB、参评率仍可查（59.78%）。
- 发现并修复：分项弹窗「有效答卷数」实时路径按结果行数（112），快照路径按第 1 项票数（110），口径不一致。已改为归档路径取该对象成绩快照 `votes`，修复后 6 个对象实时/快照 `forms` 完全相等。
- 证据：`D:\oripoll\_db\archive-drill\`（live/snapshot JSON、导出 xlsx、verify 脚本）。
- 真实库 `pollcz` 全程未归档（task1/2 仍 status=0，batch=0）；演练库保留供复核，不需要时 `drop database pollcz_archive_drill;`。

### 7.3 清理旧代码 — 已删除并验证

- 删除（16 文件，均确认无引用）：
  - 实体：`PollTarget`、`PollTaskDetail`、`PollResult`、`PollScoreItem`
  - Mapper：`PollTargetMapper`、`PollTaskDetailMapper`、`PollResultMapper`（Java + XML）
  - Service：`IPollEvaluateService`/`PollEvaluateServiceImpl`、`IPollArchiveService`/`PollArchiveServiceImpl`
  - 前端：`api/poll/user.js`、`views/poll/user/index.vue`（已无菜单引用）
- 保留：`IPollTargetService`/`PollTargetServiceImpl`（M3 新代码）、`PollTargetVo`、`PollArchiveQueryServiceImpl`（M8 新代码）。
- 备份：`D:\oripoll\_db\legacy-backup-20261126\`（含 manifest）。
- 验证：`clean package` exit 0；启动时曾因 target 里残留旧 `PollResultMapper.xml` 报 `Could not resolve type alias 'PollResult'`，`clean` 后消失；重启后 12 个接口全 PASS；浏览器回归再次 **12/12**；前端 `build:prod` exit 0。

### 7.4 CAS 登录方案 — 已交付（未实施）

- 文档：`db-design/CAS-LOGIN-IMPLEMENTATION-2026-11-26.html`（单文件 204.5KB / 2,881 行 / 约 1.5 万汉字，离线可开、可打印）。
- 覆盖：目标边界、架构图与时序图（含 6 个失败分支）、后端改法与代码片段、前端登录/回跳/登出、配置与部署、18 条安全清单、16 条测试用例、灰度回滚、约 13.5 人日拆分、11 条风险。
- 核心设计：CAS 只做认证，授权仍走本地角色；固定 service + 服务端回调校验 ST；首登命中名册才建号（role 2）并写 `sys_user_sync(source=CAS)`；token 经 URL fragment 落地；零 DDL。
- 待确认 3 问：工号对应 CAS 哪个属性/校验端点版本；service 注册与域名规则；已有非名册账号与本地密码登录政策。

## 8. 双域代码收敛（方案 A，2026-11-26）

### 8.1 问题

数据库按域拆成两套表（`poll_bz_*` / `poll_gb_*`）是对的（两域不同构：班子无 gh/zw、10 个评价项；干部有 gh/zw、5 项），但代码没有跟着分层：`CODE-DESIGN` 的 D2 决策要求 `PollDomain` + `BzDomain`/`GbDomain` + 路由，实际实现时图快，把 `if (type == BZ)` / `isBz()` 直接写进了每个 Service。

- 46 处类型分支散落在 5 个类（Task 11、Result 10、Target 12、RosterEval 10、TargetController 3）；
- `IPollTargetService` 返回 `List<?>` / `Object`，调用方靠 `instanceof` 猜类型；
- `PollBzMapper.xml`（328 行）与 `PollGbMapper.xml`（327 行）几乎逐行重复，仅差表名与 2 个字段。

### 8.2 做法

- 新增 `support/domain/`：`PollDomain`（117 行，统一接口）、`BzDomain`（514 行）、`GbDomain`（528 行）、`PollDomainRouter`（45 行，全项目唯一按类型选域处）。
- 新增统一 VO：`PollTargetRow`（对象出参）、`PollResultInsertBo`（提交入参）、`PollItemAgg`（分项快照统一结构）。
- 域实现内部负责：字段规则、唯一键（班子 mc / 干部 gh）、Excel 列结构（导入/模板/导出）、实体 ↔ 统一 VO 转换、快照实体构造与分批写入。
- 改 4 个 Service + 1 个 Controller 全部改为面向 `PollDomain`：
  - `PollTargetServiceImpl` 490 → **122 行**（只剩批次校验 + 路由）；
  - `PollTaskServiceImpl` 421 行、`PollResultServiceImpl` 377 行、`PollRosterEvalServiceImpl` 249 行，均无 `isBz`；
  - `PollTargetController` 无 `TargetType.BZ` 分支。
- 结果：`isBz/switch` **46 → 3**（Router 1 + 各域自报类型），`List<?>`/`Object` **4 → 0**；两套域实现仍各自持自己的 Mapper 与 SQL（数据层保持双域）。
- Excel 差异保留在域内（班子/干部列不同），Controller 不再分支。

### 8.3 验证（行为零变化）

- `clean package` exit 0；重启后 15 个接口全 PASS。
- 对象写路径冒烟（临时届，13 项全 PASS）：新增班子/干部、字段回显（班子 gh=null、干部 gh+zw 有值）、重名与工号重复被拒、修改、启停、按工号筛选、导出 xlsx 3.8KB、下载导入模板 3.8KB、删除、清理。
- 浏览器逐页回归 **12/12 PASS，0 控制台错误**（回归脚本已改为与数据状态解耦 + 每次导航 cache-bust，避免 keep-alive 旧 DOM 干扰）。
- 归档演练（`pollcz_refactor_drill`，重构后代码全量归档）：
  - 基线 task1 9,656/5,772、task2 39,784/23,882；归档 369ms / 542ms；
  - 快照 45 / 450 / 177 / 885 行，`total_score` 无空值；
  - 快照 vs 实时逐对象 **0 差异**（票数/总分/排名）；
  - 分项 `forms=112` 前后一致、逐等次票数 0 差异；
  - **与重构前代码归档的 `pollcz_archive_drill` 交叉比对：干部成绩快照、分项快照均 0 差异**；
  - 归档后下发/重复归档拒绝，参评率 59.78% 正常。
- 证据：`D:\oripoll\_db\refactor-drill\`（live/snapshot JSON、boot 日志、脚本）。
- 遗留演练库：`pollcz_archive_drill`（重构前）、`pollcz_refactor_drill`（重构后），不需要时 `drop database` 即可。

### 8.4 说明

- 真实库 `pollcz` 的 task2 已由**用户在页面上手动结束并归档**（`sys_oper_log` 11:14:37 `/poll/task/2/finish`，另有未交导出 11:14:47、名册停用 11:16:50）；因此现在「测评任务」只有 1 张进行中卡片、「我的测评（干部）」待评为 0，属正常业务状态。演练均在独立副本库进行，未改真实库。

### 8.5 P0 代码设计治理（2026-11-26 下午）

在 8.2 双域收敛基础上，按"高内聚低耦合 + 显式契约"继续治理：

1. **接口隔离**：`PollDomain` 拆为 `TargetStore`(9) / `DetailStore`(12) / `ResultStore`(10) 三个窄接口，`PollDomain` 只剩 `type()/label()`；Service 按需依赖窄接口。
2. **返回契约**：7 个 `Map<String,Object>` 全部改为显式 VO（`PollTaskProgressVo`、`PollMyProgressVo`、`PollItemStatVo`、`PollParticipationResultVo`、`PollFrozenWeightVo`），字段名与旧 JSON 完全一致，前端零改动。
3. **消除重复逻辑**：新增 `PollDomainSupport`（分批/比率/校验）与 `TargetImporter`（导入模板），快照转换统一 `BeanUtils.copyProperties`；域实现只保留实体转换、唯一键、必填规则、Excel 版式。
4. **常量单一真相源**：删除 `PollConstants.TARGET_TYPE_BZ/GB`，统一 `PollEnums.TargetType`。
5. **权限补全**：`/poll/task/current/{type}` 增加 `poll:task:list`。
6. 设计文档同步：`CODE-DESIGN` 追加 §13「实现修订（v3.2）」，修正 §3.2 矛盾表述并补 PageHelper 约束。

验证：

- `clean package` exit 0；后端重启 15 个接口全 PASS；**25 项 VO 字段契约检查全 PASS**（字段名/数值与改造前一致）。
- 浏览器逐页回归 **12/12 PASS，0 控制台错误**。
- 归档演练（`pollcz_p0_drill`）：45/450/177/885 快照，快照 vs 实时 0 差异，**与重构前代码归档结果交叉比对 0 差异**（证明 BeanUtils 转换行为等价）；归档耗时 391ms / 470ms。
- 量化：`Map` 返回 7→0、类型擦除 4→0、按类型分支 46→1（仅 Router）。