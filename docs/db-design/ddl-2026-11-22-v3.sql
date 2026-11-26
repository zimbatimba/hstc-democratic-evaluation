-- =============================================================================
-- oripoll2 · 数据库 DDL v3
-- 版本：2026-11-22 v3.1（v3 + 评审增补：唯一键、关联索引、CHECK、账号长度）
-- v3.1 增补：
--   + poll_bz_target.uk_batch_mc            同届班子不重名，导入可幂等
--   + poll_*_detail.idx_task_target         对象维度进度/巡检
--   + 各表 CHECK                            状态/类型/分数/序号值域
--   + gh / user_name 统一 varchar(64)       与 sys_user.user_name 对齐
-- 基线：v2 拆表设计 + 本轮 5 个决策
--   D1 子表统一存 bigint 自增 id（target_id / user_id），不再传业务码
--   D2 删除「单位编码」：班子没有码，班子域不再有 code / target_code
--   D3 保留既有字段名 mc / szdw / zw / xm，不借机改英文
--   D4 新表全套规范 + 现有 4 张共用表补齐
--   D5 本轮只出设计，不对实库执行
-- 规约：阿里《Java 开发手册》MySQL 规约（下称「规约」）
--   主键 bigint 自增；业务唯一 uk_；普通索引 idx_；不建物理外键；
--   必备 create_time / update_time（只增不改的表除外，见 §五.2）；
--   分数用 decimal；字符集 utf8mb4 / utf8mb4_general_ci（与实库 38 张表一致）
-- 执行顺序：本文件 → migrate-2026-11-22-v3.sql → check-2026-11-22-v3.sql
-- =============================================================================


-- -----------------------------------------------------------------------------
-- 〇、执行前提（先读，别直接 source）
-- -----------------------------------------------------------------------------
-- 1. 先备份：见 migrate 文件头的 mysqldump 命令；备份没成功不要往下走。
-- 2. 本文件只改结构、不搬数据；数据迁移与老表下线在 migrate 文件里。
-- 3. 建议先在备份库/从库跑一遍，再对实库执行。
-- 4. ALTER poll_user 主键重构不可逆，回滚段见 §六。
-- 5. 表名、字段名、索引名全部小写；索引前缀 uk_ / idx_，主键固定 PRIMARY。


-- -----------------------------------------------------------------------------
-- 一、共用表补齐（4 张，全部 ALTER，不新建）
-- -----------------------------------------------------------------------------

-- 1.1 届次：补 update_time（status 会变：0 进行中 → 1 已结束）
ALTER TABLE `poll_batch`
  ADD COLUMN `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间' AFTER `create_time`,
  ADD CONSTRAINT `ck_batch_status` CHECK (`status` IN (0,1));

-- 1.2 名册：主键从 (id, batch_id) 换成单一 id；工号独立成 gh 列
--     旧：id varchar(50) = 工号，复合主键 (id, batch_id)
--     新：id bigint 自增，uk_batch_gh (batch_id, gh) 保证同届工号唯一
--     这样 poll_bz_detail.user_id / poll_gb_detail.user_id 才能是单列 bigint
ALTER TABLE `poll_user`
  CHANGE COLUMN `id` `gh` varchar(64) COLLATE utf8mb4_general_ci NOT NULL
      COMMENT '工号（= sys_user.user_name，跨届可重复）',
  ADD COLUMN `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键' FIRST,
  DROP PRIMARY KEY,
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_batch_gh` (`batch_id`, `gh`),
  ADD KEY `idx_gh` (`gh`) COMMENT '跨届按工号查人',
  ADD COLUMN `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间' AFTER `create_time`,
  DROP INDEX `idx_batch_identity`,
  ADD CONSTRAINT `ck_user_status` CHECK (`status` IN (0,1));

-- 说明：idx_batch_identity (batch_id, current_identity) 没有任何查询依赖
--       （下发矩阵按 batch 全表扫，身份在 where 里现算），删掉；
--       idx_batch_szdw (batch_id, szdw) 保留，按单位取名册在用。

-- 1.3 权重规则：id 从 int 统一成 bigint；补必备三字段里的两个时间
ALTER TABLE `poll_weight_rule`
  MODIFY COLUMN `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  ADD COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
      COMMENT '创建时间' AFTER `weight`,
  ADD COLUMN `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间' AFTER `create_time`,
  ADD CONSTRAINT `ck_weight_range` CHECK (`weight` > 0 AND `weight` <= 1);

-- 1.4 测评任务：补归档元数据 + update_time
--     归档两列只放任务上，班子/干部两套共用一份（见 DESIGN §5.6）
ALTER TABLE `poll_task`
  DROP INDEX `idx_batch`,
  ADD COLUMN `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP
      ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间' AFTER `create_by`,
  ADD COLUMN `archive_time` datetime DEFAULT NULL
      COMMENT '成绩归档时间（任务结束时写入）' AFTER `weight_json`,
  ADD COLUMN `archive_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT ''
      COMMENT '归档操作人' AFTER `archive_time`,
  ADD CONSTRAINT `ck_task_type` CHECK (`target_type` IN (1,2)),
  ADD CONSTRAINT `ck_task_status` CHECK (`status` IN (0,1));
-- idx_batch (batch_id) 与 uk_batch_type (batch_id, target_type) 前缀重复，删掉。


-- -----------------------------------------------------------------------------
-- 二、班子域（5 张，全新建）
--     班子没有工号，也没有单位编码：唯一身份就是本表的自增 id，每届新生成
--     单位只以 szdw 文本快照存在，派发/统计按 (batch_id, szdw) 匹配
-- -----------------------------------------------------------------------------

CREATE TABLE `poll_bz_target` (
  `id`          bigint      NOT NULL AUTO_INCREMENT COMMENT '主键',
  `batch_id`    bigint      NOT NULL COMMENT '所属届 → poll_batch.id',
  `dept_type`   tinyint     NOT NULL COMMENT '单位类型 1-教学科研 2-党政教辅',
  `mc`          varchar(200) COLLATE utf8mb4_general_ci NOT NULL COMMENT '班子名称（当届文本快照）',
  `szdw`        varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位名称（当届文本快照，无编码）',
  `sort`        int         NOT NULL DEFAULT '0' COMMENT '展示顺序',
  `status`      tinyint     NOT NULL DEFAULT '0' COMMENT '状态 0-启用 1-停用',
  `create_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_mc` (`batch_id`, `mc`),
  KEY `idx_batch_szdw` (`batch_id`, `szdw`),
  CONSTRAINT `ck_bz_target_dept` CHECK (`dept_type` IN (1,2)),
  CONSTRAINT `ck_bz_target_status` CHECK (`status` IN (0,1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评对象（按届存）';

CREATE TABLE `poll_bz_detail` (
  `id`            bigint      NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`       bigint      NOT NULL COMMENT '任务 → poll_task.id（target_type=1）',
  `user_id`       bigint      NOT NULL COMMENT '参评人 → poll_user.id',
  `target_id`     bigint      NOT NULL COMMENT '对象 → poll_bz_target.id',
  `identity_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评身份快照 BEN/MID/LEADER',
  `status`        tinyint     NOT NULL DEFAULT '0' COMMENT '状态 0-未交 1-已交',
  `submit_time`   datetime    DEFAULT NULL COMMENT '提交时间',
  `create_time`   datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下发时间',
  `update_time`   datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`, `user_id`, `target_id`),
  KEY `idx_task_status` (`task_id`, `status`),
  KEY `idx_user_status` (`user_id`, `status`),
  KEY `idx_task_target` (`task_id`, `target_id`),
  CONSTRAINT `ck_bz_detail_status` CHECK (`status` IN (0,1)),
  CONSTRAINT `ck_bz_detail_submit` CHECK (`status` = 0 OR `submit_time` IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评待办';

CREATE TABLE `poll_bz_result` (
  `id`             bigint       NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`        bigint       NOT NULL COMMENT '任务 → poll_task.id',
  `target_id`      bigint       NOT NULL COMMENT '对象 → poll_bz_target.id',
  `identity_type`  varchar(20)  COLLATE utf8mb4_general_ci NOT NULL COMMENT '主体快照 BEN/MID/LEADER（只到身份不到人）',
  `ticket_code`    varchar(32)  COLLATE utf8mb4_bin NOT NULL COMMENT '匿名票据码（历史 18~32 位，新票 32 位）',
  `overall_score`  decimal(3,1) NOT NULL COMMENT '总体评价折算分',
  `sub_items_json` text         COLLATE utf8mb4_general_ci COMMENT '分项选择 JSON',
  `create_time`    date         NOT NULL COMMENT '提交日期（只到天，防与明细配对）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`, `target_id`),
  CONSTRAINT `ck_bz_result_score` CHECK (`overall_score` BETWEEN 0 AND 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评结果（匿名、只增不改）';

CREATE TABLE `poll_bz_score_snapshot` (
  `id`           bigint       NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`      bigint       NOT NULL COMMENT '任务 → poll_task.id',
  `target_id`    bigint       NOT NULL COMMENT '对象 → poll_bz_target.id',
  `dept_type`    tinyint      NOT NULL COMMENT '算分时的单位类型（复核权重口径）',
  `votes`        int          NOT NULL DEFAULT '0' COMMENT '总票数',
  `ben_votes`    int          NOT NULL DEFAULT '0' COMMENT '本单位票数',
  `mid_votes`    int          NOT NULL DEFAULT '0' COMMENT '中层票数',
  `leader_votes` int          NOT NULL DEFAULT '0' COMMENT '校领导票数',
  `ben_avg`      decimal(4,2) DEFAULT NULL COMMENT '本单位均分',
  `mid_avg`      decimal(4,2) DEFAULT NULL COMMENT '中层均分',
  `leader_avg`   decimal(4,2) DEFAULT NULL COMMENT '校领导均分',
  `total_score`  decimal(4,2) NOT NULL DEFAULT '0.00' COMMENT '加权总分',
  `create_time`  datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target` (`task_id`, `target_id`),
  CONSTRAINT `ck_bz_score_total` CHECK (`total_score` BETWEEN 0 AND 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子成绩归档快照（只增不改）';

CREATE TABLE `poll_bz_item_snapshot` (
  `id`          bigint   NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`     bigint   NOT NULL COMMENT '任务 → poll_task.id',
  `target_id`   bigint   NOT NULL COMMENT '对象 → poll_bz_target.id',
  `item_no`     tinyint  NOT NULL COMMENT '评价项序号 1~10（文案见 PollConstants）',
  `a_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'A 好',
  `b_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'B 较好',
  `c_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'C 一般',
  `d_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'D 较差',
  `e_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'E 差',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target_item` (`task_id`, `target_id`, `item_no`),
  CONSTRAINT `ck_bz_item_no` CHECK (`item_no` BETWEEN 1 AND 10)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子分项得票归档快照（只增不改）';


-- -----------------------------------------------------------------------------
-- 三、干部域（5 张，全新建）
--     与班子同构，差异只有两个：
--       1) 多 gh（工号，业务唯一列，跨届识别用，不参与子表关联）
--       2) 多 zw（现任职务）
-- -----------------------------------------------------------------------------

CREATE TABLE `poll_gb_target` (
  `id`          bigint      NOT NULL AUTO_INCREMENT COMMENT '主键',
  `batch_id`    bigint      NOT NULL COMMENT '所属届 → poll_batch.id',
  `gh`          varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '工号（同届唯一，跨届可重复）',
  `dept_type`   tinyint     NOT NULL COMMENT '单位类型 1-教学科研 2-党政教辅',
  `mc`          varchar(200) COLLATE utf8mb4_general_ci NOT NULL COMMENT '姓名（当届文本快照）',
  `szdw`        varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位名称（当届文本快照，无编码）',
  `zw`          varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '现任职务',
  `sort`        int         NOT NULL DEFAULT '0' COMMENT '展示顺序',
  `status`      tinyint     NOT NULL DEFAULT '0' COMMENT '状态 0-启用 1-停用',
  `create_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_gh` (`batch_id`, `gh`),
  KEY `idx_gh` (`gh`) COMMENT '跨届按工号查人',
  KEY `idx_batch_szdw` (`batch_id`, `szdw`),
  CONSTRAINT `ck_gb_target_dept` CHECK (`dept_type` IN (1,2)),
  CONSTRAINT `ck_gb_target_status` CHECK (`status` IN (0,1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评对象（按届存）';

CREATE TABLE `poll_gb_detail` (
  `id`            bigint      NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`       bigint      NOT NULL COMMENT '任务 → poll_task.id（target_type=2）',
  `user_id`       bigint      NOT NULL COMMENT '参评人 → poll_user.id',
  `target_id`     bigint      NOT NULL COMMENT '对象 → poll_gb_target.id',
  `identity_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评身份快照 BEN/MID/LEADER',
  `status`        tinyint     NOT NULL DEFAULT '0' COMMENT '状态 0-未交 1-已交',
  `submit_time`   datetime    DEFAULT NULL COMMENT '提交时间',
  `create_time`   datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下发时间',
  `update_time`   datetime    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`, `user_id`, `target_id`),
  KEY `idx_task_status` (`task_id`, `status`),
  KEY `idx_user_status` (`user_id`, `status`),
  KEY `idx_task_target` (`task_id`, `target_id`),
  CONSTRAINT `ck_gb_detail_status` CHECK (`status` IN (0,1)),
  CONSTRAINT `ck_gb_detail_submit` CHECK (`status` = 0 OR `submit_time` IS NOT NULL)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评待办';

CREATE TABLE `poll_gb_result` (
  `id`             bigint       NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`        bigint       NOT NULL COMMENT '任务 → poll_task.id',
  `target_id`      bigint       NOT NULL COMMENT '对象 → poll_gb_target.id',
  `identity_type`  varchar(20)  COLLATE utf8mb4_general_ci NOT NULL COMMENT '主体快照 BEN/MID/LEADER（只到身份不到人）',
  `ticket_code`    varchar(32)  COLLATE utf8mb4_bin NOT NULL COMMENT '匿名票据码（历史 18~32 位，新票 32 位）',
  `overall_score`  decimal(3,1) NOT NULL COMMENT '总体评价折算分',
  `sub_items_json` text         COLLATE utf8mb4_general_ci COMMENT '分项选择 JSON',
  `create_time`    date         NOT NULL COMMENT '提交日期（只到天，防与明细配对）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`, `target_id`),
  CONSTRAINT `ck_gb_result_score` CHECK (`overall_score` BETWEEN 0 AND 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评结果（匿名、只增不改）';

CREATE TABLE `poll_gb_score_snapshot` (
  `id`           bigint       NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`      bigint       NOT NULL COMMENT '任务 → poll_task.id',
  `target_id`    bigint       NOT NULL COMMENT '对象 → poll_gb_target.id',
  `dept_type`    tinyint      NOT NULL COMMENT '算分时的单位类型（复核权重口径）',
  `votes`        int          NOT NULL DEFAULT '0' COMMENT '总票数',
  `ben_votes`    int          NOT NULL DEFAULT '0' COMMENT '本单位票数',
  `mid_votes`    int          NOT NULL DEFAULT '0' COMMENT '中层票数',
  `leader_votes` int          NOT NULL DEFAULT '0' COMMENT '校领导票数',
  `ben_avg`      decimal(4,2) DEFAULT NULL COMMENT '本单位均分',
  `mid_avg`      decimal(4,2) DEFAULT NULL COMMENT '中层均分',
  `leader_avg`   decimal(4,2) DEFAULT NULL COMMENT '校领导均分',
  `total_score`  decimal(4,2) NOT NULL DEFAULT '0.00' COMMENT '加权总分',
  `create_time`  datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target` (`task_id`, `target_id`),
  CONSTRAINT `ck_gb_score_total` CHECK (`total_score` BETWEEN 0 AND 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部成绩归档快照（只增不改）';

CREATE TABLE `poll_gb_item_snapshot` (
  `id`          bigint   NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id`     bigint   NOT NULL COMMENT '任务 → poll_task.id',
  `target_id`   bigint   NOT NULL COMMENT '对象 → poll_gb_target.id',
  `item_no`     tinyint  NOT NULL COMMENT '评价项序号 1~5',
  `a_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'A 好',
  `b_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'B 较好',
  `c_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'C 一般',
  `d_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'D 较差',
  `e_cnt`       int      NOT NULL DEFAULT '0' COMMENT 'E 差',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target_item` (`task_id`, `target_id`, `item_no`),
  CONSTRAINT `ck_gb_item_no` CHECK (`item_no` BETWEEN 1 AND 5)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部分项得票归档快照（只增不改）';


-- -----------------------------------------------------------------------------
-- 四、账号域（2 张，与拆表无关，但同一个库要一起建）
-- -----------------------------------------------------------------------------

-- 4.1 账号唯一索引：CAS 惰性建号与定时任务预建都是并发路径，唯一性必须落到库上
--     实库 2026-11-22 核对：sys_user 1519 行，user_name 0 重复
--     同时把 user_name 从 30 放到 64，与 poll_user.gh / poll_gb_target.gh 对齐
ALTER TABLE `sys_user`
  MODIFY COLUMN `user_name` varchar(64) COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户账号（工号，= poll_user.gh）',
  ADD UNIQUE KEY `uk_user_name` (`user_name`);

-- 4.2 账号同步留痕：只增不改的审计表，create_time 即同步时间
--     不建外键：账号被删/停用后留痕还要在
CREATE TABLE `sys_user_sync` (
  `id`          bigint       NOT NULL AUTO_INCREMENT COMMENT '主键',
  `user_name`   varchar(64)  COLLATE utf8mb4_general_ci NOT NULL COMMENT '账号/工号（不建外键，长度与 sys_user.user_name 对齐）',
  `action`      varchar(10)  COLLATE utf8mb4_general_ci NOT NULL COMMENT '动作 CREATE-建号 UPDATE-属性变更',
  `source`      varchar(20)  COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'CAS' COMMENT '来源 CAS-惰性登录 JOB-定时任务',
  `before_json` text         COLLATE utf8mb4_general_ci COMMENT '变更前（仅变更字段）',
  `after_json`  text         COLLATE utf8mb4_general_ci COMMENT '变更后（仅变更字段）',
  `message`     varchar(300) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注 / 失败原因',
  `create_time` datetime     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '同步时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_time` (`user_name`, `create_time`),
  KEY `idx_source_time` (`source`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='账号同步留痕（CAS 登录 / 定时任务写入）';


-- -----------------------------------------------------------------------------
-- 五、设计说明（为什么这么定，逐条对应决策）
-- -----------------------------------------------------------------------------
-- 5.1 子表只存 id，不存业务码
--     1) 班子没有单位编码，也没有工号：除了自增 id 没有任何稳定标识；
--        如果干部用 gh 关联，两套域就不同构，mapper/导出/统计要写两套。
--     2) 工号跨届重复（同一人每届一行对象），子表存 gh 时 join 仍要带
--        batch_id，并没有把复合键变成单键，省不掉任何东西。
--     3) 对象会改名、换单位、换职务；代理键不随业务变化。
--     4) 匿名：结果表只带 bigint 对象 id，不带任何业务码。
--
-- 5.2 哪些表没有 update_time（对「必备三字段」的显式豁免）
--     poll_bz_result / poll_gb_result / poll_bz_score_snapshot /
--     poll_gb_score_snapshot / poll_bz_item_snapshot / poll_gb_item_snapshot /
--     sys_user_sync 都是只增不改的表：要么是投票凭证，要么是归档快照，
--     要么是审计流水。给它们 update_time 等于承认「票/快照可以被改」，
--     与匿名和冻结的语义冲突。create_time 保留，作为写入/归档时间。
--
-- 5.3 ticket_code 用 varchar(32) + utf8mb4_bin
--     新票根是 UUID 去横线的 32 位，但历史票根长度 18~32 位不等
--     （实库核对 MIN=18 / MAX=32），不是定长，所以用 varchar 而不是 char；
--     令牌用二进制排序规则（区分大小写），避免 general_ci 把大小写当同一个值。
--     该列不参与任何 join，列级 collation 安全。
--
-- 5.4 create_time 只到天（result 表）
--     业务文档要求「结果时间只到天」，防止用提交时间与明细配对反推投票人。
--
-- 5.5 不建物理外键
--     规约强制：外键与级联交给应用层。实库业务表本来 0 个外键
--     （只有 Quartz 自带 15 个），保持一致。
--
-- 5.6 权重与归档
--     weight_json 在下发时冻结；archive_time/archive_by 在任务结束时写入，
--     两套域共用 poll_task 上这一份，快照表按 task_id 归属。
--
-- 5.7 班子跨届档案（已知缺口）
--     没有单位编码就没有稳定身份，班子只能按「届内 id」存在。
--     要恢复跨届能力，唯一干净的办法是加 poll_unit 字典（自建 id），
--     本轮不做，记为遗留项，见 DESIGN §8。
--
-- 5.8 索引取舍
--     一律由查询倒推，不为「可能有用」建索引：
--       poll_user      uk_batch_gh / idx_gh / idx_batch_szdw
--       poll_task      uk_batch_type（batch_id, target_type）
--       detail         uk_task_user_target / idx_task_status / idx_user_status / idx_task_target
--       result         uk_ticket_code / idx_task_target
--       snapshot       uk_task_target、uk_task_target_item
--     注意：uk_task_user_target 已覆盖 (task_id, user_id) 前缀，
--     不再单独建 idx_task_user；idx_batch_szdw 已覆盖 batch_id 前缀，
--     不再单独建 idx_batch。detail 加完是 5 个索引，正好在规约上限。
--
-- 5.9 v3.1 增补的约束
--     uk_batch_mc：同届班子不重名，导入可以按 (batch_id, mc) 幂等 upsert；
--       实库 45 行 0 重名，可以安全加。
--     idx_task_target：支撑「某对象还有谁没交 / 对象维度进度 / 孤儿巡检」。
--     CHECK：状态、类型、分数、序号的值域（MySQL 8.0.16+ 真生效）。
--       历史数据已验证满足：已交 29652 行都有 submit_time、分数 0.2~1.0。
--     gh / user_name 统一 64：关联字段长度对齐，CAS 账号超过 30 也不怕。
--     注意：CHECK 只约束新写入；改这些枚举值（比如加第三种身份）时要同步改约束。


-- -----------------------------------------------------------------------------
-- 六、回滚（按相反顺序执行；先确认新表没有业务数据）
-- -----------------------------------------------------------------------------
-- DROP TABLE IF EXISTS `sys_user_sync`;
-- ALTER TABLE `sys_user`
--   DROP INDEX `uk_user_name`,
--   MODIFY COLUMN `user_name` varchar(30) COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户账号';
-- DROP TABLE IF EXISTS `poll_gb_item_snapshot`, `poll_gb_score_snapshot`, `poll_gb_result`, `poll_gb_detail`, `poll_gb_target`;
-- DROP TABLE IF EXISTS `poll_bz_item_snapshot`, `poll_bz_score_snapshot`, `poll_bz_result`, `poll_bz_detail`, `poll_bz_target`;
-- ALTER TABLE `poll_task`
--   DROP CHECK `ck_task_type`, DROP CHECK `ck_task_status`,
--   ADD KEY `idx_batch` (`batch_id`),
--   DROP COLUMN `archive_by`, DROP COLUMN `archive_time`, DROP COLUMN `update_time`;
-- ALTER TABLE `poll_weight_rule`
--   DROP CHECK `ck_weight_range`,
--   DROP COLUMN `update_time`, DROP COLUMN `create_time`,
--   MODIFY COLUMN `id` int NOT NULL AUTO_INCREMENT COMMENT '主键';
-- ALTER TABLE `poll_user`
--   DROP CHECK `ck_user_status`,
--   DROP INDEX `idx_gh`, DROP INDEX `uk_batch_gh`, DROP PRIMARY KEY,
--   ADD PRIMARY KEY (`gh`, `batch_id`),
--   CHANGE COLUMN `gh` `id` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户工号/ID (关联sys_user.user_name)',
--   DROP COLUMN `id`,
--   DROP COLUMN `update_time`,
--   ADD KEY `idx_batch_identity` (`batch_id`, `current_identity`);
-- ALTER TABLE `poll_batch` DROP CHECK `ck_batch_status`, DROP COLUMN `update_time`;
