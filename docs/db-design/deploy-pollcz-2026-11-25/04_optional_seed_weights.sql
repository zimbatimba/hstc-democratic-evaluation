-- =============================================================================
-- pollcz 部署 04（可选）· 权重规则 6 条
-- =============================================================================
-- 用途：只有用 02（v3.1 结构）时才需要。业务表是空的，没有这 6 条权重，
--       建任务/算分时结果会全是 0 分。
-- 说明：
--   教学科研（dept_type=1）：本单位 40% / 中层 20% / 校领导 40%
--   党政教辅（dept_type=2）：本单位 30% / 中层 30% / 校领导 40%
--   满足不变量 I1：每个 dept_type 三个权重之和 = 100%。
-- 重复执行安全：先清空再插入。
-- =============================================================================

use `pollcz`;

delete from poll_weight_rule;

insert into poll_weight_rule (dept_type, identity_type, weight) values
  (1, 'BEN',    0.40),
  (1, 'MID',    0.20),
  (1, 'LEADER', 0.40),
  (2, 'BEN',    0.30),
  (2, 'MID',    0.30),
  (2, 'LEADER', 0.40);

select dept_type, identity_type, weight
from poll_weight_rule
order by dept_type, field(identity_type, 'BEN', 'MID', 'LEADER');
