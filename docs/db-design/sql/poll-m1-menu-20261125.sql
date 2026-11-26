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
