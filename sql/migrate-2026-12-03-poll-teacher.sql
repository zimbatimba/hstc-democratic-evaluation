-- 教师信息（数据中心 api 按需同步的目标表）
-- 方案：docs/db-design/UNIFIED-AUTH-DATA-API-2026-12-03.md
-- 说明：本表跨届（不随 batch_id 变化），由 POST /poll/teacher/sync 按需 upsert；默认关闭时不写入。
-- 回滚：DROP TABLE poll_teacher;

CREATE TABLE IF NOT EXISTS poll_teacher (
  id             BIGINT       NOT NULL AUTO_INCREMENT COMMENT '主键',
  gh             VARCHAR(64)  NOT NULL COMMENT '工号（唯一，即登录账号 sys_user.user_name）',
  xm             VARCHAR(64)  NOT NULL COMMENT '姓名',
  szdw           VARCHAR(255) DEFAULT NULL COMMENT '所在单位（与名册 poll_user.szdw 对齐）',
  status         CHAR(1)      NOT NULL DEFAULT '0' COMMENT '在职状态（0 在职 / 1 离职）',
  last_sync_time DATETIME     DEFAULT NULL COMMENT '最近一次同步时间',
  create_time    DATETIME     DEFAULT NULL COMMENT '创建时间',
  update_time    DATETIME     DEFAULT NULL COMMENT '更新时间',
  PRIMARY KEY (id),
  UNIQUE KEY uk_gh (gh)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4 COMMENT = '教师信息（数据中心按需同步）';
