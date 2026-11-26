-- =============================================================================
-- pollcz 12（可选）· 按名册批量创建评议人登录账号
-- =============================================================================
-- 作用：poll_user 1,516 个工号 → sys_user 账号（user_name = gh，昵称 = xm），
--       统一授 role_id=2（评议人），密码 admin123，首次登录后自行修改。
-- 前提：10_data_import.sql 已导入名册；01 的 reviewer 角色与菜单已存在。
-- 幂等：已存在的账号不覆盖、不重复授权。
-- 注意：生产环境不要用统一初始密码；这里只用于 pollcz 演示/联调。
-- =============================================================================

use `pollcz`;

-- 1. 建号（已存在则跳过）
insert into `sys_user`
    (`dept_id`, `user_name`, `nick_name`, `user_type`, `email`, `phonenumber`, `sex`, `avatar`,
     `password`, `status`, `del_flag`, `create_by`, `create_time`)
select null, u.`gh`, u.`xm`, '00', '', '', '0', '',
       '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2',
       '0', '0', 'admin', now()
from `poll_user` u
where not exists (
    select 1 from `sys_user` s where s.`user_name` = u.`gh`
);

-- 2. 授「评议人」角色（role_id=2）
insert into `sys_user_role` (`user_id`, `role_id`)
select s.`user_id`, 2
from `sys_user` s
join `poll_user` u on u.`gh` = s.`user_name`
where not exists (
    select 1 from `sys_user_role` r where r.`user_id` = s.`user_id` and r.`role_id` = 2
);

-- 3. 核对：账号总数、已授评议人角色数
select (select count(*) from `sys_user`) as sys_user_total,
       (select count(*) from `sys_user_role` where `role_id` = 2) as evaluator_roles,
       (select count(*) from `poll_user` u
         where not exists (select 1 from `sys_user` s where s.`user_name` = u.`gh`)) as missing_accounts;
