-- =============================================================================
-- pollcz 00 · 整库重建（破坏性，仅用于可覆盖的测试库）
-- =============================================================================
-- 作用：DROP DATABASE pollcz 后重建空库，彻底清掉：
--   - 旧业务表 poll_target / poll_task_detail / poll_result
--   - 大小写重复的旧 Quartz 表 qrtz_*（目标库 lower_case_table_names=0）
--   - 其他任何历史遗留表
--
-- 影响：pollcz 内所有表和数据永久丢失（旧待办、旧票、旧 Quartz job 都不可恢复）。
--       不影响同实例的 pollzby 等其他库。
--
-- 回滚：结构可重跑 01 → 02 重建；数据只能从源库 oripoll2 或
--       D:\oripoll\_db\oripoll2-before-boot4-cutover.sql 重新导入。
--
-- 执行前确认：
--   1. 没有应用正在写 pollcz；DataGrip 里先提交/回滚未结束的事务；
--   2. 账号 polltest 有 DROP / CREATE 权限（没有会报 1044，改用 07 精确清理）；
--   3. 你确认这个库可以整库覆盖。
--
-- 执行后顺序：01 → 02 → 03（→ 05 → 04）。
-- =============================================================================

drop database if exists `pollcz`;
create database `pollcz` default character set utf8mb4 collate utf8mb4_general_ci;

-- 确认：应返回 1 行，字符集 utf8mb4、排序规则 utf8mb4_general_ci
select schema_name, default_character_set_name, default_collation_name
from information_schema.schemata
where schema_name = 'pollcz';

-- 确认：应为 0 行（空库）
select table_name
from information_schema.tables
where table_schema = 'pollcz';
