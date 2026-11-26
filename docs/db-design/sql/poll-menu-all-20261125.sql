-- =============================================================================
-- pollcz 菜单与按钮权限总补丁（M1~M5 + M9，2026-11-25）
-- =============================================================================
-- 适用：v3.1 结构（46 表），且已有若依基础菜单 2003/2004/2005/2010/2011 等。
-- 内容：
--   M1 届次      新增 2030 页 + 2031~2033 按钮
--   M2 名册      复用 2004，改路径/组件/权限；删除 2006；2013~2017、2025 切 roster
--   M3 对象      复用 2011，改路径/组件/权限；2018、2020~2024 切 target
--   M4 权重      新增 2050 页 + 2051 按钮
--   M5 任务      复用 2005/2007~2009/2019，切 task；新增 2055 删除按钮
--   M9 账号同步  新增 2060 页 + 2061 按钮
-- 授权：以上页面/按钮均授 role_id=3（业务管理员）；admin（role 1）本身绕过权限。
--
-- 执行前（建议先跑这两句备份，或由 DBA 备份）：
--   create table sys_menu_bak_20261125 as select * from sys_menu;
--   create table sys_role_menu_bak_20261125 as select * from sys_role_menu;
--
-- 执行方式：DataGrip 选中 pollcz，整文件执行；执行后重新登录（菜单/权限在登录时加载）。
-- 幂等：每个模块都是先删后插或按 id update，可重复执行。
-- =============================================================================

SET NAMES utf8mb4;
use `pollcz`;

-- ===== poll-m1-menu-20261125.sql =====
-- =============================================================================
-- M1 届次管理 · 菜单与按钮权限补丁（v3.1 / pollcz）
-- =============================================================================
-- 内容：
--   2030 届次管理（页面，挂 2003 后台管理下）
--   2031 新增 / 2032 修改 / 2033 删除（按钮）
-- 授权：role_id=3（业务管理员）
-- 说明：只改菜单与角色菜单，不动业务数据；执行前请备份 sys_menu / sys_role_menu。
-- =============================================================================

-- 1. 先删后插，保证幂等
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

-- 2. 授权给业务管理员（role_id=3）
delete from sys_role_menu where role_id = 3 and menu_id in (2030, 2031, 2032, 2033);
insert into sys_role_menu (role_id, menu_id) values
  (3, 2030), (3, 2031), (3, 2032), (3, 2033);

-- 3. 核对：应为 4 行菜单、4 行授权
select menu_id, menu_name, perms from sys_menu where menu_id between 2030 and 2033 order by menu_id;
select role_id, menu_id from sys_role_menu where role_id = 3 and menu_id between 2030 and 2033 order by menu_id;

-- ===== poll-m2-menu-20261125.sql =====
-- =============================================================================
-- M2 名册管理 · 菜单与按钮权限补丁（v3.1 / pollcz）
-- =============================================================================
-- 做法：复用 2004「评议人管理」菜单位，改名为「名册管理」，路径/组件/权限切到 roster。
--   2006「更新完成情况」按钮删除（完成情况已改为实时聚合，不再需要刷新）
--   2013 导入 / 2014 导出 / 2015 新增 / 2016 修改 / 2017 删除 / 2025 详情
-- 授权：role_id=3（业务管理员）；2004 与各按钮原本已授权，这里补齐并清掉 2006。
-- =============================================================================

-- 1. 菜单主体
update sys_menu
   set menu_name = '名册管理',
       path = 'roster',
       component = 'poll/roster/index',
       perms = 'poll:roster:list',
       remark = '评议人名册（按届维护）'
 where menu_id = 2004;

-- 2. 按钮权限
update sys_menu set perms = 'poll:roster:import'  where menu_id = 2013;
update sys_menu set perms = 'poll:roster:export'  where menu_id = 2014;
update sys_menu set perms = 'poll:roster:add'     where menu_id = 2015;
update sys_menu set perms = 'poll:roster:edit'    where menu_id = 2016;
update sys_menu set perms = 'poll:roster:remove'  where menu_id = 2017;
update sys_menu set perms = 'poll:roster:query'   where menu_id = 2025;

-- 3. 删除不再使用的「更新完成情况」按钮及其授权
delete from sys_role_menu where menu_id = 2006;
delete from sys_menu where menu_id = 2006;

-- 4. 补齐业务管理员授权（幂等）
insert into sys_role_menu (role_id, menu_id)
select 3, m.menu_id from sys_menu m
where m.menu_id in (2004, 2013, 2014, 2015, 2016, 2017, 2025)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id);

-- 5. 核对：菜单 7 行、授权 7 行
select menu_id, menu_name, perms from sys_menu where menu_id in (2004,2013,2014,2015,2016,2017,2025) order by menu_id;
select menu_id from sys_role_menu where role_id = 3 and menu_id in (2004,2013,2014,2015,2016,2017,2025) order by menu_id;

-- ===== poll-m3-menu-20261125.sql =====
-- =============================================================================
-- M3 对象管理 · 菜单与按钮权限补丁（v3.1 / pollcz）
-- =============================================================================
-- 做法：复用 2011「测评对象」菜单位，改名为「对象管理」，路径仍 target，
--       组件切到 poll/target/index，权限切到 poll:target:*。
--   2018 导入 / 2020 新增 / 2021 修改 / 2022 删除 / 2023 导出 / 2024 详情
-- 授权：role_id=3（业务管理员）。
-- =============================================================================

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

select menu_id, menu_name, perms from sys_menu where menu_id in (2011,2018,2020,2021,2022,2023,2024) order by menu_id;
select menu_id from sys_role_menu where role_id = 3 and menu_id in (2011,2018,2020,2021,2022,2023,2024) order by menu_id;

-- ===== poll-m4-menu-20261125.sql =====
-- =============================================================================
-- M4 权重规则 · 菜单与按钮权限补丁（v3.1 / pollcz）
-- =============================================================================
-- 新增 2050 权重规则页（挂 2003 后台管理），2051 修改按钮。
-- 授权 role_id=3（业务管理员）。
-- =============================================================================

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

select menu_id, menu_name, perms from sys_menu where menu_id in (2050,2051) order by menu_id;
select menu_id from sys_role_menu where role_id = 3 and menu_id in (2050,2051) order by menu_id;

-- ===== poll-m5-menu-20261125.sql =====
-- =============================================================================
-- M5 任务与下发 · 菜单与按钮权限补丁（v3.1 / pollcz）
-- =============================================================================
-- 2005 任务页权限改 poll:task:*；2009 改为「结束任务」；2019 未交导出；
-- 新增 2055 删除任务。授权 role_id=3。
-- =============================================================================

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

select menu_id, menu_name, perms from sys_menu where menu_id in (2005,2007,2008,2009,2019,2055) order by menu_id;
select menu_id from sys_role_menu where role_id = 3 and menu_id in (2005,2007,2008,2009,2019,2055) order by menu_id;

-- ===== poll-m9-menu-20261125.sql =====
-- =============================================================================
-- M9 账号同步 · 菜单与按钮权限补丁（v3.1 / pollcz）
-- =============================================================================
-- 新增 2060 账号同步页（挂 2003），2061 执行建号按钮。授权 role_id=3。
-- =============================================================================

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

select menu_id, menu_name, perms from sys_menu where menu_id in (2060,2061) order by menu_id;
select menu_id from sys_role_menu where role_id = 3 and menu_id in (2060,2061) order by menu_id;

-- =============================================================================
-- 总核对（最后一组结果）
-- =============================================================================
select menu_id, menu_name, menu_type, perms
from sys_menu
where menu_id in (2004,2005,2006,2011,2013,2014,2015,2016,2017,2018,2019,2020,2021,2022,2023,2024,2025,
                  2030,2031,2032,2033,2050,2051,2055,2060,2061)
order by menu_id;

select role_id, count(*) as granted
from sys_role_menu
where role_id = 3
  and menu_id in (2004,2005,2011,2013,2014,2015,2016,2017,2018,2019,2020,2021,2022,2023,2024,2025,
                  2030,2031,2032,2033,2050,2051,2055,2060,2061)
group by role_id;