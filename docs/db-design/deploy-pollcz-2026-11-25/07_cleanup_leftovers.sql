-- =============================================================================
-- pollcz 07 · 清理旧表（默认不执行，必须先看 06 的结果）
-- =============================================================================
-- 清理对象（精确名单，没有通配符）：
--   A. 旧业务表 3 张：poll_target、poll_task_detail、poll_result
--      —— v3.1 已用 poll_bz_* / poll_gb_* 取代，02 不会再创建它们。
--   B. 小写 Quartz 旧表 11 张：qrtz_blob_triggers ~ qrtz_triggers
--      —— 仅当目标库 lower_case_table_names=0（大小写敏感）且 11 张大写表
--         QRTZ_* 已存在时才删；否则守护条件不成立，脚本只打印跳过原因。
--
-- 影响：
--   A. 这 3 张表里的历史待办/票会永久丢失。pollcz 是测试库；
--      真要找回，只能从源库 oripoll2 或 _db\oripoll2-before-boot4-cutover.sql 重新导入。
--   B. 小写 qrtz_* 若还有定时任务数据，删除后这些 job 不会自动迁移到大写表；
--      先看 06 第 4/5 节的行数，有数据就先备份。
--
-- 回滚：
--   A. 无原地回滚；只能从备份重导。
--   B. 无；Quartz 的 job 需要从 sys_job 重新初始化。
--
-- 执行方式：
--   1. 先跑 06，确认第 2 节 legacy_poll=3、qrtz_lowercase=11、第 3 节列出的就是这 14 张；
--   2. 把下面两个开关改成 1；
--   3. 整段执行；
--   4. 再跑一次 06，确认 total_tables=46、legacy_poll=0、qrtz_lowercase=0。
-- =============================================================================

use `pollcz`;

-- -----------------------------------------------------------------------------
-- 0. 预检：只读，确认对象和行数
-- -----------------------------------------------------------------------------
select table_name, table_rows,
       round((data_length + index_length) / 1024, 1) as kb
from information_schema.tables
where table_schema = 'pollcz'
  and (lower(table_name) in ('poll_target','poll_task_detail','poll_result')
       or (lower(table_name) like 'qrtz\_%' and binary table_name = binary lower(table_name)))
order by table_name;

-- -----------------------------------------------------------------------------
-- 1. 开关（默认 0 = 不删；确认后改成 1）
-- -----------------------------------------------------------------------------
set @confirm_legacy := 0;
set @confirm_qrtz   := 0;

-- -----------------------------------------------------------------------------
-- 2. 删旧业务表 3 张
-- -----------------------------------------------------------------------------
set @sql := if(@confirm_legacy = 1,
  'drop table if exists `poll_target`, `poll_task_detail`, `poll_result`',
  'select ''跳过 legacy：把 @confirm_legacy 改成 1 再执行'' as msg');
prepare s1 from @sql;
execute s1;
deallocate prepare s1;

-- -----------------------------------------------------------------------------
-- 3. 删小写 Quartz 旧表 11 张（带守护）
--    条件：confirm=1 且 lower_case_table_names=0 且大写 11 张、小写 11 张都存在
-- -----------------------------------------------------------------------------
set @lctn      := @@lower_case_table_names;
set @upper_cnt := (select count(*) from information_schema.tables
                   where table_schema = 'pollcz'
                     and lower(table_name) like 'qrtz\_%'
                     and binary table_name = binary upper(table_name));
set @lower_cnt := (select count(*) from information_schema.tables
                   where table_schema = 'pollcz'
                     and lower(table_name) like 'qrtz\_%'
                     and binary table_name = binary lower(table_name));

set @sql := if(@confirm_qrtz = 1 and @lctn = 0 and @upper_cnt = 11 and @lower_cnt = 11,
  'drop table if exists `qrtz_blob_triggers`,`qrtz_calendars`,`qrtz_cron_triggers`,`qrtz_fired_triggers`,`qrtz_job_details`,`qrtz_locks`,`qrtz_paused_trigger_grps`,`qrtz_scheduler_state`,`qrtz_simple_triggers`,`qrtz_simprop_triggers`,`qrtz_triggers`',
  concat('select ''跳过 qrtz：lctn=', @lctn,
         ' 大写=', @upper_cnt,
         ' 小写=', @lower_cnt,
         '（需 lctn=0 且大写/小写各 11）'' as msg'));
prepare s2 from @sql;
execute s2;
deallocate prepare s2;

-- -----------------------------------------------------------------------------
-- 4. 收尾核对
-- -----------------------------------------------------------------------------
select count(*) as total_tables,
       sum(lower(table_name) in ('poll_target','poll_task_detail','poll_result')) as legacy_poll,
       if(@@lower_case_table_names = 0,
          sum(lower(table_name) like 'qrtz\_%'
              and binary table_name = binary lower(table_name)),
          0) as qrtz_lowercase_dup
from information_schema.tables
where table_schema = 'pollcz';
