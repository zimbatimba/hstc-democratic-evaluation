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
