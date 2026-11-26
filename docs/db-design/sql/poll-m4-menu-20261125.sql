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
