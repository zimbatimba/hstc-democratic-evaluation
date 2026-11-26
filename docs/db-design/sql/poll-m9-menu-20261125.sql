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
