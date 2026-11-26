-- =============================================================================
-- pollcz 部署 03 · 导入后自检（v3.1 路径）
-- =============================================================================
-- 用法：01、02 执行完之后，整段执行本文件；最后一列应全部为 PASS。
-- 口径：46 表 = 框架 31（sys 18 + gen 2 + qrtz 11）+ 业务 15（poll 14 + sys_user_sync）
-- 若你走的是 02b 旧结构，本文件的 02/05/10~14 会 FAIL，属预期，见 README 的旧版自检。
-- 注意：第 10~12 项是「空库检查」。导入数据（10_data_import.sql）之后这三项会 FAIL，
--       属预期；数据核对请用 11_verify_data.sql。
-- =============================================================================

use `pollcz`;

select '01 表总数 = 46' as 检查项, 46 as 期望, count(*) as 实际,
       if(count(*) = 46, 'PASS', 'FAIL') as 结果
from information_schema.tables where table_schema = database()
union all
select '02 业务表 poll_* = 14', 14, count(*),
       if(count(*) = 14, 'PASS', 'FAIL')
from information_schema.tables
where table_schema = database() and table_name like 'poll\_%'
union all
select '03 旧表残留（poll_target/detail/result）= 0', 0, count(*),
       if(count(*) = 0, 'PASS', 'FAIL')
from information_schema.tables
where table_schema = database()
  and table_name in ('poll_target','poll_task_detail','poll_result')
union all
select '04 sys_user_sync 存在 = 1', 1, count(*),
       if(count(*) = 1, 'PASS', 'FAIL')
from information_schema.tables
where table_schema = database() and table_name = 'sys_user_sync'
union all
select '05 CHECK 约束 = 19', 19, count(*),
       if(count(*) = 19, 'PASS', 'FAIL')
from information_schema.table_constraints
where table_schema = database() and constraint_type = 'CHECK'
union all
select '06 非 utf8mb4_general_ci 的表 = 0', 0, count(*),
       if(count(*) = 0, 'PASS', 'FAIL')
from information_schema.tables
where table_schema = database() and table_collation <> 'utf8mb4_general_ci'
union all
select '07 账号数 = 3（admin/ry/zzb）', 3, count(*),
       if(count(*) = 3, 'PASS', 'FAIL')
from sys_user
union all
select '08 角色数 = 3（admin/评议人/业务管理员）', 3, count(*),
       if(count(*) = 3, 'PASS', 'FAIL')
from sys_role
union all
select '09 测评菜单 2000~2025 = 26', 26, count(*),
       if(count(*) = 26, 'PASS', 'FAIL')
from sys_menu where menu_id between 2000 and 2025
union all
select '10 空库检查：poll_user 为空 = 0', 0, count(*),
       if(count(*) = 0, 'PASS', 'FAIL')
from poll_user
union all
select '11 空库检查：对象表为空（bz+gb）= 0', 0, (select count(*) from poll_bz_target) + (select count(*) from poll_gb_target),
       if((select count(*) from poll_bz_target) + (select count(*) from poll_gb_target) = 0, 'PASS', 'FAIL')
union all
select '12 空库检查：任务/待办/结果为空 = 0', 0,
       (select count(*) from poll_task) + (select count(*) from poll_bz_detail) + (select count(*) from poll_gb_detail)
       + (select count(*) from poll_bz_result) + (select count(*) from poll_gb_result),
       if((select count(*) from poll_task) + (select count(*) from poll_bz_detail) + (select count(*) from poll_gb_detail)
           + (select count(*) from poll_bz_result) + (select count(*) from poll_gb_result) = 0, 'PASS', 'FAIL')
union all
select '13 poll_user.id 为 bigint = 1', 1, count(*),
       if(count(*) = 1, 'PASS', 'FAIL')
from information_schema.columns
where table_schema = database() and table_name = 'poll_user'
  and column_name = 'id' and data_type = 'bigint'
union all
select '14 poll_user.gh 为 varchar(64) = 1', 1, count(*),
       if(count(*) = 1, 'PASS', 'FAIL')
from information_schema.columns
where table_schema = database() and table_name = 'poll_user'
  and column_name = 'gh' and column_type = 'varchar(64)'
union all
select '15 poll_task.archive_time 存在 = 1', 1, count(*),
       if(count(*) = 1, 'PASS', 'FAIL')
from information_schema.columns
where table_schema = database() and table_name = 'poll_task' and column_name = 'archive_time'
union all
select '16 sys_user.user_name 为 varchar(64) = 1', 1, count(*),
       if(count(*) = 1, 'PASS', 'FAIL')
from information_schema.columns
where table_schema = database() and table_name = 'sys_user'
  and column_name = 'user_name' and column_type = 'varchar(64)'
union all
select '17 sys_user 唯一索引 uk_user_name 存在 = 1', 1, count(distinct index_name),
       if(count(distinct index_name) = 1, 'PASS', 'FAIL')
from information_schema.statistics
where table_schema = database() and table_name = 'sys_user' and index_name = 'uk_user_name';
