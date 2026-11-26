-- =============================================================================
-- pollcz 部署 02b · 业务库结构「旧版 7 表」（当前 Boot 4 代码兼容）
-- =============================================================================
-- 用途：只想让现在的后端（D:\RuoYi-Vue-springboot4）直接连上跑，就用这份，
--       不要用 02_business_v31.sql。
-- 内容：poll_batch / poll_user / poll_target / poll_task / poll_task_detail /
--       poll_result / poll_weight_rule，结构与生产库 oripoll2 完全一致，空表。
-- 注意：
--   1. 02 与 02b 二选一，不能同时执行（表名不冲突，但语义是两套设计）。
--   2. 本结构没有 v3.1 的 CHECK 约束、拆表、归档快照表。
--   3. 不含任何数据；权重 6 条见 04_optional_seed_weights.sql。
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
  `batch_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL,
  `batch_year` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL,
  `status` tinyint NOT NULL DEFAULT '0',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_name` (`batch_name`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评届次';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_user` (
  `id` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '用户工号/ID (关联sys_user.user_name)',
  `batch_id` bigint NOT NULL DEFAULT '1',
  `xm` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '姓名',
  `szdw` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '所在单位名称 (冗余字段，方便导入和展示)',
  `current_identity` varchar(20) COLLATE utf8mb4_general_ci DEFAULT 'BEN' COMMENT '当前身份: BEN-本单位教职工, MID-中层干部, LEADER-校领导',
  `status` tinyint(1) DEFAULT '0' COMMENT '状态: 0-正常, 1-停用',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`batch_id`,`id`),
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  KEY `idx_batch_identity` (`batch_id`,`current_identity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评人员表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_target` (
  `id` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '主键ID',
  `batch_id` bigint NOT NULL DEFAULT '1',
  `target_type` tinyint NOT NULL COMMENT '对象类型: 1-班子, 2-干部',
  `dept_type` tinyint NOT NULL COMMENT '单位类型: 1-教学科研, 2-党政教辅',
  `mc` varchar(200) COLLATE utf8mb4_general_ci NOT NULL COMMENT '名称 (如:计算机学院领导班子, 或 张三)',
  `szdw` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位',
  `zw` varchar(100) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '现任职务 (如:常务副主任，班子留空)',
  `sort` int DEFAULT '0' COMMENT '排序号 (前端展示顺序)',
  `status` tinyint NOT NULL DEFAULT '0',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`batch_id`,`id`),
  KEY `idx_target_type` (`target_type`),
  KEY `idx_batch_type` (`batch_id`,`target_type`,`status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评对象表';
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
  `create_by` varchar(64) COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `weight_json` text COLLATE utf8mb4_general_ci,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_type` (`batch_id`,`target_type`),
  KEY `idx_batch` (`batch_id`)
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评任务表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_task_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_task_detail` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT '任务ID',
  `user_id` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评人工号 (知道是谁投的)',
  `target_id` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '被测评对象ID',
  `identity_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评人身份快照(BEN/MID/LEADER)',
  `status` tinyint DEFAULT '0' COMMENT '状态: 0-未交, 1-已交',
  `submit_time` datetime DEFAULT NULL COMMENT '提交时间',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '任务下发时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`,`user_id`,`target_id`),
  KEY `idx_task_user` (`task_id`,`user_id`),
  KEY `idx_status` (`status`),
  KEY `idx_task_status` (`task_id`,`status`)
) ENGINE=InnoDB AUTO_INCREMENT=303516 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='任务进度与票据对照表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_result`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_result` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `task_id` bigint NOT NULL COMMENT '任务ID',
  `target_id` varchar(50) COLLATE utf8mb4_general_ci NOT NULL COMMENT '被测评对象ID',
  `identity_type` varchar(20) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '评价主体快照:BEN/MID/LEADER（只到身份，不到人）',
  `ticket_code` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '匿名票据码',
  `overall_score` decimal(3,1) NOT NULL COMMENT '总体评价折算分 (1.0, 0.8, 0.6...)',
  `sub_items_json` text COLLATE utf8mb4_general_ci COMMENT '分项选择JSON (如 {"item1":"好", "item2":"一般"})',
  `create_time` date DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`,`target_id`)
) ENGINE=InnoDB AUTO_INCREMENT=32787 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='匿名评价结果表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_weight_rule`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_weight_rule` (
  `id` int NOT NULL AUTO_INCREMENT,
  `dept_type` tinyint NOT NULL COMMENT '单位类型: 1-教学科研, 2-党政教辅',
  `identity_type` varchar(20) COLLATE utf8mb4_general_ci NOT NULL COMMENT '评价主体: BEN(本单位), MID(中层), LEADER(校领导)',
  `weight` decimal(5,2) NOT NULL COMMENT '权重(如0.40)',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dept_identity` (`dept_type`,`identity_type`)
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='权重规则表';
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

-- 02b 结束