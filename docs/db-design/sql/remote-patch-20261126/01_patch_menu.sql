-- =============================================================================
-- 远程 pollcz 补丁 · 01 菜单与按钮权限（含自动备份，幂等）
-- =============================================================================
-- 前置：先跑 00_precheck.sql，确认 pollcz 表齐全、库名正确。
-- 内容：备份 sys_menu / sys_role_menu → M1~M5 + M9 菜单补丁 → 总核对。
-- 幂等：每个模块先删后插 / 按 id update，可重复执行。
-- 回滚：执行 91_rollback_menu.sql（用本次备份表恢复）。
-- 执行后：必须重新登录后台（菜单/权限在登录时加载）。
-- =============================================================================

SET NAMES utf8mb4;
use `pollcz`;

-- ---------------------------------------------------------------------------
-- 0. 执行前自检：必须在 pollcz 库
-- ---------------------------------------------------------------------------
select database() as current_db,
       case when database() = 'pollcz' then 'OK' else 'STOP: 当前库不是 pollcz' end as guard;

-- ---------------------------------------------------------------------------
-- 1. 备份（已存在则保留首次备份，不覆盖）
-- ---------------------------------------------------------------------------
create table if not exists sys_menu_bak_20261126 as select * from sys_menu;
create table if not exists sys_role_menu_bak_20261126 as select * from sys_role_menu;

select '备份' as section,
       (select count(*) from sys_menu_bak_20261126)      as menu_rows,
       (select count(*) from sys_role_menu_bak_20261126) as role_menu_rows;

-- ===== 以下为 M1~M5 + M9 菜单补丁（与 db-design/sql/poll-menu-all-20261125.sql 一致） =====

-- ===== M1 届次管理 =====
delete from sys_menu where menu_id in (2030, 2031, 2032, 2033);

insert into sys_menu
  (menu_id, menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon,
   create_by, create_time, update_by, update_time, remark)
values
  (2030, '届次管理', 2003, 0, 'batch', 'poll/batch/index', '', '', 1, 0, 'C', '0', '0',
   'poll:batch:list', 'date', 'admin', sysdate(), '', null, '测评届次管理'),
  (2031, '新增届次', 2030, 1, '', '', '', '', 1, 0, 'F', '0', '0',
   'poll:batch:add', '#', 'admin', sysdate(), '', null, ''),
  (2032, '修改届次', 2030, 2, '', '', '', '', 1, 0, 'F', '0', '0',
   'poll:batch:edit', '#', 'admin', sysdate(), '', null, ''),
  (2033, '删除届次', 2030, 3, '', '', '', '', 1, 0, 'F', '0', '0',
   'poll:batch:remove', '#', 'admin', sysdate(), '', null, '');

delete from sys_role_menu where role_id = 3 and menu_id in (2030, 2031, 2032, 2033);
insert into sys_role_menu (role_id, menu_id) values
  (3, 2030), (3, 2031), (3, 2032), (3, 2033);

-- ===== M2 名册管理 =====
update sys_menu
   set menu_name = '名册管理',
       path = 'roster',
       component = 'poll/roster/index',
       perms = 'poll:roster:list',
       remark = '评议人名册（按届维护）'
 where menu_id = 2004;

update sys_menu set perms = 'poll:roster:import'  where menu_id = 2013;
update sys_menu set perms = 'poll:roster:export'  where menu_id = 2014;
update sys_menu set perms = 'poll:roster:add'     where menu_id = 2015;
update sys_menu set perms = 'poll:roster:edit'    where menu_id = 2016;
update sys_menu set perms = 'poll:roster:remove'  where menu_id = 2017;
update sys_menu set perms = 'poll:roster:query'   where menu_id = 2025;

delete from sys_role_menu where menu_id = 2006;
delete from sys_menu where menu_id = 2006;

insert into sys_role_menu (role_id, menu_id)
select 3, m.menu_id from sys_menu m
where m.menu_id in (2004, 2013, 2014, 2015, 2016, 2017, 2025)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id);

-- ===== M3 对象管理 =====
update sys_menu
   set menu_name = '对象管理',
       path = 'target',
       component = 'poll/target/index',
       perms = 'poll:target:list',
       remark = '班子与干部测评对象（两个 tab）'
 where menu_id = 2011;

update sys_menu set perms = 'poll:target:import' where menu_id = 2018;
update sys_menu set perms = 'poll:target:add'    where menu_id = 2020;
update sys_menu set perms = 'poll:target:edit'   where menu_id = 2021;
update sys_menu set perms = 'poll:target:remove' where menu_id = 2022;
update sys_menu set perms = 'poll:target:export' where menu_id = 2023;
update sys_menu set perms = 'poll:target:query'  where menu_id = 2024;

insert into sys_role_menu (role_id, menu_id)
select 3, m.menu_id from sys_menu m
where m.menu_id in (2011, 2018, 2020, 2021, 2022, 2023, 2024)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id);

-- ===== M4 权重规则 =====
delete from sys_menu where menu_id in (2050, 2051);

insert into sys_menu
  (menu_id, menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon,
   create_by, create_time, update_by, update_time, remark)
values
  (2050, '权重规则', 2003, 5, 'weight', 'poll/weight/index', '', '', 1, 0, 'C', '0', '0',
   'poll:weight:list', 'chart', 'admin', sysdate(), '', null, '单位类型 × 评价主体 6 个权重'),
  (2051, '修改权重', 2050, 1, '', '', '', '', 1, 0, 'F', '0', '0',
   'poll:weight:edit', '#', 'admin', sysdate(), '', null, '');

insert into sys_role_menu (role_id, menu_id)
select 3, m.menu_id from sys_menu m
where m.menu_id in (2050, 2051)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id);

-- ===== M5 任务与下发 =====
update sys_menu set menu_name = '测评任务', perms = 'poll:task:list' where menu_id = 2005;
update sys_menu set perms = 'poll:task:dispatch' where menu_id = 2007;
update sys_menu set perms = 'poll:task:add'      where menu_id = 2008;
update sys_menu set menu_name = '结束任务', perms = 'poll:task:edit' where menu_id = 2009;
update sys_menu set perms = 'poll:task:export'   where menu_id = 2019;

delete from sys_menu where menu_id = 2055;
insert into sys_menu
  (menu_id, menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon,
   create_by, create_time, update_by, update_time, remark)
values
  (2055, '删除任务', 2005, 5, '', '', '', '', 1, 0, 'F', '0', '0',
   'poll:task:remove', '#', 'admin', sysdate(), '', null, '');

delete from sys_role_menu where menu_id = 2055;
insert into sys_role_menu (role_id, menu_id)
select 3, m.menu_id from sys_menu m
where m.menu_id in (2005, 2007, 2008, 2009, 2019, 2055)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id);

-- ===== M9 账号同步 =====
delete from sys_menu where menu_id in (2060, 2061);

insert into sys_menu
  (menu_id, menu_name, parent_id, order_num, path, component, query, route_name,
   is_frame, is_cache, menu_type, visible, status, perms, icon,
   create_by, create_time, update_by, update_time, remark)
values
  (2060, '账号同步', 2003, 6, 'sync', 'poll/sync/index', '', '', 1, 0, 'C', '0', '0',
   'poll:sync:list', 'peoples', 'admin', sysdate(), '', null, '按名册预建登录账号与留痕'),
  (2061, '执行建号', 2060, 1, '', '', '', '', 1, 0, 'F', '0', '0',
   'poll:sync:run', '#', 'admin', sysdate(), '', null, '');

insert into sys_role_menu (role_id, menu_id)
select 3, m.menu_id from sys_menu m
where m.menu_id in (2060, 2061)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id);

-- ---------------------------------------------------------------------------
-- 2. 总核对（应 25 行菜单 / 25 条 role3 授权）
-- ---------------------------------------------------------------------------
select '结果' as section, menu_id, menu_name, menu_type, component, perms
from sys_menu
where menu_id in (2004, 2005, 2011, 2013, 2014, 2015, 2016, 2017, 2018, 2019, 2020, 2021, 2022, 2023, 2024, 2025,
                  2030, 2031, 2032, 2033, 2050, 2051, 2055, 2060, 2061)
order by menu_id;

select '结果' as section, role_id, count(*) as granted
from sys_role_menu
where role_id = 3
  and menu_id in (2004, 2005, 2011, 2013, 2014, 2015, 2016, 2017, 2018, 2019, 2020, 2021, 2022, 2023, 2024, 2025,
                  2030, 2031, 2032, 2033, 2050, 2051, 2055, 2060, 2061)
group by role_id;

-- 菜单补丁落位检查
select '落位' as section,
       case when (select count(*) from sys_menu where menu_id in (2030, 2050, 2060)) = 3
            then 'PASS' else 'FAIL' end as menu_patch,
       case when (select count(*) from sys_role_menu where role_id = 3
                  and menu_id in (2030, 2050, 2060)) = 3
            then 'PASS' else 'FAIL' end as role3_patch;
