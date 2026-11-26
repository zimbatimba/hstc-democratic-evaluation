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
