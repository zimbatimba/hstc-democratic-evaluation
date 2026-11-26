# 远程 pollcz 补丁包（2026-11-26）

目标：把 **M1~M9 的菜单/按钮权限**补到远程 `pollcz`（`guocai / 192.168.12.36:3307`），并提供预检、核对、回滚。

## 文件与执行顺序

| 顺序 | 文件 | 读/写 | 作用 |
|---|---|---|---|
| 1 | `00_precheck.sql` | 只读 | 表是否齐全、菜单现状、CHECK 约束数、数据量 |
| 2 | `01_patch_menu.sql` | 写 | 自动备份两张菜单表 → 打 M1~M5+M9 菜单补丁 → 总核对 |
| 3 | `02_verify.sql` | 只读 | 页面/权限点/role3 授权/异常 四项核对 |
| 4 | `03_optional_check_constraints.sql` | 写（可选） | 仅当预检显示 CHECK=19 时执行，收紧约束到 28 |
| 回滚 | `91_rollback_menu.sql` | 写 | 用 01 的备份表恢复菜单 |

## 怎么跑

1. DataGrip 连 `guocai`（`192.168.12.36:3307`，账号 `polltest`）。
2. 选中 `pollcz`，先整文件执行 `00_precheck.sql`。
   - 「表检查」必须全 PASS；有 FAIL 说明远程还不是 v3.1 结构，**不要继续**，先跑部署包 `01/02/03`。
   - 记下「菜单补丁」「CHECK 约束」两项结果。
3. 执行 `01_patch_menu.sql`。它自己会做备份（表已存在则保留首次备份），并在最后输出核对结果。
4. 执行 `02_verify.sql`。期望：
   - 页面 7 项 `_ok` 全是 1；
   - 「权限点缺失」区块 0 行、「权限点缺失数」= 0；
   - 「role3 未授权」0 行、授权数 = 25；
   - 「异常」三项全 0。
5. 若 `00` 显示 CHECK=19 且需要数据质量约束，执行 `03_optional_check_constraints.sql`（**只跑一次**）。
6. **重新登录后台**（菜单和权限在登录时加载，旧 token 不会刷新）。

## 回滚

`91_rollback_menu.sql` 会把 `sys_menu` / `sys_role_menu` 整体恢复到 01 执行前的备份。执行前确认：

- 备份表 `sys_menu_bak_20261126` / `sys_role_menu_bak_20261126` 存在；
- 01 之后没有手工加过其他菜单（否则会一起被覆盖）。

## 说明

- `01` 是幂等的：先删后插 / 按 id update，可重复执行。
- 菜单补丁只动 `sys_menu` / `sys_role_menu`，**不动任何业务表**。
- 权限点覆盖：`poll:batch/roster/target/weight/task/result/sync:*` 共 30 个，脚本与后端 `@PreAuthorize` 一一对应。
- 测评端 `/poll/evaluate/*` 设计上「登录即可」，没有独立权限点，不在菜单补丁范围。
- 若远程库名不是 `pollcz`，把 01/02/03/91 里的 `use pollcz;` 改掉再跑。
