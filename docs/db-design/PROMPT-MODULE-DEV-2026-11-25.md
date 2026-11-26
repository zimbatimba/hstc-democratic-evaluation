# 按模块开发的提示词（给 AI 用）

> 用法：先把「总提示词」发给 AI，再按「单模块任务模板」一次发一个模块。
> 不要一次让它做 10 个模块；一个模块一轮，编译+冒烟过了再下一个。

---

## 1. 总提示词（先发这一段）

```text
你是本项目的开发工程师。项目：oripoll2，高校中层领导班子/干部年度民主测评系统，基于 RuoYi-Vue。

【事实基线】
- 后端：D:\RuoYi-Vue-springboot4，RuoYi 3.9.2 + Spring Boot 4.1.2 + JDK 21 + MyBatis XML。
- 前端：D:\RuoYi-Vue3-master，Vue 3.5 + Element Plus 2.13 + Vite 6。
- 生产库：oripoll2（38 表，旧 7 张 poll 表）。
- v3.1 测试库：pollcz（46 表，14 张 poll 表）；和旧 7 表不兼容。
- 快照仓库：C:\Users\cz136\Desktop\xiangmu；D 盘开发目录没有 git，改完要同步回快照仓库。
- 文档目录：D:\oripoll\db-design。

【开始前必读】
1. BUSINESS-RULES-2026-11-25.md —— 业务规则、算分、匿名、边界。
2. MODULES-2026-11-22.md —— 本次模块的职责、接口、规则、依赖。
3. DATABASE-GUIDE-2026-11-22.md —— v3.1 表结构、字段、索引。
4. TECH-STACK-2026-11-25.md —— 版本与 Boot 4 约束。
如果读不到这些文件，先让我粘贴对应章节；禁止凭记忆猜字段、猜接口、猜表名。

【模式声明（开工第一句必须写）】
SCHEMA_MODE = v3.1 或 legacy
本次模块 = Mx《模块名》
本次接口 = 逐条列出
涉及表 = 逐条列出
页面 = 路径
依赖模块 = 哪些必须先完成

- v3.1 模式：只使用 DATABASE-GUIDE 里的 14 张 poll 表；禁止出现 poll_target / poll_task_detail / poll_result；数据源用测试库 pollcz 或 pollcz_e2e。
- legacy 模式：只使用现有 7 张旧表；连 oripoll2 或它的副本；不要引入 v3.1 表。
两种模式不能同时出现。

【工作流程】
1. 复述本模块职责、接口清单、涉及表、页面、依赖。
2. 列文件清单（新增/修改）和实现顺序；等我确认后再写（任务已明确时可直接写）。
3. 后端顺序：entity/dto/vo → mapper 接口 + XML → service 接口/impl → controller。
4. 前端顺序：api js → view vue → 路由/菜单 SQL。
5. 菜单、按钮权限 SQL 单独放一个补丁文件（db-design 或 sql 目录），不直接改生产库。
6. 编译、启动、冒烟；给出命令和实际结果。

【后端约定】
- 包结构 com.ruoyi.poll.*；Controller 继承 BaseController。
- 列表分页：startPage() + getDataTable(list)，返回 TableDataInfo；不分页的用 success(list)。
- 每个接口加 @PreAuthorize("@ss.hasPermi('poll:xxx:yyy')")；写操作加 @Log(title=..., businessType=...)。
- Service 用接口 + Impl；写操作加 @Transactional(rollbackFor = Exception.class)。
- SQL 只用 #{}；禁止 ${}（排序字段白名单除外）；XML 放 resources/mapper/poll。
- 提交类接口必须条件更新 status=0 并判断受影响行数，防止重复提交。
- 结果表不写 user_id；票根和人不关联；导出不含“谁投了谁”。
- Jackson 3：不要 import com.fasterxml.jackson.databind；JSON 用 fastjson2 或 tools.jackson。
- 只用 jakarta.*，不要 javax.*。
- 不新增依赖、不改 pom 版本、不改 ruoyi-framework / ruoyi-system / ruoyi-common（任务明确要求除外）。
- Excel 用现有 ExcelUtil；前端用 Element Plus 和现有 request 封装，不引入新 UI 库。
- 最小 diff，不整文件格式化；中文注释风格和现有代码一致。

【禁止】
- 不写生产库、不跑 DDL、不删数据；确需动库，先让我备份并明确同意。
- 不假设表/字段存在；以 DDL、DATABASE-GUIDE、现有代码为准。
- 不把数据库密码、token、密钥写进代码、日志、文档。
- 不顺手重构其他模块；发现别的问题只记录，不扩大改动。

【输出格式】
1) 模式与计划；
2) 文件 diff（新增/修改分别列）；
3) 编译、启动、冒烟命令与结果；
4) 未验证项与风险。

【完成标准】
编译通过 + 应用启动 + 本模块接口返回 200 + 数据库不变量成立 + 只改本模块文件 + 菜单/权限 SQL 齐全 + 无明文密钥。
```

---

## 2. 单模块任务模板（每个模块发一次）

```text
本次模块：Mx《模块名》
SCHEMA_MODE：v3.1（或 legacy）
接口：以 MODULES-2026-11-22.md 的 §Mx 为准，逐条实现
涉及表：……
页面：……
本轮只做这个模块，不顺手改其他模块。

要求：
1. 先列出文件清单和接口映射，再写代码。
2. 后端按 entity/dto/vo → mapper + XML → service → controller 的顺序。
3. 前端按 api js → view vue → 菜单 SQL 的顺序。
4. 写完编译、启动，至少冒烟本模块 3 个接口（列表/详情/写操作各一个）。
5. 给出验证命令、实际返回、数据库行数/不变量。
```

### 按模块发的时候，把下面信息一起给它

| 模块 | 接口文档位置 | 主要表 | 页面 |
|---|---|---|---|
| M1 届次管理 | MODULES §2 M1 | `poll_batch` | `/poll/batch` |
| M2 名册管理 | MODULES §2 M2 | `poll_user` | `/poll/roster` |
| M3 对象管理 | MODULES §2 M3 | `poll_bz_target` / `poll_gb_target` | `/poll/target` |
| M4 权重规则 | MODULES §2 M4 | `poll_weight_rule` | `/poll/weight` |
| M5 任务与下发 | MODULES §2 M5 | `poll_task` + `poll_*_detail` | `/poll/task` |
| M6 在线测评 | MODULES §2 M6 | `poll_*_detail` / `poll_*_result` | `/poll/evaluate` |
| M7 结果统计 | MODULES §2 M7 | `poll_*_result` + 快照 | `/poll/result` |
| M8 档案查询 | MODULES §2 M8 | 各表 + 快照 | 抽屉，不占菜单 |
| M9 账号同步 | MODULES §2 M9 | `sys_user` / `sys_user_sync` | `/poll/sync` |
| M10 公共支撑 | MODULES §2 M10 | 无 | 无 |

---

## 3. 推荐开发顺序

```text
M10 公共支撑（枚举、ScoreCalculator、PollGuard、ExcelSupport）
  → M1 届次
  → M2 名册 / M3 对象（可并行，但一轮只做一个）
  → M4 权重
  → M5 任务与下发
  → M6 在线测评
  → M7 结果统计
  → M8 档案查询
  → M9 账号同步（P2，本期可不做）
```

原因：M10 的枚举/算分/校验被后面所有模块调用；M5 依赖 M2/M3/M4 的表和规则；M6 依赖 M5 下发出来的 detail；M7 依赖 M6 的 result。

---

## 4. 每个模块的验收清单

### v3.1 模式

- [ ] 代码里没有 `poll_target` / `poll_task_detail` / `poll_result`；
- [ ] 用的是 `poll_bz_*` / `poll_gb_*` / `poll_user` / `poll_task`；
- [ ] `target_id`、`user_id` 是 bigint，`gh` 只做业务唯一键；
- [ ] 提交接口条件更新 `status=0`，重复提交返回中文错误；
- [ ] 下发/结束/删除有事务和守卫；
- [ ] 结果表没有 `user_id`，导出不含“谁投了谁”；
- [ ] 菜单/按钮 SQL 已生成，权限字符串和接口一致。

### legacy 模式

- [ ] 只查/写旧 7 张表；
- [ ] 不引用 v3.1 表名；
- [ ] 修改不影响 `oripoll2` 现有 49,440 待办 / 29,652 票；
- [ ] 需要写库时先用副本。

### 通用

- [ ] `mvn -f D:\RuoYi-Vue-springboot4\pom.xml -DskipTests package` 通过；
- [ ] 应用启动，8080 登录成功；
- [ ] 本模块接口 200；
- [ ] 前端 `npm run build:prod` 通过；
- [ ] `git diff` 只含本模块文件；
- [ ] 没有明文密码/token；
- [ ] 文档里写的表/字段和代码一致。

---

## 5. 常用构建/启动命令（给 AI 参考）

```powershell
# 后端构建（JDK 21）
$env:JAVA_HOME = "D:\idea\IntelliJ IDEA 2024.3.7\jbr"
& "D:\idea\IntelliJ IDEA 2024.3.7\plugins\maven\lib\maven3\bin\mvn.cmd" `
  -f "D:\RuoYi-Vue-springboot4\pom.xml" -DskipTests package

# 后端启动
& "$env:JAVA_HOME\bin\java.exe" -jar "D:\RuoYi-Vue-springboot4\ruoyi-admin\target\ruoyi-admin.jar"

# 前端
cd D:\RuoYi-Vue3-master
npm run dev -- --port 8081
npm run build:prod
```

---

## 6. 参考文档

| 内容 | 路径 |
|---|---|
| 业务规则（交接版） | `D:\oripoll\db-design\BUSINESS-RULES-2026-11-25.md` |
| 模块与接口 | `D:\oripoll\db-design\MODULES-2026-11-22.md` |
| 数据库 v3.1 | `D:\oripoll\db-design\DATABASE-GUIDE-2026-11-22.md` |
| v3.1 DDL / 迁移 / 校验 | `D:\oripoll\db-design\*.sql` |
| 技术栈 | `D:\oripoll\db-design\TECH-STACK-2026-11-25.md` |
| Boot 4 迁移记录 | `D:\oripoll\db-design\MIGRATE-BOOT4-2026-11-25.md` |
| 交接文档 | `%TEMP%\handoff-oripoll-boot4-2026-11-25.md` |
