-- =============================================================================
-- oripoll2 · v3.1 验收 SQL（2026-11-22）
-- 用法：迁移完成后逐段执行，每段标题后面写了期望值；不符合就停下回滚
-- 分三部分：A 结构 / B 新表自检 / C 老新对比（老表还在时跑）
-- =============================================================================


-- -----------------------------------------------------------------------------
-- A. 结构检查
-- -----------------------------------------------------------------------------

-- A1 10 张新表的列：不应出现 code / target_code / dept_id 一类业务编码
SELECT TABLE_NAME, ORDINAL_POSITION, COLUMN_NAME, COLUMN_TYPE, IS_NULLABLE, COLUMN_KEY
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('poll_bz_target','poll_bz_detail','poll_bz_result','poll_bz_score_snapshot','poll_bz_item_snapshot',
                     'poll_gb_target','poll_gb_detail','poll_gb_result','poll_gb_score_snapshot','poll_gb_item_snapshot')
ORDER BY TABLE_NAME, ORDINAL_POSITION;
-- 期望：0 行 code / target_code；班子域连 gh 都没有

SELECT COLUMN_NAME, COUNT(*) AS hit
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME LIKE 'poll\_%' ESCAPE '\\'
  AND COLUMN_NAME IN ('code','target_code','dept_id','szdwdm','dwbm')
GROUP BY COLUMN_NAME;
-- 期望：Empty set

-- A2 业务表不能有物理外键（Quartz 的 15 个不算）
SELECT TABLE_NAME, CONSTRAINT_NAME, REFERENCED_TABLE_NAME
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE()
  AND REFERENCED_TABLE_NAME IS NOT NULL
  AND TABLE_NAME NOT LIKE 'qrtz\_%' ESCAPE '\\';
-- 期望：Empty set

-- A3 索引清单：只应有 uk_ / idx_，且没有 (task_id,user_id) 这类重复前缀索引
SELECT TABLE_NAME, INDEX_NAME, GROUP_CONCAT(COLUMN_NAME ORDER BY SEQ_IN_INDEX) AS cols, NON_UNIQUE
FROM information_schema.STATISTICS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('poll_user','poll_batch','poll_task','poll_weight_rule',
                     'poll_bz_target','poll_bz_detail','poll_bz_result','poll_bz_score_snapshot','poll_bz_item_snapshot',
                     'poll_gb_target','poll_gb_detail','poll_gb_result','poll_gb_score_snapshot','poll_gb_item_snapshot',
                     'sys_user_sync')
GROUP BY TABLE_NAME, INDEX_NAME, NON_UNIQUE
ORDER BY TABLE_NAME, INDEX_NAME;

-- A4 字符集与排序规则：全库应只有 utf8mb4_general_ci（ticket_code 列级 bin 除外）
SELECT TABLE_NAME, TABLE_COLLATION
FROM information_schema.TABLES
WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME LIKE 'poll\_%' ESCAPE '\\'
ORDER BY TABLE_NAME;

SELECT TABLE_NAME, COLUMN_NAME, COLLATION_NAME
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME LIKE 'poll\_%' ESCAPE '\\'
  AND COLLATION_NAME IS NOT NULL AND COLLATION_NAME <> 'utf8mb4_general_ci';
-- 期望：只有 2 行 ticket_code（bz/gb 各一，charset utf8mb4, collation utf8mb4_bin）

-- A5 主键类型：新表全部 bigint 自增
SELECT TABLE_NAME, COLUMN_NAME, COLUMN_TYPE, EXTRA
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('poll_bz_target','poll_bz_detail','poll_bz_result','poll_bz_score_snapshot','poll_bz_item_snapshot',
                     'poll_gb_target','poll_gb_detail','poll_gb_result','poll_gb_score_snapshot','poll_gb_item_snapshot',
                     'poll_user','poll_weight_rule','sys_user_sync')
  AND COLUMN_NAME = 'id'
ORDER BY TABLE_NAME;
-- 期望：全部 bigint + auto_increment（sys_user 不在内）

-- A6 必备字段：可变表必须有 create_time / update_time；只增不改的表只有 create_time
SELECT TABLE_NAME,
       MAX(CASE WHEN COLUMN_NAME = 'create_time' THEN 1 ELSE 0 END) AS has_create,
       MAX(CASE WHEN COLUMN_NAME = 'update_time' THEN 1 ELSE 0 END) AS has_update
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('poll_batch','poll_user','poll_weight_rule','poll_task',
                     'poll_bz_target','poll_bz_detail','poll_bz_result','poll_bz_score_snapshot','poll_bz_item_snapshot',
                     'poll_gb_target','poll_gb_detail','poll_gb_result','poll_gb_score_snapshot','poll_gb_item_snapshot',
                     'sys_user_sync')
GROUP BY TABLE_NAME
ORDER BY TABLE_NAME;
-- 期望：result / snapshot / sys_user_sync 的 has_update = 0，其余 = 1

-- A7 匿名不变式：两张 result 表不得有 user_id / gh 列
SELECT TABLE_NAME, COLUMN_NAME
FROM information_schema.COLUMNS
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME IN ('poll_bz_result','poll_gb_result')
  AND COLUMN_NAME IN ('user_id','gh','user_name','ticket_user');
-- 期望：Empty set

-- A8 约束数量：PRIMARY 14 / UNIQUE 14 / CHECK 19（老表还在时先排除三张待下线表）
SELECT CONSTRAINT_TYPE, COUNT(*) AS cnt
FROM information_schema.TABLE_CONSTRAINTS
WHERE CONSTRAINT_SCHEMA = DATABASE()
  AND TABLE_NAME LIKE 'poll\_%' ESCAPE '\\'
  AND TABLE_NAME NOT IN ('poll_target','poll_task_detail','poll_result')
GROUP BY CONSTRAINT_TYPE
ORDER BY CONSTRAINT_TYPE;

-- A9 唯一键清单：重点确认 uk_batch_mc（班子）和 uk_batch_gh（干部/名册）
SELECT TABLE_NAME, CONSTRAINT_NAME, GROUP_CONCAT(COLUMN_NAME ORDER BY ORDINAL_POSITION) AS cols
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = DATABASE()
  AND TABLE_NAME LIKE 'poll\_%' ESCAPE '\\'
  AND TABLE_NAME NOT IN ('poll_target','poll_task_detail','poll_result')
  AND CONSTRAINT_NAME LIKE 'uk\_%' ESCAPE '\\'
GROUP BY TABLE_NAME, CONSTRAINT_NAME
ORDER BY TABLE_NAME, CONSTRAINT_NAME;


-- -----------------------------------------------------------------------------
-- B. 新表自检
-- -----------------------------------------------------------------------------

-- B1 对象规模：bz 45 / gb 177（含修复补回的 20010010），合计 222
SELECT 'bz_target' AS item, COUNT(*) AS cnt, COUNT(DISTINCT batch_id) AS batches FROM poll_bz_target
UNION ALL SELECT 'gb_target', COUNT(*), COUNT(DISTINCT batch_id) FROM poll_gb_target;

-- B2 待办与结果规模（当前：49440 / 29652）
SELECT 'bz_detail' AS item, COUNT(*) AS cnt FROM poll_bz_detail
UNION ALL SELECT 'gb_detail', COUNT(*) FROM poll_gb_detail
UNION ALL SELECT 'bz_result', COUNT(*) FROM poll_bz_result
UNION ALL SELECT 'gb_result', COUNT(*) FROM poll_gb_result;

-- B3 悬空外键（都应 0 行）：明细/结果指向不存在的对象或人
SELECT d.task_id, COUNT(*) AS orphan_user
FROM poll_bz_detail d LEFT JOIN poll_user u ON u.id = d.user_id
WHERE u.id IS NULL GROUP BY d.task_id;
SELECT d.task_id, COUNT(*) AS orphan_target
FROM poll_bz_detail d LEFT JOIN poll_bz_target t ON t.id = d.target_id
WHERE t.id IS NULL GROUP BY d.task_id;
SELECT d.task_id, COUNT(*) AS orphan_user
FROM poll_gb_detail d LEFT JOIN poll_user u ON u.id = d.user_id
WHERE u.id IS NULL GROUP BY d.task_id;
SELECT d.task_id, COUNT(*) AS orphan_target
FROM poll_gb_detail d LEFT JOIN poll_gb_target t ON t.id = d.target_id
WHERE t.id IS NULL GROUP BY d.task_id;
SELECT r.task_id, COUNT(*) AS orphan_target
FROM poll_bz_result r LEFT JOIN poll_bz_target t ON t.id = r.target_id
WHERE t.id IS NULL GROUP BY r.task_id;
SELECT r.task_id, COUNT(*) AS orphan_target
FROM poll_gb_result r LEFT JOIN poll_gb_target t ON t.id = r.target_id
WHERE t.id IS NULL GROUP BY r.task_id;

-- B4 跨届串行（都应 0 行）：明细里的参评人必须属于该任务所属的届
SELECT d.task_id, COUNT(*) AS cross_batch
FROM poll_bz_detail d
JOIN poll_task tk ON tk.id = d.task_id
JOIN poll_user u  ON u.id = d.user_id
WHERE u.batch_id <> tk.batch_id GROUP BY d.task_id;

SELECT d.task_id, COUNT(*) AS cross_batch
FROM poll_gb_detail d
JOIN poll_task tk ON tk.id = d.task_id
JOIN poll_user u  ON u.id = d.user_id
WHERE u.batch_id <> tk.batch_id GROUP BY d.task_id;

-- B4b 对象也必须属于同一个届：单列外键只能保证「行存在」，不能保证「同届/同域」
SELECT d.task_id, COUNT(*) AS cross_batch_target
FROM poll_bz_detail d
JOIN poll_task tk ON tk.id = d.task_id
JOIN poll_bz_target t ON t.id = d.target_id
WHERE t.batch_id <> tk.batch_id GROUP BY d.task_id;

SELECT d.task_id, COUNT(*) AS cross_batch_target
FROM poll_gb_detail d
JOIN poll_task tk ON tk.id = d.task_id
JOIN poll_gb_target t ON t.id = d.target_id
WHERE t.batch_id <> tk.batch_id GROUP BY d.task_id;

SELECT r.task_id, COUNT(*) AS result_cross_batch
FROM poll_bz_result r
JOIN poll_task tk ON tk.id = r.task_id
JOIN poll_bz_target t ON t.id = r.target_id
WHERE t.batch_id <> tk.batch_id GROUP BY r.task_id;

SELECT r.task_id, COUNT(*) AS result_cross_batch
FROM poll_gb_result r
JOIN poll_task tk ON tk.id = r.task_id
JOIN poll_gb_target t ON t.id = r.target_id
WHERE t.batch_id <> tk.batch_id GROUP BY r.task_id;

-- B5 分数边界与票根：overall_score 应在 0.2~1.0；ticket_code 长度 18~32（新票 32）
SELECT 'bz' AS t, MIN(overall_score), MAX(overall_score), MIN(LENGTH(ticket_code)), MAX(LENGTH(ticket_code)),
       COUNT(DISTINCT ticket_code), COUNT(*)
FROM poll_bz_result
UNION ALL
SELECT 'gb', MIN(overall_score), MAX(overall_score), MIN(LENGTH(ticket_code)), MAX(LENGTH(ticket_code)),
       COUNT(DISTINCT ticket_code), COUNT(*)
FROM poll_gb_result;

-- B6 票数与身份分布（只做分布体检，不设固定期望值；票数受谁交了票影响）
SELECT 'bz' AS t, identity_type, COUNT(*) AS cnt FROM poll_bz_result GROUP BY identity_type
UNION ALL
SELECT 'gb', identity_type, COUNT(*) FROM poll_gb_result GROUP BY identity_type;

SELECT 'bz' AS t, current_identity, COUNT(*) AS cnt FROM poll_user WHERE status = 0 GROUP BY current_identity
UNION ALL
SELECT 'gb', current_identity, COUNT(*) FROM poll_user WHERE status = 0 GROUP BY current_identity;
-- 说明：名册 1516 人 = BEN 1331 / MID 177 / LEADER 8（其中 1 名领导停用）；两套任务共用同一份名册

-- B7 应评/已交/结果三方对账（submitted 必须 = result_cnt）
SELECT tk.id AS task_id, tk.target_type,
       CASE tk.target_type WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_detail WHERE task_id = tk.id AND status = 1)
                           ELSE (SELECT COUNT(*) FROM poll_gb_detail WHERE task_id = tk.id AND status = 1) END AS submitted,
       CASE tk.target_type WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_result WHERE task_id = tk.id)
                           ELSE (SELECT COUNT(*) FROM poll_gb_result WHERE task_id = tk.id) END AS result_cnt
FROM poll_task tk ORDER BY tk.id;

-- B8 归档表应为空（归档功能还没跑过），跑过则检查每任务对象覆盖数
SELECT 'bz_score' AS t, COUNT(*) AS cnt FROM poll_bz_score_snapshot
UNION ALL SELECT 'bz_item', COUNT(*) FROM poll_bz_item_snapshot
UNION ALL SELECT 'gb_score', COUNT(*) FROM poll_gb_score_snapshot
UNION ALL SELECT 'gb_item', COUNT(*) FROM poll_gb_item_snapshot;


-- -----------------------------------------------------------------------------
-- C. 老新对比（老表改名/删除前跑；全部应一致）
-- -----------------------------------------------------------------------------

-- C1 每任务行数
SELECT tk.id AS task_id,
       (SELECT COUNT(*) FROM poll_task_detail d WHERE d.task_id = tk.id) AS old_detail,
       CASE tk.target_type WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_detail WHERE task_id = tk.id)
                           ELSE (SELECT COUNT(*) FROM poll_gb_detail WHERE task_id = tk.id) END AS new_detail,
       (SELECT COUNT(*) FROM poll_result r WHERE r.task_id = tk.id) AS old_result,
       CASE tk.target_type WHEN 1 THEN (SELECT COUNT(*) FROM poll_bz_result WHERE task_id = tk.id)
                           ELSE (SELECT COUNT(*) FROM poll_gb_result WHERE task_id = tk.id) END AS new_result
FROM poll_task tk ORDER BY tk.id;

-- C2 每任务总分（decimal 求和，注意两边都是 decimal(3,1)）
SELECT tk.id AS task_id,
       (SELECT COALESCE(SUM(r.overall_score),0) FROM poll_result r WHERE r.task_id = tk.id) AS old_sum,
       CASE tk.target_type WHEN 1 THEN (SELECT COALESCE(SUM(overall_score),0) FROM poll_bz_result WHERE task_id = tk.id)
                           ELSE (SELECT COALESCE(SUM(overall_score),0) FROM poll_gb_result WHERE task_id = tk.id) END AS new_sum
FROM poll_task tk ORDER BY tk.id;

-- C3 抽样：班子「党委办公室」这一届的票数，老新应一致
SELECT 'old' AS src, COUNT(*) AS cnt, COALESCE(SUM(r.overall_score),0) AS s
FROM poll_result r
JOIN poll_task tk ON tk.id = r.task_id AND tk.target_type = 1
JOIN poll_target t ON t.batch_id = tk.batch_id AND t.id = r.target_id
WHERE t.mc = '党委办公室中层领导班子'
UNION ALL
SELECT 'new', COUNT(*), COALESCE(SUM(r.overall_score),0)
FROM poll_bz_result r
JOIN poll_task tk ON tk.id = r.task_id AND tk.target_type = 1
JOIN poll_bz_target t ON t.id = r.target_id
WHERE t.mc = '党委办公室中层领导班子';

-- C4 抽样：某干部的票数（换成你熟悉的工号）
SELECT 'old' AS src, COUNT(*) AS cnt, COALESCE(SUM(r.overall_score),0) AS s
FROM poll_result r
JOIN poll_task tk ON tk.id = r.task_id AND tk.target_type = 2
WHERE r.target_id = '20010009'
UNION ALL
SELECT 'new', COUNT(*), COALESCE(SUM(r.overall_score),0)
FROM poll_gb_result r
JOIN poll_task tk ON tk.id = r.task_id AND tk.target_type = 2
JOIN poll_gb_target t ON t.id = r.target_id
WHERE t.gh = '20010009';

-- C5 每条明细都能对回老行（按 task + 工号 + 对象名称），应为 0 行差异
SELECT COUNT(*) AS diff
FROM (
  SELECT d.task_id, u.gh, t.mc
  FROM poll_bz_detail d
  JOIN poll_user u ON u.id = d.user_id
  JOIN poll_bz_target t ON t.id = d.target_id
) n
LEFT JOIN (
  SELECT d.task_id, d.user_id AS gh, t.mc
  FROM poll_task_detail d
  JOIN poll_task tk ON tk.id = d.task_id AND tk.target_type = 1
  JOIN poll_target t ON t.batch_id = tk.batch_id AND t.id = d.target_id
) o ON o.task_id = n.task_id AND o.gh = n.gh AND o.mc = n.mc
WHERE o.task_id IS NULL;
