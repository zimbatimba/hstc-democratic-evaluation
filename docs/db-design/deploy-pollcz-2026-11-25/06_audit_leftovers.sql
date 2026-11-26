-- =============================================================================
-- pollcz 06 · 残留表只读诊断（不改任何数据）
-- =============================================================================
-- 背景：01 只重建 sys_*/gen_*/QRTZ_*，02 只重建 14 张 poll_* + sys_user_sync。
--       如果 pollcz 之前装过旧库，旧表不会被这两个脚本清掉。
-- 目标库：guocai 192.168.12.36:3307 / pollcz（大小写敏感）
-- 用法：DataGrip 选中 pollcz，整段执行，把 4 个结果集贴回来即可。
-- =============================================================================

use `pollcz`;

-- -----------------------------------------------------------------------------
-- 1. 环境：lower_case_table_names 决定表名是否区分大小写
--    0 = 区分（Linux 默认）；1 = 不区分（Windows 默认）
-- -----------------------------------------------------------------------------
select @@version                    as mysql_version,
       @@version_compile_os        as compile_os,
       @@lower_case_table_names    as lower_case_table_names,
       database()                  as current_db;

-- -----------------------------------------------------------------------------
-- 2. 总览：干净库应为 total=46 / v31=15 / legacy=0 / qrtz_lowercase_dup=0
--    qrtz_lowercase_dup 只在 lower_case_table_names=0 时有意义；
--    =1 时表名不区分大小写，显示小写是正常的，固定返回 0。
-- -----------------------------------------------------------------------------
select count(*) as total_tables,
       sum(lower(table_name) in ('poll_batch','poll_user','poll_weight_rule','poll_task',
             'poll_bz_target','poll_bz_detail','poll_bz_result','poll_bz_score_snapshot','poll_bz_item_snapshot',
             'poll_gb_target','poll_gb_detail','poll_gb_result','poll_gb_score_snapshot','poll_gb_item_snapshot',
             'sys_user_sync'))                                   as v31_business,
       sum(lower(table_name) in ('poll_target','poll_task_detail','poll_result')) as legacy_poll,
       sum(lower(table_name) like 'qrtz\_%')                     as qrtz_total,
       if(@@lower_case_table_names = 0,
          sum(lower(table_name) like 'qrtz\_%'
              and binary table_name = binary lower(table_name)),
          0)                                                     as qrtz_lowercase_dup,
       sum(lower(table_name) like 'gen\_%')                      as gen_tables
from information_schema.tables
where table_schema = 'pollcz';

-- -----------------------------------------------------------------------------
-- 3. 核心：不在预期清单里的表（这就是"不应该存在"的表）
--    预期 = 46 张，多出来的都会在这里
-- -----------------------------------------------------------------------------
select table_name, table_rows,
       round((data_length + index_length) / 1024, 1) as kb
from information_schema.tables
where table_schema = 'pollcz'
  and lower(table_name) not in (
    -- 框架 20
    'sys_dept','sys_user','sys_post','sys_role','sys_menu','sys_user_role','sys_role_menu',
    'sys_role_dept','sys_user_post','sys_oper_log','sys_dict_type','sys_dict_data','sys_config',
    'sys_logininfor','sys_job','sys_job_log','sys_notice','sys_notice_read',
    'gen_table','gen_table_column',
    -- Quartz 11
    'qrtz_blob_triggers','qrtz_calendars','qrtz_cron_triggers','qrtz_fired_triggers',
    'qrtz_job_details','qrtz_locks','qrtz_paused_trigger_grps','qrtz_scheduler_state',
    'qrtz_simple_triggers','qrtz_simprop_triggers','qrtz_triggers',
    -- 业务 15
    'poll_batch','poll_user','poll_weight_rule','poll_task',
    'poll_bz_target','poll_bz_detail','poll_bz_result','poll_bz_score_snapshot','poll_bz_item_snapshot',
    'poll_gb_target','poll_gb_detail','poll_gb_result','poll_gb_score_snapshot','poll_gb_item_snapshot',
    'sys_user_sync'
  )
order by table_name;

-- -----------------------------------------------------------------------------
-- 4. 大小写重复：同一个名字出现两张表（例如 qrtz_triggers 与 QRTZ_TRIGGERS）
--    干净库应为 0 行
-- -----------------------------------------------------------------------------
select lower(table_name) as name_lower,
       count(*)          as n,
       group_concat(table_name order by binary table_name separator ' | ') as actual_names
from information_schema.tables
where table_schema = 'pollcz'
group by lower(table_name)
having count(*) > 1;

-- -----------------------------------------------------------------------------
-- 5. 逐表分类 + 行数（方便判断旧表里有没有数据）
-- -----------------------------------------------------------------------------
select table_name,
       table_rows,
       case
         when lower(table_name) = 'sys_user_sync' then 'v3.1 业务（保留）'
         when lower(table_name) like 'poll\_%' and lower(table_name) not in
              ('poll_target','poll_task_detail','poll_result') then 'v3.1 业务（保留）'
         when lower(table_name) in ('poll_target','poll_task_detail','poll_result') then '旧 poll（应删）'
         when lower(table_name) like 'sys\_%' then 'RuoYi sys'
         when lower(table_name) like 'gen\_%' then 'RuoYi 代码生成'
         when lower(table_name) like 'qrtz\_%' and @@lower_case_table_names = 1
              then 'Quartz（LCTN=1，名称小写正常）'
         when lower(table_name) like 'qrtz\_%' and binary table_name = binary upper(table_name)
              then 'Quartz 官方大写（保留）'
         when lower(table_name) like 'qrtz\_%' then 'Quartz 小写旧表（疑似重复）'
         else '未知'
       end as category
from information_schema.tables
where table_schema = 'pollcz'
order by category, table_name;

-- -----------------------------------------------------------------------------
-- 6. 旧三表精确行数（表存在时才有意义；不存在会报错，可单独执行）
-- -----------------------------------------------------------------------------
-- select 'poll_target' as t, count(*) as c from pollcz.poll_target
-- union all select 'poll_task_detail', count(*) from pollcz.poll_task_detail
-- union all select 'poll_result', count(*) from pollcz.poll_result;
