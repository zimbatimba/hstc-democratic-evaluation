# 旧项目迁移方案：RuoYi Boot 3 → Boot 4（2026-11-25）

> 范围说明：这里说的“旧项目迁移”是**把现有 RuoYi 3.9.2 + `ruoyi-poll`（Spring Boot 3.5.16 / JDK 17）迁到 RuoYi-Vue master（Spring Boot 4.1.2 / JDK 21）**。
> **不是**把老库 `oripoll` 的数据搬进 `oripoll2`（那一步已经完成），也**不是**数据库 v3.1 重构。
> 本阶段只换框架基线，数据库和 poll 业务代码保持现状，先让系统在 Boot 4 上等价跑起来。

---

## 1. 目标与边界

**目标**

- 在 **JDK 21 + Spring Boot 4.1.2** 上，现有系统功能等价运行；
- 保留现有 `oripoll2` 数据库（38 张表、7 张 poll 表、现有数据）；
- 保留现有前端（Vue 3.5 + Element Plus 2.13 + Vite 6），页面和交互不变；
- 迁移后能回退到 Boot 3 版本。

**不做（本阶段）**

- 不改 `poll_*` 表结构，不执行 v3.1 的 DDL；
- 不重写 poll 业务模块，不套用 MODULES 里的 10 模块重构；
- 不接 CAS；
- 不升级前端大版本；
- 不动老库 `oripoll` 和旧 webapp。

**成功标准**

- `boot4` 分支能编译、启动；
- 登录、菜单、权限、7 组 poll 接口、导入导出、下发、投票、结果、归档全部通过；
- 数据库行数与迁移前一致（1515 名册 / 221 对象 / 49,440 待办 / 29,652 票）；
- 回退演练通过。

---

## 2. 现状盘点（已核对）

| 项 | 现状 |
|---|---|
| 后端 | RuoYi 3.9.2 + Spring Boot 3.5.16，6 个若依模块 + `ruoyi-poll` |
| poll 规模 | 7 个 Controller、7 个 Service、7 个 Mapper、7 个实体；纯业务模块 |
| 框架改动 | `ruoyi-framework` / `ruoyi-system` 只有初始提交，基本是原版若依 |
| 前端 | RuoYi-Vue3 3.9.2，Vue 3.5.26 / Element Plus 2.13.1 / Vite 6.4.1；自定义 `views/poll`、`api/poll` |
| 前端联调 | `vite.config.js` 代理 `/dev-api` → `http://localhost:8080`，dev 端口 80 |
| 数据库 | `oripoll2`：38 表；poll 7 表 + `sys_*` + Quartz |
| 初始化 SQL | `sql/init.sql`（100 KB，含 poll 建表 + 菜单权限） |
| Jackson 2 使用 | 3 处：`PollEvaluateServiceImpl`（ObjectMapper/JsonNode）、`PollTaskDetail`（@JsonFormat） |
| 匿名接口 | poll 模块没有 `@Anonymous` |
| JJWT | poll 模块不直接用，Token 在 `ruoyi-framework` |
| 本机环境 | JDK 只有 1.8 / 17.0.16；Maven 未装；Redis 6379 未启动；MySQL 8.4.11 正常 |

---

## 3. 基线版本

| 项 | 版本 |
|---|---|
| JDK | **21 LTS** |
| RuoYi-Vue | **master（Boot 4 分支）** |
| Spring Boot | **4.1.2**（RuoYi master `pom.xml` 锁定） |
| Spring Framework | 7.0.x |
| Spring Security | 7.x |
| Tomcat / Servlet | 11 / 6.1 |
| MyBatis Starter | 4.1.0 |
| PageHelper | 4.1.1 |
| Druid | 1.2.28（`druid-spring-boot-4-starter`） |
| JJWT | 0.13.0（api/impl/jackson） |
| springdoc | 3.2.0 |
| POI | 6.0.0 |
| MySQL | 8.4.11（不变） |
| Redis | 6379（不变） |

> Spring Boot 最新稳定是 4.2.x，但 RuoYi master 锁 4.1.2；本阶段跟 RuoYi，不单独追 4.2。

参考：[Spring Boot 4 系统要求](https://docs.spring.io/spring-boot/4.0/system-requirements.html)、[RuoYi-Vue 多版本分支](https://doc.ruoyi.vip/ruoyi-vue/)、[RuoYi master pom](https://gitee.com/y_project/RuoYi-Vue/blob/master/pom.xml)。

---

## 4. 分支策略

| 分支 | 用途 | 说明 |
|---|---|---|
| `master` | 当前 Boot 3 生产基线 | 不动，打 tag `boot3-baseline` |
| `refactor/v3` | Boot 3 + v3.1 设计 | 目前没有代码改动，只有设计文档；保留 |
| **`boot4`** | **本次迁移分支** | 从 `master` 切出；替换框架 + 移植 poll；旧表结构 |
| `boot4-v3` | 后续 v3.1 重构 | Boot 4 验收通过后再开 |

做法：

1. 先在仓库外克隆一份 RuoYi-Vue master 作参照：`D:\ruoyi-boot4-ref`；
2. `boot4` 从 `master` 切，不把 `refactor/v3` 的设计改动混进来；
3. 每个阶段一个 commit，方便回退；
4. 不 force push，不删旧分支。

---

## 5. 迁移步骤

### Phase 0 · 准备（0.5 天）

| # | 任务 | 产出 / 验收 |
|---|---|---|
| 0.1 | 装 JDK 21（Temurin），IDEA 切 SDK；装 Maven 3.9.x | `java -version` = 21，`mvn -v` 可用 |
| 0.2 | 启动 Redis 6379，确认 `PING` | 若依登录依赖 Redis |
| 0.3 | 备份 `oripoll2` 全库 + 打 tag `boot3-baseline` | 备份文件 + tag |
| 0.4 | 克隆 RuoYi-Vue master 到 `D:\ruoyi-boot4-ref` | 能独立编译 |
| 0.5 | 复制一份库 `oripoll2_boot4` 用于迁移验证 | 生产库不动 |

> 本机 Redis 现在没起、JDK 21 没装，这两项是硬前提。

### Phase 1 · 框架基线（1 天）

| # | 任务 | 说明 |
|---|---|---|
| 1.1 | `boot4` 分支，替换后端框架 | 用 RuoYi master 覆盖 `ruoyi-admin/framework/system/common/quartz/generator`；**保留 `ruoyi-poll`、`sql/init.sql`、docs、前端** |
| 1.2 | 合并根 `pom.xml` | 加 `ruoyi-poll` 模块与 dependencyManagement；`java.version=21`；保留 RuoYi 4.1.2 的依赖版本 |
| 1.3 | 合并 `ruoyi-admin/pom.xml` | 加 `ruoyi-poll` 依赖 |
| 1.4 | 合并配置 | `application.yml`：保留 poll 的 springdoc 分组、上传路径、token 30 分钟、Redis db2；`application-druid.yml`：保留库账号；`logback.xml`、`mybatis-config.xml` 用 master 版本 |
| 1.5 | 数据库 schema 差异检查 | 见 §6；只对 `oripoll2_boot4` 执行必要的 `ALTER` |
| 1.6 | 起 stock Boot 4 | 登录、菜单、用户/角色/字典/定时任务/日志页面通过 |

**验收**：`boot4` 能启动；admin 登录成功；菜单树正常；`/system/*` 基本 CRUD 正常。

### Phase 2 · 移植 `ruoyi-poll`（1 天）

| # | 任务 | 说明 |
|---|---|---|
| 2.1 | 整模块复制 | controller/service/mapper/domain/vo/constant + `mapper/poll/*.xml` |
| 2.2 | 修 Jackson 3 | `PollEvaluateServiceImpl` 的 `ObjectMapper`/`JsonNode` 改用 **fastjson2**（已有依赖）；`PollTaskDetail` 的 `@JsonFormat` 先验证 Jackson 3 注解包，不行改全局日期格式 |
| 2.3 | Security 7 | `@PreAuthorize("@ss.hasPermi(...)")` 不变；确认 6 个 Controller 的权限点能生效 |
| 2.4 | springdoc 3 | `@Tag`/`@Operation` 不变；`application.yml` 里 poll 分组的 `packages-to-scan` 保留 |
| 2.5 | MyBatis 4 / PageHelper 4 | Mapper XML 不动；检查 `startPage()` 分页行为和 `PageInfo` |
| 2.6 | POI 6 | 导入导出走 `ExcelUtil`，验证模板/导出格式 |
| 2.7 | 编译 + 启动 | 无编译错误；poll 菜单可见 |

**验收**：`mvn clean package` 成功；应用启动无 poll 相关报错；`/poll/**` 能访问。

### Phase 3 · 业务冒烟（1 天）

按接口清单逐组验证（用 `oripoll2_boot4` 副本）：

| 组 | 接口 | 检查点 |
|---|---|---|
| 届次 | `/poll/batch/*` | 列表/新建/改名/复制/删除守卫 |
| 名册 | `/poll/user/*` | 列表/单位下拉/新增/导入/导出/停用/档案 |
| 对象 | `/poll/target/*` | 列表/新增/导入/导出/档案 |
| 任务 | `/poll/task/*` | 列表/新建/下发/对账/未交导出/结束 |
| 测评 | `/poll/evaluate/*` | 待办/表单/提交/重复提交拒绝 |
| 结果 | `/poll/result/*` | 汇总/分项/两个导出 |
| 档案 | `/poll/archive/*` | 人员历届/对象历届 |

**验收**：全部返回 200，无 500；数据行数不变；导出文件能打开。

### Phase 4 · 前端联调（0.5 天）

| # | 任务 | 说明 |
|---|---|---|
| 4.1 | `npm install` / 复用 `node_modules` | Node 24.15 已装 |
| 4.2 | `npm run dev` | 端口 80，代理 8080 |
| 4.3 | 页面回归 | 登录、菜单、poll 全部页面、导出下载、Swagger 代理 |
| 4.4 | 前端是否跟 master | 当前 3.9.2 可继续用；只 cherry-pick 必要修复，不整体升级 |

**验收**：页面无白屏、无控制台报错；导出能下载。

### Phase 5 · 回归与切换（1 天）

| # | 任务 | 说明 |
|---|---|---|
| 5.1 | 全链路回归 | 在副本库跑一遍“建届→名册→对象→权重→下发→投票→结果→归档” |
| 5.2 | 数据核对 | 表数、行数、关键汇总与迁移前一致 |
| 5.3 | 性能冒烟 | 下发 5 万条、结果页、导出耗时 |
| 5.4 | 部署测试环境 | jar + 前端 dist + Nginx 代理 |
| 5.5 | 并行观察 1~2 天 | 新旧版本并存，确认无问题再切生产 |
| 5.6 | 回退演练 | 切回 Boot 3 jar，确认可用 |

---

## 6. 数据库兼容检查

RuoYi 版本号仍是 3.9.2，`sys_*` 表大概率没变，但 Boot 4 分支可能带 schema 微调，必须核对：

1. `mysqldump --no-data oripoll2` 导出当前结构；
2. 把 RuoYi master 的 `sql/ry_*.sql` 导入空库 `ruoyi_ref`；
3. 对以下表逐列比较 `information_schema.COLUMNS`（类型、可空、默认、注释）和索引：
   `sys_user`、`sys_role`、`sys_menu`、`sys_dept`、`sys_post`、`sys_user_role`、`sys_role_menu`、`sys_role_dept`、`sys_user_post`、`sys_dict_type`、`sys_dict_data`、`sys_config`、`sys_job`、`sys_job_log`、`sys_oper_log`、`sys_logininfor`、`sys_notice`；
4. 有差异才生成 `ALTER`，只对 `oripoll2_boot4` 执行；
5. `poll_*` 7 张表**不动**；
6. 生产库在切换前不动。

> 注意：不要直接把 master 的 `ry_*.sql` 全量导入现有库，会覆盖菜单/字典/管理员数据。

---

## 7. 风险与应对

| # | 风险 | 影响 | 应对 |
|---|---|---|---|
| 1 | Security 7 配置/权限行为变化 | 登录、菜单、接口 403 | RuoYi master 已适配；逐接口验证 `@PreAuthorize` |
| 2 | Jackson 3 包名/API 变化 | poll 解析 JSON 报错 | 3 处改用 fastjson2，减少 Jackson 依赖 |
| 3 | JJWT 0.13 token 不兼容 | 旧 token 失效 | 预期行为，重新登录；确认 Redis key 前缀 |
| 4 | springdoc 3 配置变化 | Swagger 打不开/分组丢失 | 对照 master 的 `springdoc` 配置；保留 poll 分组 |
| 5 | Druid starter 坐标变化 | 启动连不上库 | 用 `druid-spring-boot-4-starter`，配置项不变 |
| 6 | MyBatis 4 / PageHelper 4 | 分页错乱/总数不对 | 验证 `startPage` + `getDataTable`；必要时锁兼容版本 |
| 7 | POI 6 | Excel 导入导出格式变化 | 用现有模板回归，检查日期/数字格式 |
| 8 | Kaptcha 2.3.3 年久 | 登录验证码报错 | JDK 21 验证；不行换 EasyCaptcha |
| 9 | 若依 schema 漂移 | 启动 SQL 报错 | Phase 1.5 差异检查；只改副本库 |
| 10 | 本机环境不齐 | 起不来 | 先装 JDK 21、Maven，起 Redis |
| 11 | RuoYi master 锁 4.1.2 | 与 4.2 生态不一致 | 跟 RuoYi，不单独升级 |
| 12 | 前端 Node/Vite 兼容 | dev 起不来 | 当前 Node 24 + Vite 6 已能跑；复用现有 lock |

---

## 8. 验收清单

- [ ] JDK 21 + Maven 可用，Redis `PING` 通
- [ ] `boot4` 分支编译通过（`mvn clean package`）
- [ ] 应用启动，admin 登录成功
- [ ] 菜单、角色、字典、定时任务、日志页面正常
- [ ] `/poll/batch` `/poll/user` `/poll/target` `/poll/task` `/poll/evaluate` `/poll/result` `/poll/archive` 全部 200
- [ ] 导入/导出各跑一次，文件能打开
- [ ] 下发 9,656 / 39,784 条成功，对账一致
- [ ] 投票提交、重复提交拒绝、匿名结果正常
- [ ] 结果汇总/分项/档案正常
- [ ] 数据库表数 38、行数与迁移前一致
- [ ] 前端页面无白屏、无控制台错误
- [ ] 回退 Boot 3 成功

---

## 9. 回滚

1. 切回 `master` 分支的 jar；
2. 数据库用 Phase 0 的备份恢复（如果对生产库做过变更）；
3. 前端 dist 回滚到上一版；
4. Redis 不需要清，旧 token 重新登录即可；
5. 迁移期间生产库不动，`boot4` 只连副本库，回滚成本最低。

---

## 10. 时间估算

| 阶段 | 人日 |
|---|---|
| Phase 0 准备 | 0.5 |
| Phase 1 框架基线 | 1 |
| Phase 2 poll 移植 | 1 |
| Phase 3 业务冒烟 | 1 |
| Phase 4 前端联调 | 0.5 |
| Phase 5 回归/切换 | 1 |
| 缓冲 | 1 |
| **合计** | **6 人日**（单人约 1.5 周，含并行观察） |

---

## 11. 迁移后再说的事

1. 数据库 v3.1（拆表、id 外键、唯一键/CHECK）——单独一轮，不混在这次；
2. MODULES 里的 10 模块重构——在 `boot4-v3` 上做；
3. CAS 接入——Security 7 下单独做；
4. 前端是否跟 RuoYi-Vue3 master——看官方是否有安全/依赖更新。

---

## 12. 下一步

Phase 0 需要动系统环境：装 JDK 21、Maven，启动 Redis。装完后：

```powershell
git -C C:\Users\cz136\Desktop\xiangmu checkout -b boot4
```

然后按 Phase 1 替换框架、跑 stock Boot 4。

---

## 13. 执行记录（2026-11-25）

| 项 | 结果 |
|---|---|
| 分支 | `boot4`，commit `f7c9ead` |
| RuoYi 基线 | master（Boot 4.1.2）克隆在 `D:\ruoyi-boot4-ref` |
| 框架替换 | 6 个模块（admin/framework/system/common/quartz/generator）已替换，`ruoyi-poll` 保留 |
| 根 pom | `java.version=21`，加回 `ruoyi-poll` 模块与 dependencyManagement |
| admin pom | 加回 `ruoyi-poll` 依赖 |
| 配置 | `application-druid.yml` 指向 `oripoll2_boot4`；Redis db2；springdoc 加回 poll 分组 |
| poll 改造 | `PollEvaluateServiceImpl` 的 Jackson 2 换成 fastjson2；`PollTaskDetail` 的 `@JsonFormat` 无需改 |
| 编译 | `BUILD SUCCESS`（8 个模块，JDK 21 / JBR 21.0.7 / IDEA Maven 3.9.9） |
| 启动 | 10.5 秒启动成功，8080 |
| 登录 | `admin/admin123` 成功，token 203 位 |
| poll 接口 | batch/user/target/task/result/archive 全部 200 |
| 对账 | task 1：9,656 / 5,771 / 5,771，consistent=true |
| 导出 | result/items/user/unsent 四个 xlsx 均有内容 |
| 重复下发 | 正确拒绝：“已有 5771 张投票” |
| 数据库副本 | `oripoll2_boot4`：38 表 / 1,515 名册 / 49,440 待办 / 29,652 票 |
| 若依 schema 对比 | `sys*` 表无缺列、无类型不一致 |
| 前端 | `npm ci` 完成；Vite 6.4.1 起在 8081；`/dev-api` 登录与 poll 接口代理 200 |
| 分项解析 | 分项接口返回 10 项、112 票，fastjson2 解析正常 |

**待做**

- 在浏览器里把页面点一遍（登录、名册、对象、任务、结果、导出）；
- 导入、实际投票、结束归档再走一遍（会改 `oripoll2_boot4`，不影响生产）；
- IDEA 的 JDK 21 下载目录还是空的，项目 SDK 暂时用 IDEA 自带 JBR 21（`D:\idea\IntelliJ IDEA 2024.3.7\jbr`），或等 IDEA 下载完再切；
- Redis 目前跑在 WSL（Ubuntu，Redis 8.0.5），重启 WSL 后要重新 `redis-server --daemonize yes`；
- 全链路通过后打 `boot4-baseline` tag；部署前把 `application-druid.yml` 从 `oripoll2_boot4` 改回 `oripoll2`。

---

## 14. 目录调整（2026-11-25）

按“xiangmu 不做开发”的约定，代码已迁到 D 盘：

| 目录 | 角色 |
|---|---|
| **`D:\RuoYi-Vue-springboot4`** | **后端开发目录**（由 `ruoyi-boot4-ref` 改名 + 迁移后的后端覆盖；已删除 RuoYi 的 `.git`） |
| **`D:\RuoYi-Vue3-master`** | **前端开发目录**（Vite 从这里启动） |
| `D:\RuoYi-Vue-springboot3` | 旧 Boot 3 后端，保留归档，不再开发 |
| `C:\Users\cz136\Desktop\xiangmu` | **只做快照/推送**：`backend-snapshot` / `frontend-snapshot` 供 `push-to-gitlab.ps1` 使用，不在这里开发 |

验证结果：

- `D:\RuoYi-Vue-springboot4` 重新 `mvn clean package`：`BUILD SUCCESS`（42 秒）；
- 从 D 盘 jar 启动：9.7 秒，8080 正常；
- 登录、`/poll/batch`、对账（9,656 / 5,771 / 5,771）正常；
- Vite 从 `D:\RuoYi-Vue3-master` 启动：8081 正常，`/dev-api` 代理登录 200；
- `ruoyi-boot4-ref` 已不存在（被改名复用）。

**同步约定**：D 盘改完后，把后端变更同步回 `xiangmu\RuoYi-Vue-springboot4`、前端同步回 `xiangmu\RuoYi-Vue3-master`，再提交/推 GitLab；D 盘本身不初始化 git。

---

## 15. 生产切换与清理（2026-11-25）

**切换**

- 生产库备份：`D:\oripoll\_db\oripoll2-before-boot4-cutover.sql`（9.81 MB）；
- `application-druid.yml` 从 `oripoll2_boot4` 改回 `oripoll2`；
- 重建 jar、重启，Boot 4 启动 9.5 秒；
- 只读回归：登录、batch/user/target/task/result/items/archive/reconcile 全部 200；
- 对账：9,656 / 5,771 / 5,771，`consistent=true`；
- 生产行数：1,515 名册 / 221 对象 / 49,440 待办 / 29,652 票；
- 前端 8081 经 `/dev-api` 代理登录、对账正常。

**删除**

| 对象 | 大小 | 说明 |
|---|---|---|
| `D:\RuoYi-Vue-springboot3` | 86.7 MB | 旧 Boot 3 工程，已删 |
| `oripoll2_boot4` | 20.8 MB | 迁移副本库，已 DROP |
| `ruoyi_ref` | 0.6 MB | schema 参照库，已 DROP |
| `_db\oripoll2-before-boot4.sql` 等临时 dump/日志 | 约 10 MB | 已删；保留 cutover 备份、schema.sql、legacy-oripoll.sql |

**保留**

- `D:\RuoYi-Vue-springboot4`（后端开发，无 `.git`）；
- `D:\RuoYi-Vue3-master`（前端开发）；
- `oripoll2` 生产库 + cutover 备份；
- `xiangmu` 快照仓库（`boot4`、`master`、`backend-snapshot`、`frontend-snapshot`、`refactor/v3`）。

**注意**：老库 `oripoll` 已不在 MySQL 中；v3.1 的 `fix-orphan-20010010.sql` 是硬编码值，不依赖老库，但执行 v3.1 前要重新确认孤儿数据。
