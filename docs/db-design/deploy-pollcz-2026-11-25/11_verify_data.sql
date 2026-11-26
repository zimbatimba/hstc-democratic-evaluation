-- =============================================================================
-- pollcz 11 · 导入数据后的核对（只读）
-- =============================================================================
-- 期望：第 1 节计数与文件头一致；第 2 节全部 PASS；第 3 节 FAKE 票 29,638；
--       第 4/5 节 0 行。
-- =============================================================================

use `pollcz`;

-- 1. 行数
select 'poll_batch' as t, count(*) as c from `poll_batch`
union all select 'poll_user', count(*) from `poll_user`
union all select 'poll_weight_rule', count(*) from `poll_weight_rule`
union all select 'poll_task', count(*) from `poll_task`
union all select 'poll_bz_target', count(*) from `poll_bz_target`
union all select 'poll_bz_detail', count(*) from `poll_bz_detail`
union all select 'poll_bz_result', count(*) from `poll_bz_result`
union all select 'poll_gb_target', count(*) from `poll_gb_target`
union all select 'poll_gb_detail', count(*) from `poll_gb_detail`
union all select 'poll_gb_result', count(*) from `poll_gb_result`
union all select 'poll_bz_score_snapshot', count(*) from `poll_bz_score_snapshot`
union all select 'poll_bz_item_snapshot', count(*) from `poll_bz_item_snapshot`
union all select 'poll_gb_score_snapshot', count(*) from `poll_gb_score_snapshot`
union all select 'poll_gb_item_snapshot', count(*) from `poll_gb_item_snapshot`
union all select 'sys_user_sync', count(*) from `sys_user_sync`;

-- 2. 对账：每个任务的「已交待办 = 结果票数」
select 'bz' as domain, d.task_id,
       sum(d.`status` = 1) as submitted,
       (select count(*) from `poll_bz_result` r where r.`task_id` = d.`task_id`) as result_cnt,
       if(sum(d.`status` = 1) = (select count(*) from `poll_bz_result` r where r.`task_id` = d.`task_id`),
          'PASS', 'FAIL') as result
from `poll_bz_detail` d
group by d.task_id
union all
select 'gb', d.task_id,
       sum(d.`status` = 1),
       (select count(*) from `poll_gb_result` r where r.`task_id` = d.`task_id`),
       if(sum(d.`status` = 1) = (select count(*) from `poll_gb_result` r where r.`task_id` = d.`task_id`),
          'PASS', 'FAIL')
from `poll_gb_detail` d
group by d.task_id;

-- 3. 模拟票数量（演示数据；正式投票前要清）
select 'bz_fake' as t, count(*) as c from `poll_bz_result` where `ticket_code` like 'FAKE:%'
union all select 'gb_fake', count(*) from `poll_gb_result` where `ticket_code` like 'FAKE:%'
union all select 'bz_real', count(*) from `poll_bz_result` where `ticket_code` not like 'FAKE:%'
union all select 'gb_real', count(*) from `poll_gb_result` where `ticket_code` not like 'FAKE:%';

-- 4. 分数与票根长度（应为 0）
select 'bz_score_bad' as t, count(*) as c from `poll_bz_result` where `overall_score` not between 0.2 and 1.0
union all select 'gb_score_bad', count(*) from `poll_gb_result` where `overall_score` not between 0.2 and 1.0
union all select 'ticket_len_bad', count(*) from (
    select `ticket_code` from `poll_bz_result` where char_length(`ticket_code`) not between 18 and 32
    union all
    select `ticket_code` from `poll_gb_result` where char_length(`ticket_code`) not between 18 and 32
) x;

-- 5. 已交但无提交时间（应为 0）
select 'bz_submitted_no_time' as t, count(*) as c
from `poll_bz_detail` where `status` = 1 and `submit_time` is null
union all select 'gb_submitted_no_time', count(*)
from `poll_gb_detail` where `status` = 1 and `submit_time` is null;
