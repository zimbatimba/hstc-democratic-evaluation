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
