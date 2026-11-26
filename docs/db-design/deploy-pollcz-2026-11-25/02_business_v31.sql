-- =============================================================================
-- pollcz 部署 02 · 业务库结构 v3.1（空表）
-- =============================================================================
-- 内容：14 张 poll_* 业务表 + sys_user_sync（账号同步留痕）
-- 口径：db-design\ddl-2026-11-22-v3.sql（v3.1，2026-11-22 评审版）
-- 生成：已在本机临时库 pollcz_build 按「现网结构 → 执行 ddl v3」演练后导出，
--       与 ddl 脚本执行结果逐表一致（CHECK / 唯一键 / 排序规则均保留）。
-- 说明：
--   1. 业务表全部为空，不含名册、对象、任务、待办、投票。
--   2. 班子域 poll_bz_*、干部域 poll_gb_* 各 5 张，两套同构。
--   3. 无物理外键；关联由应用层维护（与 v3.1 设计一致）。
--   4. 字符集统一 utf8mb4 / utf8mb4_general_ci。
--   5. 当前 Spring Boot 4 后端代码仍读写旧的 poll_target / poll_task_detail /
--      poll_result，本结构需要配套的 v3.1 代码改造才能跑，详见 README。
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
use `pollcz`;

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
DROP TABLE IF EXISTS `poll_batch`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_batch` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `batch_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `batch_year` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `status` tinyint NOT NULL DEFAULT '0',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_name` (`batch_name`),
  CONSTRAINT `ck_batch_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评届次';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_user` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `gh` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工号（= sys_user.user_name，跨届可重复）',
  `batch_id` bigint NOT NULL DEFAULT '1',
  `xm` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '姓名',
  `szdw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '所在单位名称 (冗余字段，方便导入和展示)',
  `current_identity` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'BEN' COMMENT '当前身份: BEN-本单位教职工, MID-中层干部, LEADER-校领导',
  `status` tinyint(1) DEFAULT '0' COMMENT '状态: 0-正常, 1-停用',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_gh` (`batch_id`,`gh`),
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  KEY `idx_gh` (`gh`) COMMENT '跨届按工号查人',
  CONSTRAINT `ck_user_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评人员表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_weight_rule`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_weight_rule` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `dept_type` tinyint NOT NULL COMMENT '单位类型: 1-教学科研, 2-党政教辅',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '评价主体: BEN(本单位), MID(中层), LEADER(校领导)',
  `weight` decimal(5,2) NOT NULL COMMENT '权重(如0.40)',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dept_identity` (`dept_type`,`identity_type`),
  CONSTRAINT `ck_weight_range` CHECK (((`weight` > 0) and (`weight` <= 1)))
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='权重规则表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_task`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_task` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `batch_id` bigint NOT NULL DEFAULT '1',
  `target_type` tinyint NOT NULL COMMENT '任务类型: 1-评班子, 2-评干部',
  `status` tinyint DEFAULT '0' COMMENT '状态: 0-未开始/进行中, 1-已结束/计算完毕',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `weight_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `archive_time` datetime DEFAULT NULL COMMENT '成绩归档时间（任务结束时写入）',
  `archive_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '归档操作人',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_type` (`batch_id`,`target_type`),
  CONSTRAINT `ck_task_status` CHECK ((`status` in (0,1))),
  CONSTRAINT `ck_task_type` CHECK ((`target_type` in (1,2)))
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评任务表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_target` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id',
  `dept_type` tinyint NOT NULL COMMENT '单位类型 1-教学科研 2-党政教辅',
  `mc` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '班子名称（当届文本快照）',
  `szdw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位名称（当届文本快照，无编码）',
  `sort` int NOT NULL DEFAULT '0' COMMENT '展示顺序',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-启用 1-停用',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_mc` (`batch_id`,`mc`),
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  CONSTRAINT `ck_bz_target_dept` CHECK ((`dept_type` in (1,2))),
  CONSTRAINT `ck_bz_target_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评对象（按届存）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_detail` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id（target_type=1）',
  `user_id` bigint NOT NULL COMMENT '参评人 → poll_user.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评身份快照 BEN/MID/LEADER',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-未交 1-已交',
  `submit_time` datetime DEFAULT NULL COMMENT '提交时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下发时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`,`user_id`,`target_id`),
  KEY `idx_task_status` (`task_id`,`status`),
  KEY `idx_user_status` (`user_id`,`status`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_bz_detail_status` CHECK ((`status` in (0,1))),
  CONSTRAINT `ck_bz_detail_submit` CHECK (((`status` = 0) or (`submit_time` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评待办';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_result`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_result` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '主体快照 BEN/MID/LEADER（只到身份不到人）',
  `ticket_code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '匿名票据码（历史 18~32 位，新票 32 位）',
  `overall_score` decimal(3,1) NOT NULL COMMENT '总体评价折算分',
  `sub_items_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '分项选择 JSON',
  `create_time` date NOT NULL COMMENT '提交日期（只到天，防与明细配对）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_bz_result_score` CHECK ((`overall_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评结果（匿名、只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_score_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_score_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `dept_type` tinyint NOT NULL COMMENT '算分时的单位类型（复核权重口径）',
  `votes` int NOT NULL DEFAULT '0' COMMENT '总票数',
  `ben_votes` int NOT NULL DEFAULT '0' COMMENT '本单位票数',
  `mid_votes` int NOT NULL DEFAULT '0' COMMENT '中层票数',
  `leader_votes` int NOT NULL DEFAULT '0' COMMENT '校领导票数',
  `ben_avg` decimal(4,2) DEFAULT NULL COMMENT '本单位均分',
  `mid_avg` decimal(4,2) DEFAULT NULL COMMENT '中层均分',
  `leader_avg` decimal(4,2) DEFAULT NULL COMMENT '校领导均分',
  `total_score` decimal(4,2) NOT NULL DEFAULT '0.00' COMMENT '加权总分',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_bz_score_total` CHECK ((`total_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子成绩归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_item_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_item_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `item_no` tinyint NOT NULL COMMENT '评价项序号 1~10（文案见 PollConstants）',
  `a_cnt` int NOT NULL DEFAULT '0' COMMENT 'A 好',
  `b_cnt` int NOT NULL DEFAULT '0' COMMENT 'B 较好',
  `c_cnt` int NOT NULL DEFAULT '0' COMMENT 'C 一般',
  `d_cnt` int NOT NULL DEFAULT '0' COMMENT 'D 较差',
  `e_cnt` int NOT NULL DEFAULT '0' COMMENT 'E 差',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target_item` (`task_id`,`target_id`,`item_no`),
  CONSTRAINT `ck_bz_item_no` CHECK ((`item_no` between 1 and 10))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子分项得票归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_target` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id',
  `gh` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工号（同届唯一，跨届可重复）',
  `dept_type` tinyint NOT NULL COMMENT '单位类型 1-教学科研 2-党政教辅',
  `mc` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '姓名（当届文本快照）',
  `szdw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位名称（当届文本快照，无编码）',
  `zw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '现任职务',
  `sort` int NOT NULL DEFAULT '0' COMMENT '展示顺序',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-启用 1-停用',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_gh` (`batch_id`,`gh`),
  KEY `idx_gh` (`gh`) COMMENT '跨届按工号查人',
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  CONSTRAINT `ck_gb_target_dept` CHECK ((`dept_type` in (1,2))),
  CONSTRAINT `ck_gb_target_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评对象（按届存）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_detail` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id（target_type=2）',
  `user_id` bigint NOT NULL COMMENT '参评人 → poll_user.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评身份快照 BEN/MID/LEADER',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-未交 1-已交',
  `submit_time` datetime DEFAULT NULL COMMENT '提交时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下发时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`,`user_id`,`target_id`),
  KEY `idx_task_status` (`task_id`,`status`),
  KEY `idx_user_status` (`user_id`,`status`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_gb_detail_status` CHECK ((`status` in (0,1))),
  CONSTRAINT `ck_gb_detail_submit` CHECK (((`status` = 0) or (`submit_time` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评待办';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_result`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_result` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '主体快照 BEN/MID/LEADER（只到身份不到人）',
  `ticket_code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '匿名票据码（历史 18~32 位，新票 32 位）',
  `overall_score` decimal(3,1) NOT NULL COMMENT '总体评价折算分',
  `sub_items_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '分项选择 JSON',
  `create_time` date NOT NULL COMMENT '提交日期（只到天，防与明细配对）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_gb_result_score` CHECK ((`overall_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评结果（匿名、只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_score_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_score_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `dept_type` tinyint NOT NULL COMMENT '算分时的单位类型（复核权重口径）',
  `votes` int NOT NULL DEFAULT '0' COMMENT '总票数',
  `ben_votes` int NOT NULL DEFAULT '0' COMMENT '本单位票数',
  `mid_votes` int NOT NULL DEFAULT '0' COMMENT '中层票数',
  `leader_votes` int NOT NULL DEFAULT '0' COMMENT '校领导票数',
  `ben_avg` decimal(4,2) DEFAULT NULL COMMENT '本单位均分',
  `mid_avg` decimal(4,2) DEFAULT NULL COMMENT '中层均分',
  `leader_avg` decimal(4,2) DEFAULT NULL COMMENT '校领导均分',
  `total_score` decimal(4,2) NOT NULL DEFAULT '0.00' COMMENT '加权总分',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_gb_score_total` CHECK ((`total_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部成绩归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_item_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_item_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `item_no` tinyint NOT NULL COMMENT '评价项序号 1~5',
  `a_cnt` int NOT NULL DEFAULT '0' COMMENT 'A 好',
  `b_cnt` int NOT NULL DEFAULT '0' COMMENT 'B 较好',
  `c_cnt` int NOT NULL DEFAULT '0' COMMENT 'C 一般',
  `d_cnt` int NOT NULL DEFAULT '0' COMMENT 'D 较差',
  `e_cnt` int NOT NULL DEFAULT '0' COMMENT 'E 差',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target_item` (`task_id`,`target_id`,`item_no`),
  CONSTRAINT `ck_gb_item_no` CHECK ((`item_no` between 1 and 5))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部分项得票归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `sys_user_sync`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sys_user_sync` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `user_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '账号/工号（不建外键，长度与 sys_user.user_name 对齐）',
  `action` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '动作 CREATE-建号 UPDATE-属性变更',
  `source` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'CAS' COMMENT '来源 CAS-惰性登录 JOB-定时任务',
  `before_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '变更前（仅变更字段）',
  `after_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '变更后（仅变更字段）',
  `message` varchar(300) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注 / 失败原因',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '同步时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_time` (`user_name`,`create_time`),
  KEY `idx_source_time` (`source`,`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='账号同步留痕（CAS 登录 / 定时任务写入）';
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


SET FOREIGN_KEY_CHECKS = 1;

-- 02 结束