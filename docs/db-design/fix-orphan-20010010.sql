-- =============================================================================
-- oripoll2 · 迁移前数据修复：补回 20010010（2026-11-22）
-- 现象：poll_user / poll_target 里没有这个人，但
--   poll_task_detail 有 45 行（他作为评议人评班子）+ 187 行（别人评他）
--   poll_result 有 114 行（别人投给他的票，107 MID + 5 LEADER + 2 BEN）
-- 后果：不修就迁移，会静默丢掉 346 行、114 张票，task 1 的
--   submitted(5771) 与 result_cnt 也会对不上。
-- 依据：老库 oripoll.gbcpdx(id=20010010, 党委办公室常务副主任) +
--       oripoll.user(人员0010, 党委办公室)；identity 由 45 行明细反推为 MID
--       （44 MID + 1 BEN），sort=2（20010009 是 1、20010011 是 3）。
-- 幂等：已存在则跳过，可重复执行。
-- 执行：在 ddl-2026-11-22-v3.sql 之前、migrate 之前。
-- =============================================================================

-- 1.1 名册补一行（老结构：主键是 (id, batch_id)，id 就是工号）
INSERT INTO `poll_user`
  (`id`, `batch_id`, `xm`, `szdw`, `current_identity`, `status`, `create_time`)
SELECT '20010010', 1, '人员0010', '党委办公室', 'MID', 0,
       COALESCE((SELECT MIN(d.`create_time`) FROM `poll_task_detail` d WHERE d.`user_id` = '20010010'), NOW())
WHERE NOT EXISTS (
  SELECT 1 FROM `poll_user` u WHERE u.`id` = '20010010' AND u.`batch_id` = 1
);

-- 1.2 干部对象补一行（老结构：target_type=2，班子是 1）
INSERT INTO `poll_target`
  (`id`, `batch_id`, `target_type`, `dept_type`, `mc`, `szdw`, `zw`, `sort`, `status`, `create_time`)
SELECT '20010010', 1, 2, 2, '人员0010', '党委办公室', '党委办公室常务副主任', 2, 0,
       COALESCE((SELECT MIN(d.`create_time`) FROM `poll_task_detail` d WHERE d.`target_id` = '20010010'), NOW())
WHERE NOT EXISTS (
  SELECT 1 FROM `poll_target` t WHERE t.`id` = '20010010' AND t.`batch_id` = 1
);

-- -----------------------------------------------------------------------------
-- 二、修复后检查（期望：对象 222 = 45 + 177；孤儿 0；task1 对账 5771 = 5771）
-- -----------------------------------------------------------------------------

SELECT 'target_total' AS item, COUNT(*) AS cnt FROM `poll_target`
UNION ALL SELECT 'target_bz', COUNT(*) FROM `poll_target` WHERE `target_type` = 1
UNION ALL SELECT 'target_gb', COUNT(*) FROM `poll_target` WHERE `target_type` = 2
UNION ALL SELECT 'user_total', COUNT(*) FROM `poll_user`;

SELECT 'detail_user_orphan' AS item, COUNT(*) AS cnt
FROM `poll_task_detail` d
JOIN `poll_task` tk ON tk.`id` = d.`task_id`
LEFT JOIN `poll_user` u ON u.`batch_id` = tk.`batch_id` AND u.`id` = d.`user_id`
WHERE u.`id` IS NULL
UNION ALL
SELECT 'detail_target_orphan', COUNT(*)
FROM `poll_task_detail` d
JOIN `poll_task` tk ON tk.`id` = d.`task_id`
LEFT JOIN `poll_target` t ON t.`batch_id` = tk.`batch_id` AND t.`id` = d.`target_id` AND t.`target_type` = tk.`target_type`
WHERE t.`id` IS NULL
UNION ALL
SELECT 'result_target_orphan', COUNT(*)
FROM `poll_result` r
JOIN `poll_task` tk ON tk.`id` = r.`task_id`
LEFT JOIN `poll_target` t ON t.`batch_id` = tk.`batch_id` AND t.`id` = r.`target_id` AND t.`target_type` = tk.`target_type`
WHERE t.`id` IS NULL;

SELECT tk.`id` AS task_id,
       (SELECT COUNT(*) FROM `poll_task_detail` d WHERE d.`task_id` = tk.`id` AND d.`status` = 1) AS submitted,
       (SELECT COUNT(*) FROM `poll_result` r WHERE r.`task_id` = tk.`id`) AS result_cnt
FROM `poll_task` tk
ORDER BY tk.`id`;
