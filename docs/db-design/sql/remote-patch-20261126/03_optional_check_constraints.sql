-- =============================================================================
-- 远程 pollcz 补丁 · 03（可选）CHECK 约束 + NOT NULL 收紧
-- =============================================================================
-- 仅在 00_precheck.sql 显示「CHECK 约束 = 19（未跑 05）」时执行；已是 28 则跳过。
-- 注意：本脚本只能执行一次（ALTER 不幂等，重复执行会报错）。
-- 执行前：确认 00 预检的「表检查」全 PASS、数据量符合预期。
-- 执行后：CHECK 应由 19 变 28；再跑一次 00_precheck 复核。
-- =============================================================================
-- =============================================================================
-- pollcz 部署 05（可选）· 审查修复：P0 + P1 + 注释
-- =============================================================================
-- 依据：db-design\DB-REVIEW-2026-11-25.md §5.1 / §5.2
-- 用法：在 01 + 02 执行完之后、`03_verify.sql` 之前或之后执行均可（表为空时最安全）。
-- 已验证：本机 pollcz_fix 实跑通过；CHECK 由 19 变 28；
--         5 个非法写入（身份/分数/状态/提交时间/票数合计）全部被拒，4 个合法写入通过。
-- 注意：
--   1. 执行后 03_verify.sql 第 05 项「CHECK 约束 = 19」应改为 28，否则会显示 FAIL。
--   2. 若库里已有数据，先确认无 NULL create_time / status、无非法身份，再执行 NOT NULL 与 CHECK。
--   3. 本文件不改 02 脚本；下次重建仍会回到 19 个 CHECK，直到 ddl 脚本同步修改。
-- =============================================================================

SET NAMES utf8mb4;
use `pollcz`;

-- ---------- P0：文档一致性 ----------

-- 1) 干部工号长度与 poll_user.gh、sys_user.user_name 对齐（文档要求 64）
ALTER TABLE `poll_gb_target`
  MODIFY COLUMN `gh` varchar(64) COLLATE utf8mb4_general_ci NOT NULL
  COMMENT '工号（同届唯一，跨届可重复）';

-- 2) 去掉会“串届”的默认值（漏传 batch_id 时不应静默落到第 1 届）
ALTER TABLE `poll_user` ALTER COLUMN `batch_id` DROP DEFAULT;
ALTER TABLE `poll_task` ALTER COLUMN `batch_id` DROP DEFAULT;

-- 3) 创建时间收紧为 NOT NULL（文档 §5.1/§5.2/§5.4 均要求 N）
ALTER TABLE `poll_batch` MODIFY COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间';
ALTER TABLE `poll_user`  MODIFY COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间';
ALTER TABLE `poll_task`  MODIFY COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间';

-- ---------- P1：数据质量 ----------

-- 4) 状态可空会让 CHECK 对 NULL 放行，先收紧 NOT NULL
ALTER TABLE `poll_user` MODIFY COLUMN `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0-正常, 1-停用';
ALTER TABLE `poll_task` MODIFY COLUMN `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0-进行中, 1-已结束';

-- 5) 身份值域（否则非法身份会静默进入三个来源分桶）
ALTER TABLE `poll_user`      ADD CONSTRAINT `ck_user_identity`      CHECK (`current_identity` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_bz_detail` ADD CONSTRAINT `ck_bz_detail_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_gb_detail` ADD CONSTRAINT `ck_gb_detail_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_bz_result` ADD CONSTRAINT `ck_bz_result_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_gb_result` ADD CONSTRAINT `ck_gb_result_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));

-- 6) 分数只允许业务等次折算值（DROP 与 ADD 分开写，避免同名约束冲突）
ALTER TABLE `poll_bz_result` DROP CHECK `ck_bz_result_score`;
ALTER TABLE `poll_bz_result` ADD CONSTRAINT `ck_bz_result_score`
  CHECK (`overall_score` IN (0.2,0.4,0.6,0.8,1.0));
ALTER TABLE `poll_gb_result` DROP CHECK `ck_gb_result_score`;
ALTER TABLE `poll_gb_result` ADD CONSTRAINT `ck_gb_result_score`
  CHECK (`overall_score` IN (0.2,0.4,0.6,0.8,1.0));

-- 7) 提交状态与时间双向一致
ALTER TABLE `poll_bz_detail` DROP CHECK `ck_bz_detail_submit`;
ALTER TABLE `poll_bz_detail` ADD CONSTRAINT `ck_bz_detail_submit`
  CHECK ((`status` = 1 AND `submit_time` IS NOT NULL) OR (`status` = 0 AND `submit_time` IS NULL));
ALTER TABLE `poll_gb_detail` DROP CHECK `ck_gb_detail_submit`;
ALTER TABLE `poll_gb_detail` ADD CONSTRAINT `ck_gb_detail_submit`
  CHECK ((`status` = 1 AND `submit_time` IS NOT NULL) OR (`status` = 0 AND `submit_time` IS NULL));

-- 8) 票数合计
ALTER TABLE `poll_bz_score_snapshot` ADD CONSTRAINT `ck_bz_votes_sum`
  CHECK (`votes` = `ben_votes` + `mid_votes` + `leader_votes`);
ALTER TABLE `poll_gb_score_snapshot` ADD CONSTRAINT `ck_gb_votes_sum`
  CHECK (`votes` = `ben_votes` + `mid_votes` + `leader_votes`);

-- 9) 审计表值域
ALTER TABLE `sys_user_sync` ADD CONSTRAINT `ck_sync_action` CHECK (`action` IN ('CREATE','UPDATE'));
ALTER TABLE `sys_user_sync` ADD CONSTRAINT `ck_sync_source` CHECK (`source` IN ('CAS','JOB'));

-- ---------- 注释补齐（P2，一并做掉） ----------

ALTER TABLE `poll_batch`
  MODIFY COLUMN `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  MODIFY COLUMN `batch_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '届名称（全局唯一）',
  MODIFY COLUMN `batch_year` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '年份标签，如 2024',
  MODIFY COLUMN `status` tinyint NOT NULL DEFAULT 0 COMMENT '0 进行中 / 1 已结束';

ALTER TABLE `poll_task`
  MODIFY COLUMN `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  MODIFY COLUMN `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id',
  MODIFY COLUMN `weight_json` text COLLATE utf8mb4_general_ci COMMENT '下发时冻结的权重快照';

ALTER TABLE `poll_user`
  MODIFY COLUMN `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id';

ALTER TABLE `poll_user` COMMENT = '评议人名册（按届存）';

-- ---------- 自检：应为 28 个 CHECK、0 个缺失注释 ----------
select constraint_type, count(*) as n
from information_schema.table_constraints
where constraint_schema = database() group by 1;

select count(*) as columns_missing_comment
from information_schema.columns
where table_schema = database() and table_name like 'poll\_%' and column_comment = '';
