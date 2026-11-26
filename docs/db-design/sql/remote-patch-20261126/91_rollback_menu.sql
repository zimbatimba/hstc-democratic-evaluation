-- =============================================================================
-- 远程 pollcz 补丁 · 91 菜单回滚（把 sys_menu / sys_role_menu 恢复到打补丁前）
-- =============================================================================
-- 前提：01_patch_menu.sql 已执行过（备份表 sys_menu_bak_20261126 / sys_role_menu_bak_20261126 存在）。
-- 影响：sys_menu、sys_role_menu 两表整体覆盖，补丁后手工加的其他菜单会丢，执行前确认。
-- 执行后：重新登录后台。
-- =============================================================================

SET NAMES utf8mb4;
use `pollcz`;

-- 0. 备份表存在性检查（不存在则 STOP，不要继续）
select 'backup' as section,
  (select count(*) from information_schema.tables
    where table_schema = database() and table_name = 'sys_menu_bak_20261126')      as menu_bak_exists,
  (select count(*) from information_schema.tables
    where table_schema = database() and table_name = 'sys_role_menu_bak_20261126') as role_menu_bak_exists;

-- 1. 覆盖恢复（两张表在同一事务里）
start transaction;

delete from sys_menu;
insert into sys_menu select * from sys_menu_bak_20261126;

delete from sys_role_menu;
insert into sys_role_menu select * from sys_role_menu_bak_20261126;

commit;

-- 2. 恢复后核对：应回到备份时的行数，且 2030/2050/2060 不存在
select '回滚后' as section,
       (select count(*) from sys_menu)      as menu_rows,
       (select count(*) from sys_role_menu) as role_menu_rows,
       (select count(*) from sys_menu where menu_id in (2030, 2050, 2060)) as new_menus_left;
