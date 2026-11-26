# pollcz 数据库部署包（2026-11-25）

把 `oripoll2` 的**空结构**部署到远程 `pollcz`：RuoYi Spring Boot 4 框架表 + 项目文档里的业务表结构，不含业务数据。

| 项 | 值 |
|---|---|
| 目标连接 | DataGrip `guocai` → `192.168.12.36:3307` |
| 目标库 | `pollcz`（已确认可覆盖） |
| 目标账号 | `polltest`（需要 CREATE / DROP / ALTER / INSERT 权限） |
| 源 | `D:\RuoYi-Vue-springboot4\sql\init.sql`（Boot 4.1.2）+ `db-design\ddl-2026-11-22-v3.sql`（v3.1） |
| 数据 | 空业务表；只保留框架种子（菜单 / 字典 / 角色 / 默认账号） |

## 文件

| 文件 | 作用 | 何时用 |
|---|---|---|
| `00_reset_pollcz.sql` | **整库重建**：`DROP DATABASE pollcz` 后重建空库 | 目标库不干净、且允许整库覆盖时先跑（破坏性） |
| `01_ruoyi_boot4.sql` | 建库 + 框架 31 表（sys 18 / gen 2 / qrtz 11）+ 种子 + 26 条测评菜单 + 角色 2/3 | 必跑 |
| `02_business_v31.sql` | v3.1 业务结构 15 表：`poll_batch` / `poll_user` / `poll_weight_rule` / `poll_task` + 班子域 5 + 干部域 5 + `sys_user_sync` | **推荐**（文档口径） |
| `02b_business_legacy.sql` | 旧版业务 7 表，与现网 `oripoll2` 完全一致 | 只给**当前 Boot 4 代码**直接连时用，与 02 二选一 |
| `03_verify.sql` | 导入后自检 17 项，最后一列应全 PASS | 02 跑完执行 |
| `04_optional_seed_weights.sql` | 6 条权重规则（教学 40/20/40、党政 30/30/40） | 需要建任务/算分时执行 |
| `05_review_fixes_optional.sql` | 审查修复：P0 文档一致性 + P1 约束缺口 + 注释补齐，CHECK 19→28 | 建议执行，详见 `..\DB-REVIEW-2026-11-25.md` |
| `06_audit_leftovers.sql` | 只读诊断：列出不在预期 46 张清单里的表、大小写重复表 | 目标库不是空库时先跑 |
| `07_cleanup_leftovers.sql` | 清理旧表：3 张旧 poll 表 + 11 张小写 qrtz 重复表（默认不执行，需改开关） | 06 确认后执行 |
| `10_data_import.sql` | 生产业务数据导入（9.5 MB，15 张业务表，迁移后数据） | 结构建好后执行 |
| `11_verify_data.sql` | 导入数据后的计数、对账、FAKE 票核对 | 10 之后执行 |
| `12_create_accounts_from_roster.sql` | 按名册批量创建 1,516 个评议人账号（密码 admin123） | 需要评议人登录时执行 |

## 导入生产数据（可选）

前提：`00 → 01 → 02 → 03` 已把空结构建好（46 表）。

1. **`10_data_import.sql`**（9.5 MB）——导入迁移后的 15 张业务表数据。
   - 先 `DELETE` 这 15 张表再插入，不碰 `sys_user` / 框架表；
   - 名册 1,516 / 班子 45 / 干部 177 / 待办 9,656 + 39,784 / 票 5,771 + 23,881 / 权重 6；
   - 建议命令行导入，DataGrip 跑 9.5 MB 会明显变慢：
     ```powershell
     mysql -h 192.168.12.36 -P 3307 -u polltest -p --default-character-set=utf8mb4 pollcz < 10_data_import.sql
     ```
2. **`11_verify_data.sql`**——核对计数、`submitted == result_cnt`、FAKE 票数量。
3. **`12_create_accounts_from_roster.sql`**（可选）——按名册建 1,516 个账号，角色「评议人」，密码 `admin123`。

注意：

- 数据里 **29,638 张是 FAKE 模拟票**（`ticket_code` 形如 `FAKE:任务:工号:对象`，可反推谁投了谁），只适合演示/联调。正式投票前必须清，而且要在迁移前清；迁移后票根与明细的 id 对应关系已断，清理不可靠。
- 导入数据后，`03_verify.sql` 的第 10~12 项（空库检查）会 FAIL，属预期；数据核对看 `11_verify_data.sql`。
- 数据来源：`oripoll2` 2026-11-25 19:01 dump；迁移对账 4,838.2 / 20,015.8，两任务 `submitted == result`。


## 目标库不是空库时

`01` 只重建 `sys_*` / `gen_*` / `QRTZ_*`，`02` 只重建 14 张 `poll_*` + `sys_user_sync`。如果 `pollcz` 之前装过旧库，会留下两类垃圾：

- 旧业务表 3 张：`poll_target`、`poll_task_detail`、`poll_result`（v3.1 已用 `poll_bz_*` / `poll_gb_*` 替代）；
- 旧 Quartz 小写表 11 张：目标机是大小写敏感（`lower_case_table_names=0`），`DROP TABLE IF EXISTS QRTZ_*` 不会顺带删掉旧的 `qrtz_*`，于是大小写两套并存，看起来像"框架表命名不对"。

处理方式二选一：

1. **最干净**：先跑 `00_reset_pollcz.sql`（`DROP DATABASE pollcz` + 重建空库），再按 01 → 02 → 03 重跑。会丢弃该库全部内容，但一次清掉旧表和大小写重复表；
2. **保留现状**：先跑 `06_audit_leftovers.sql` 确认，再把 `07_cleanup_leftovers.sql` 的两个开关改成 1 执行。

`QRTZ_*` 大写是 RuoYi 官方写法，Quartz 的 SQL 也按大写表名拼；在大小写敏感的 MySQL 上不要把它改成小写，否则 Quartz 会报表不存在。要让全库表名都不区分大小写，只能在初始化 MySQL 数据目录前设 `lower_case_table_names=1`，不能运行时改。


## 执行顺序（DataGrip）

1. 连 `guocai`，左侧选中 `pollcz`（没有就先建空库，或在 01 里保留 `CREATE DATABASE`）。
2. **库不干净时先跑 `00_reset_pollcz.sql`**（整库删除重建，会丢该库全部内容）。
3. 打开 `01_ruoyi_boot4.sql`，整文件执行；遇到 `DROP TABLE` 确认框点 **Execute**。
4. 打开 `02_business_v31.sql`，整文件执行。
5. 打开 `03_verify.sql`，执行；17 行应全为 `PASS`。
6. 需要修掉审查发现的问题，执行 `05_review_fixes_optional.sql`；**执行后 03 的第 05 项期望值要从 19 改成 28**。
7. 需要算分再执行 `04_optional_seed_weights.sql`。
8. 需要业务数据再执行 `10_data_import.sql` → `11_verify_data.sql`（→ `12_create_accounts_from_roster.sql`）。


若报 `1044 Access denied ... CREATE`：把 01 里的 `create database ...` 一行删掉，改用已存在的 `pollcz`，或在 DataGrip 里先让 DBA 建库。

命令行等价（文件名保持英文，路径不要带中文）：

```powershell
mysql -h 192.168.12.36 -P 3307 -u polltest -p --default-character-set=utf8mb4 < 01_ruoyi_boot4.sql
mysql -h 192.168.12.36 -P 3307 -u polltest -p --default-character-set=utf8mb4 pollcz < 02_business_v31.sql
mysql -h 192.168.12.36 -P 3307 -u polltest -p --default-character-set=utf8mb4 pollcz < 03_verify.sql
```

## 预期结果

- 表总数 **46**：框架 31 + 业务 15。
- 业务表 **14** 张 `poll_*` + `sys_user_sync`，全部为空。
- `CHECK` 约束 **19** 个（v3.1 的值域约束）。
- 字符集/排序规则全部 `utf8mb4` / `utf8mb4_general_ci`。
- 账号 3 个：`admin`、`ry`、`zzb`，密码均为 `admin123`（首次登录请改）。
- 角色 3 个：超级管理员 / 评议人 / 业务管理员；测评菜单 26 条（2000~2025）。

本机演练证据：临时库 `pollcz_it` 按 01→02 执行后，`03_verify.sql` **17/17 PASS**；15 张业务表结构与「现网结构 → 执行 v3.1 DDL」的结果逐字节一致（忽略 `AUTO_INCREMENT`）。

## 必须知道的限制

1. **v3.1 结构当前后端跑不了**。`D:\RuoYi-Vue-springboot4\ruoyi-poll` 的 mapper 仍读写 `poll_target` / `poll_task_detail` / `poll_result`，而 02 建的是 `poll_bz_*` / `poll_gb_*`。这个库适合做结构评审/下一阶段开发库；要直接跑现有代码，请用 `02b_business_legacy.sql`。
2. **没有任何业务数据**：名册 0、对象 0、任务 0、待办 0、票 0。要搬生产数据是另一件事（`_db\oripoll2-before-boot4-cutover.sql`，10.28 MB，含 29,638 张 `FAKE:` 可反推票，正式环境必须先清）。
3. **没有评议人账号**。init.sql 里按名册批量建号那段依赖旧 `poll_user.id`，v3.1 下会建错，已从 01 中剔除；导完名册后需要单独跑建号脚本。
4. **权重默认没有**，不跑 04 则算分全 0。
5. **孤儿数据 20010010 不用修**：空库不存在孤儿，v3.1 的 `fix-orphan-20010010.sql` 只对搬数据时有意义。
6. 后端要连这个库，需改 `application-druid.yml` 的 `url` 为
   `jdbc:mysql://192.168.12.36:3307/pollcz?...`，`username` 改成目标账号；口令不要写进文档或提交。

## 回滚

- 目标库整库回滚：`DROP DATABASE pollcz;`（执行前确认库名，别在 `oripoll2` 上跑）。
- 单表回滚：02 / 02b 都带 `DROP TABLE IF EXISTS`，重跑即可重建。
- 本机演练库 `pollcz_build`、`pollcz_it`、`pollcz_legacy` 可随时删除（都只在本机 3306，不涉及目标机）：

```sql
drop database if exists pollcz_build;
drop database if exists pollcz_it;
drop database if exists pollcz_legacy;
```

## 生成方式（可复现）

1. `01`：从 `init.sql` 按段落抽取「ry_20260417 + quartz + poll_menu + poll_menu_v2 + 角色可见范围」，剔除 `poll_schema` 旧表和按名册建号段，库名改为 `pollcz`，`sys_user.user_name` 改为 `varchar(64)` 并加 `uk_user_name`。
2. `02`：本机临时库 `pollcz_build` 导入现网 4 张公共表结构 → 执行 `ddl-2026-11-22-v3.sql` → `mysqldump --no-data` 导出 15 张表。
3. `02b`：`mysqldump --no-data oripoll2` 的 7 张旧业务表。
4. `03`：对演练库逐项断言，全部 PASS 后固化为脚本。
