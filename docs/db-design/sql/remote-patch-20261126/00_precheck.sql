-- =============================================================================
-- 远程 pollcz 补丁 · 00 预检（只读，不改任何数据）
-- =============================================================================
-- 用法：DataGrip 连 guocai（192.168.12.36:3307），选中 pollcz，整文件执行。
-- 目的：先看清远程库现状，再决定要跑 01 / 03 里的哪些补丁。
-- 最后两组结果：PASS/FAIL 清单 + 关键计数。
-- =============================================================================

SET NAMES utf8mb4;

select database() as current_db, version() as mysql_version,
       @@character_set_database as db_charset, @@lower_case_table_names as lower_case_tables;

-- ---------------------------------------------------------------------------
-- 1. 业务表是否齐全（v3.1 应为 14 张 poll_* + sys_user_sync = 15 张）
-- ---------------------------------------------------------------------------
select '表检查' as section, t.expected_table,
       case when exists (select 1 from information_schema.tables
                         where table_schema = database() and table_name = t.expected_table)
            then 'PASS' else 'FAIL(缺表)' end as result
from (
  select 'poll_batch' as expected_table
  union all select 'poll_user'
  union all select 'poll_weight_rule'
  union all select 'poll_task'
  union all select 'poll_bz_target'
  union all select 'poll_gb_target'
  union all select 'poll_bz_detail'
  union all select 'poll_gb_detail'
  union all select 'poll_bz_result'
  union all select 'poll_gb_result'
  union all select 'poll_bz_score_snapshot'
  union all select 'poll_gb_score_snapshot'
  union all select 'poll_bz_item_snapshot'
  union all select 'poll_gb_item_snapshot'
  union all select 'sys_user_sync'
) t
order by result desc, t.expected_table;

-- ---------------------------------------------------------------------------
-- 2. 旧表残留（v3.1 已废弃，存在也不影响运行，只提示）
-- ---------------------------------------------------------------------------
select '旧表残留' as section, table_name as legacy_table, 'INFO(可清理)' as result
from information_schema.tables
where table_schema = database()
  and table_name in ('poll_target', 'poll_task_detail', 'poll_result');

-- ---------------------------------------------------------------------------
-- 3. 菜单现状：关键 8 个菜单是否存在、当前组件与权限
-- ---------------------------------------------------------------------------
select menu_id, menu_name, parent_id, menu_type, path, component, perms, status
from sys_menu
where menu_id in (2003, 2004, 2005, 2006, 2010, 2011, 2013, 2014, 2015, 2016, 2017, 2018, 2019,
                  2020, 2021, 2022, 2023, 2024, 2025, 2030, 2031, 2032, 2033,
                  2050, 2051, 2055, 2060, 2061)
order by menu_id;

-- 菜单补丁是否已打：看 2030/2050/2060 是否存在
select '菜单补丁' as section,
       case when (select count(*) from sys_menu where menu_id in (2030, 2050, 2060)) = 3
            then 'PASS(已打)' else 'TODO(未打或不全)' end as result,
       (select count(*) from sys_menu where menu_id in (2030, 2050, 2060)) as found_menus;

-- role 3（业务管理员）当前授权数
select 'role3 授权' as section, count(*) as granted
from sys_role_menu where role_id = 3;

-- ---------------------------------------------------------------------------
-- 4. CHECK 约束数量（19=未跑 05；28=已跑 05）
-- ---------------------------------------------------------------------------
select 'CHECK 约束' as section, count(*) as check_count,
       case when count(*) >= 28 then 'PASS(已跑 05)' else 'TODO(建议跑 03 可选补丁)' end as result
from information_schema.table_constraints
where constraint_schema = database() and constraint_type = 'CHECK';

-- ---------------------------------------------------------------------------
-- 5. 数据量（判断远程是否已导入生产数据）
-- ---------------------------------------------------------------------------
select '数据量' as section,
  (select count(*) from poll_batch)               as batches,
  (select count(*) from poll_user)                as roster,
  (select count(*) from poll_task)                as tasks,
  (select count(*) from poll_bz_target)           as bz_targets,
  (select count(*) from poll_gb_target)           as gb_targets,
  (select count(*) from poll_bz_detail)           as bz_details,
  (select count(*) from poll_gb_detail)           as gb_details,
  (select count(*) from poll_bz_result)           as bz_results,
  (select count(*) from poll_gb_result)           as gb_results,
  (select count(*) from sys_user)                 as sys_users;
