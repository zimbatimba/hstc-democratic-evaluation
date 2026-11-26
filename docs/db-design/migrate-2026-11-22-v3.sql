-- =============================================================================
-- oripoll2 · 数据迁移 v3（2026-11-22）
-- 作用：把老结构 poll_target / poll_task_detail / poll_result 搬进拆表后的新结构
-- 前提：ddl-2026-11-22-v3.sql 已执行成功（新表存在、poll_user 已换主键）
-- 注意：本脚本只跑一次；重跑前必须先清空 10 张新表并重建 tmp_target_map
-- 执行：mysql -u root -p --default-character-set=utf8mb4 oripoll2 < migrate-2026-11-22-v3.sql
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 〇、备份（在命令行执行，不在本文件里）
-- -----------------------------------------------------------------------------
-- mysqldump -u root -p --single-transaction --routines --triggers --events \
--   --default-character-set=utf8mb4 oripoll2 > D:\oripoll\_db\oripoll2-before-v3-20261122.sql
--
-- 另存一份「只含业务表」的轻量备份，出问题时可单表回灌：
-- mysqldump -u root -p --single-transaction --default-character-set=utf8mb4 \
--   oripoll2 poll_batch poll_user poll_target poll_task poll_task_detail poll_result \
--   poll_weight_rule > D:\oripoll\_db\poll-business-before-v3-20261122.sql


-- -----------------------------------------------------------------------------
-- 一、前置检查（任何一行不符合预期就停，不要继续）
-- -----------------------------------------------------------------------------

-- 1.1 老数据规模：期望 1 届 / 1515 人 / 221 对象（45+176）/ 2 任务
SELECT 'batch' AS item, COUNT(*) AS cnt FROM poll_batch
UNION ALL SELECT 'user', COUNT(*) FROM poll_user
UNION ALL SELECT 'target_total', COUNT(*) FROM poll_target
UNION ALL SELECT 'target_bz', COUNT(*) FROM poll_target WHERE target_type = 1
UNION ALL SELECT 'target_gb', COUNT(*) FROM poll_target WHERE target_type = 2
UNION ALL SELECT 'task', COUNT(*) FROM poll_task
UNION ALL SELECT 'detail_total', COUNT(*) FROM poll_task_detail
UNION ALL SELECT 'result_total', COUNT(*) FROM poll_result;

-- 1.2 新表必须是空的（全为 0 才能继续）
SELECT 'bz_target' AS t, COUNT(*) AS cnt FROM poll_bz_target
UNION ALL SELECT 'bz_detail', COUNT(*) FROM poll_bz_detail
UNION ALL SELECT 'bz_result', COUNT(*) FROM poll_bz_result
UNION ALL SELECT 'bz_score_snapshot', COUNT(*) FROM poll_bz_score_snapshot
UNION ALL SELECT 'bz_item_snapshot', COUNT(*) FROM poll_bz_item_snapshot
UNION ALL SELECT 'gb_target', COUNT(*) FROM poll_gb_target
UNION ALL SELECT 'gb_detail', COUNT(*) FROM poll_gb_detail
UNION ALL SELECT 'gb_result', COUNT(*) FROM poll_gb_result
UNION ALL SELECT 'gb_score_snapshot', COUNT(*) FROM poll_gb_score_snapshot
UNION ALL SELECT 'gb_item_snapshot', COUNT(*) FROM poll_gb_item_snapshot;

-- 1.3 同届班子不能重名（否则 §二 的映射会一对多）：期望 0 行
SELECT batch_id, mc, COUNT(*) AS cnt
FROM poll_target
WHERE target_type = 1
GROUP BY batch_id, mc
HAVING COUNT(*) > 1;

-- 1.4 工号必须非空且同届唯一：期望 0 行
SELECT batch_id, id, COUNT(*) AS cnt
FROM poll_target
WHERE target_type = 2
GROUP BY batch_id, id
HAVING COUNT(*) > 1;

-- 1.5 明细/结果里不能有匹配不上的对象（未知 target_type 或悬空 target_id）
SELECT d.task_id, COUNT(*) AS cnt
FROM poll_task_detail d
JOIN poll_task tk ON tk.id = d.task_id
LEFT JOIN poll_target t
       ON t.batch_id = tk.batch_id AND t.id = d.target_id AND t.target_type = tk.target_type
WHERE t.id IS NULL
GROUP BY d.task_id;

SELECT r.task_id, COUNT(*) AS cnt
FROM poll_result r
JOIN poll_task tk ON tk.id = r.task_id
LEFT JOIN poll_target t
       ON t.batch_id = tk.batch_id AND t.id = r.target_id AND t.target_type = tk.target_type
WHERE t.id IS NULL
GROUP BY r.task_id;


-- 1.6 明细里不能有匹配不上的人（悬空 user_id）：期望 0 行
--     2026-11-22 实库体检：20010010 在明细/结果里有 346 行，但名册和对象表都没有他。
--     不修就迁 = 静默丢 114 张票，且 task 1 的 submitted 与 result_cnt 会对不上。
--     先跑 fix-orphan-20010010.sql，再回到本文件。
SELECT d.task_id, COUNT(*) AS cnt
FROM poll_task_detail d
JOIN poll_task tk ON tk.id = d.task_id
LEFT JOIN poll_user u ON u.batch_id = tk.batch_id AND u.gh = d.user_id
WHERE u.id IS NULL
GROUP BY d.task_id;


-- -----------------------------------------------------------------------------
-- 二、对象映射（旧的业务码 → 新的自增 id）
--     班子旧 id = 01..45，干部旧 id = 8 位工号，都只在「届内」唯一
-- -----------------------------------------------------------------------------

DROP TABLE IF EXISTS `tmp_target_map`;
CREATE TABLE `tmp_target_map` (
  `batch_id`    bigint      NOT NULL COMMENT '届',
  `target_type` tinyint     NOT NULL COMMENT '1 班子 2 干部',
  `old_code`    varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '老库 business code',
  `new_id`      bigint      NOT NULL COMMENT '新表自增 id',
  PRIMARY KEY (`batch_id`, `target_type`, `old_code`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='迁移临时映射表，迁完即删';

START TRANSACTION;

-- 2.1 班子对象：不带任何编码，只有名称/单位/类型的当届快照
INSERT INTO `poll_bz_target`
  (`batch_id`, `dept_type`, `mc`, `szdw`, `sort`, `status`, `create_time`)
SELECT t.`batch_id`, t.`dept_type`, t.`mc`, t.`szdw`,
       COALESCE(t.`sort`, 0), COALESCE(t.`status`, 0), COALESCE(t.`create_time`, NOW())
FROM `poll_target` t
WHERE t.`target_type` = 1
ORDER BY t.`batch_id`, t.`sort`, t.`id`;

-- 2.2 干部对象：老 id 直接就是工号，落到 gh 列（业务唯一，不参与子表关联）
INSERT INTO `poll_gb_target`
  (`batch_id`, `gh`, `dept_type`, `mc`, `szdw`, `zw`, `sort`, `status`, `create_time`)
SELECT t.`batch_id`, t.`id`, t.`dept_type`, t.`mc`, t.`szdw`,
       NULLIF(t.`zw`, ''), COALESCE(t.`sort`, 0), COALESCE(t.`status`, 0),
       COALESCE(t.`create_time`, NOW())
FROM `poll_target` t
WHERE t.`target_type` = 2
ORDER BY t.`batch_id`, t.`sort`, t.`id`;

-- 2.3 建映射：班子按 (batch_id, mc)，干部按 (batch_id, gh)
INSERT INTO `tmp_target_map` (`batch_id`, `target_type`, `old_code`, `new_id`)
SELECT t.`batch_id`, 1, t.`id`, n.`id`
FROM `poll_target` t
JOIN `poll_bz_target` n
  ON n.`batch_id` = t.`batch_id` AND n.`mc` = t.`mc`
WHERE t.`target_type` = 1;

INSERT INTO `tmp_target_map` (`batch_id`, `target_type`, `old_code`, `new_id`)
SELECT t.`batch_id`, 2, t.`id`, n.`id`
FROM `poll_target` t
JOIN `poll_gb_target` n
  ON n.`batch_id` = t.`batch_id` AND n.`gh` = t.`id`
WHERE t.`target_type` = 2;


-- -----------------------------------------------------------------------------
-- 三、待办明细（49,440 行）
--     旧：user_id = 工号字符串，target_id = 业务码
--     新：user_id = poll_user.id，target_id = 对象表 id
-- -----------------------------------------------------------------------------

INSERT INTO `poll_bz_detail`
  (`task_id`, `user_id`, `target_id`, `identity_type`, `status`, `submit_time`, `create_time`)
SELECT d.`task_id`, u.`id`, m.`new_id`, d.`identity_type`,
       COALESCE(d.`status`, 0), d.`submit_time`, COALESCE(d.`create_time`, NOW())
FROM `poll_task_detail` d
JOIN `poll_task` tk      ON tk.`id` = d.`task_id`
JOIN `tmp_target_map` m  ON m.`batch_id` = tk.`batch_id`
                        AND m.`target_type` = 1
                        AND m.`old_code` = d.`target_id`
JOIN `poll_user` u       ON u.`batch_id` = tk.`batch_id` AND u.`gh` = d.`user_id`
WHERE tk.`target_type` = 1;

INSERT INTO `poll_gb_detail`
  (`task_id`, `user_id`, `target_id`, `identity_type`, `status`, `submit_time`, `create_time`)
SELECT d.`task_id`, u.`id`, m.`new_id`, d.`identity_type`,
       COALESCE(d.`status`, 0), d.`submit_time`, COALESCE(d.`create_time`, NOW())
FROM `poll_task_detail` d
JOIN `poll_task` tk      ON tk.`id` = d.`task_id`
JOIN `tmp_target_map` m  ON m.`batch_id` = tk.`batch_id`
                        AND m.`target_type` = 2
                        AND m.`old_code` = d.`target_id`
JOIN `poll_user` u       ON u.`batch_id` = tk.`batch_id` AND u.`gh` = d.`user_id`
WHERE tk.`target_type` = 2;


-- -----------------------------------------------------------------------------
-- 四、匿名结果（29,652 行）
--     旧：target_id = 业务码；新：target_id = 对象表 id
--     结果表仍然没有 user_id，不引入任何可回连的字段
-- -----------------------------------------------------------------------------

INSERT INTO `poll_bz_result`
  (`task_id`, `target_id`, `identity_type`, `ticket_code`, `overall_score`, `sub_items_json`, `create_time`)
SELECT r.`task_id`, m.`new_id`, r.`identity_type`, r.`ticket_code`,
       r.`overall_score`, r.`sub_items_json`, COALESCE(r.`create_time`, CURDATE())
FROM `poll_result` r
JOIN `poll_task` tk      ON tk.`id` = r.`task_id`
JOIN `tmp_target_map` m  ON m.`batch_id` = tk.`batch_id`
                        AND m.`target_type` = 1
                        AND m.`old_code` = r.`target_id`
WHERE tk.`target_type` = 1;

INSERT INTO `poll_gb_result`
  (`task_id`, `target_id`, `identity_type`, `ticket_code`, `overall_score`, `sub_items_json`, `create_time`)
SELECT r.`task_id`, m.`new_id`, r.`identity_type`, r.`ticket_code`,
       r.`overall_score`, r.`sub_items_json`, COALESCE(r.`create_time`, CURDATE())
FROM `poll_result` r
JOIN `poll_task` tk      ON tk.`id` = r.`task_id`
JOIN `tmp_target_map` m  ON m.`batch_id` = tk.`batch_id`
                        AND m.`target_type` = 2
                        AND m.`old_code` = r.`target_id`
WHERE tk.`target_type` = 2;

COMMIT;


-- -----------------------------------------------------------------------------
-- 五、迁移后对账（必须全部相等；不等就回滚重来，别急着下线老表）
-- -----------------------------------------------------------------------------

-- 5.1 对象数：bz 45 / gb 176
SELECT 'bz_target' AS t, COUNT(*) AS cnt FROM poll_bz_target
UNION ALL SELECT 'gb_target', COUNT(*) FROM poll_gb_target;

-- 5.2 待办数：新表按 task 汇总，必须等于老表同 task 的条数
SELECT tk.`id` AS task_id, tk.`target_type`,
       (SELECT COUNT(*) FROM poll_task_detail d WHERE d.`task_id` = tk.`id`) AS old_cnt,
       CASE tk.`target_type`
         WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_detail n WHERE n.`task_id` = tk.`id`)
         ELSE       (SELECT COUNT(*) FROM poll_gb_detail n WHERE n.`task_id` = tk.`id`)
       END AS new_cnt
FROM poll_task tk
ORDER BY tk.`id`;

-- 5.3 结果数：同上
SELECT tk.`id` AS task_id, tk.`target_type`,
       (SELECT COUNT(*) FROM poll_result r WHERE r.`task_id` = tk.`id`) AS old_cnt,
       CASE tk.`target_type`
         WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_result n WHERE n.`task_id` = tk.`id`)
         ELSE       (SELECT COUNT(*) FROM poll_gb_result n WHERE n.`task_id` = tk.`id`)
       END AS new_cnt
FROM poll_task tk
ORDER BY tk.`id`;

-- 5.4 分数总和：整数/小数都要对得上（防止 join 放大或截断）
SELECT tk.`id` AS task_id,
       (SELECT COALESCE(SUM(r.`overall_score`), 0) FROM poll_result r WHERE r.`task_id` = tk.`id`) AS old_sum,
       CASE tk.`target_type`
         WHEN 1 THEN (SELECT COALESCE(SUM(n.`overall_score`), 0) FROM poll_bz_result n WHERE n.`task_id` = tk.`id`)
         ELSE       (SELECT COALESCE(SUM(n.`overall_score`), 0) FROM poll_gb_result n WHERE n.`task_id` = tk.`id`)
       END AS new_sum
FROM poll_task tk
ORDER BY tk.`id`;

-- 5.5 应评/已交/结果三方对账：submitted 必须等于 result_cnt（老系统不变式）
SELECT tk.`id` AS task_id,
       CASE tk.`target_type` WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_detail WHERE task_id = tk.`id` AND status = 1)
                             ELSE (SELECT COUNT(*) FROM poll_gb_detail WHERE task_id = tk.`id` AND status = 1) END AS submitted,
       CASE tk.`target_type` WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_result WHERE task_id = tk.`id`)
                             ELSE (SELECT COUNT(*) FROM poll_gb_result WHERE task_id = tk.`id`) END AS result_cnt
FROM poll_task tk
ORDER BY tk.`id`;


-- -----------------------------------------------------------------------------
-- 六、老表下线（确认 5.x 全部通过、且系统在新表上跑过一轮后再执行）
--     先改名保留一周，不要直接 DROP
-- -----------------------------------------------------------------------------
-- RENAME TABLE `poll_target`       TO `poll_target_old_20261122`,
--              `poll_task_detail`  TO `poll_task_detail_old_20261122`,
--              `poll_result`       TO `poll_result_old_20261122`;
--
-- 一周后确认无回滚需求，再：
-- DROP TABLE IF EXISTS `poll_target_old_20261122`,
--                      `poll_task_detail_old_20261122`,
--                      `poll_result_old_20261122`;

DROP TABLE IF EXISTS `tmp_target_map`;
