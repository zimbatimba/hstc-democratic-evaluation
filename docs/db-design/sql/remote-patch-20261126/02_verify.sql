-- =============================================================================
-- 远程 pollcz 补丁 · 02 菜单与权限核对（只读）
-- =============================================================================
-- 在 01_patch_menu.sql 之后执行；也可单独跑，用于确认远程菜单是否与代码一致。
-- 期望：三个区块全 PASS。
-- =============================================================================

SET NAMES utf8mb4;
use `pollcz`;

-- ---------------------------------------------------------------------------
-- 1. 页面菜单：9 个模块页（component/perms 必须与代码一致）
-- ---------------------------------------------------------------------------
select '页面' as section, menu_id, menu_name, path, component, perms, status
from sys_menu
where menu_id in (2001, 2002, 2004, 2005, 2010, 2011, 2030, 2050, 2060)
order by menu_id;

select '页面核对' as section,
  sum(case when component = 'poll/roster/index' and perms = 'poll:roster:list' then 1 else 0 end) as roster_ok,
  sum(case when component = 'poll/task/index'   and perms = 'poll:task:list'   then 1 else 0 end) as task_ok,
  sum(case when component = 'poll/result/index' and perms = 'poll:result:list' then 1 else 0 end) as result_ok,
  sum(case when component = 'poll/target/index' and perms = 'poll:target:list' then 1 else 0 end) as target_ok,
  sum(case when component = 'poll/batch/index'  and perms = 'poll:batch:list'  then 1 else 0 end) as batch_ok,
  sum(case when component = 'poll/weight/index' and perms = 'poll:weight:list' then 1 else 0 end) as weight_ok,
  sum(case when component = 'poll/sync/index'   and perms = 'poll:sync:list'   then 1 else 0 end) as sync_ok
from sys_menu where menu_id in (2004, 2005, 2010, 2011, 2030, 2050, 2060);

-- ---------------------------------------------------------------------------
-- 2. 代码里 @PreAuthorize 用到的权限点是否都有对应菜单行
--    期望：每个 expected_perm 都能匹配到 sys_menu.perms，缺失的会出现在 FAIL 行。
-- ---------------------------------------------------------------------------
select '权限点缺失' as section, t.expected_perm
from (
  select 'poll:batch:list' as expected_perm
  union all select 'poll:batch:add'
  union all select 'poll:batch:edit'
  union all select 'poll:batch:remove'
  union all select 'poll:roster:list'
  union all select 'poll:roster:query'
  union all select 'poll:roster:add'
  union all select 'poll:roster:edit'
  union all select 'poll:roster:remove'
  union all select 'poll:roster:import'
  union all select 'poll:roster:export'
  union all select 'poll:target:list'
  union all select 'poll:target:query'
  union all select 'poll:target:add'
  union all select 'poll:target:edit'
  union all select 'poll:target:remove'
  union all select 'poll:target:import'
  union all select 'poll:target:export'
  union all select 'poll:weight:list'
  union all select 'poll:weight:edit'
  union all select 'poll:task:list'
  union all select 'poll:task:add'
  union all select 'poll:task:edit'
  union all select 'poll:task:remove'
  union all select 'poll:task:dispatch'
  union all select 'poll:task:export'
  union all select 'poll:result:list'
  union all select 'poll:result:export'
  union all select 'poll:sync:list'
  union all select 'poll:sync:run'
) t
where not exists (select 1 from sys_menu m where m.perms = t.expected_perm and m.status = '0')
order by t.expected_perm;

select '权限点缺失数' as section, count(*) as missing
from (
  select 'poll:batch:list' as expected_perm union all select 'poll:batch:add' union all select 'poll:batch:edit'
  union all select 'poll:batch:remove' union all select 'poll:roster:list' union all select 'poll:roster:query'
  union all select 'poll:roster:add' union all select 'poll:roster:edit' union all select 'poll:roster:remove'
  union all select 'poll:roster:import' union all select 'poll:roster:export' union all select 'poll:target:list'
  union all select 'poll:target:query' union all select 'poll:target:add' union all select 'poll:target:edit'
  union all select 'poll:target:remove' union all select 'poll:target:import' union all select 'poll:target:export'
  union all select 'poll:weight:list' union all select 'poll:weight:edit' union all select 'poll:task:list'
  union all select 'poll:task:add' union all select 'poll:task:edit' union all select 'poll:task:remove'
  union all select 'poll:task:dispatch' union all select 'poll:task:export' union all select 'poll:result:list'
  union all select 'poll:result:export' union all select 'poll:sync:list' union all select 'poll:sync:run'
) t
where not exists (select 1 from sys_menu m where m.perms = t.expected_perm and m.status = '0');

-- ---------------------------------------------------------------------------
-- 3. role 3 授权完整性：25 个菜单是否都授给了业务管理员
-- ---------------------------------------------------------------------------
select 'role3 未授权' as section, m.menu_id, m.menu_name, m.perms
from sys_menu m
where m.menu_id in (2004, 2005, 2011, 2013, 2014, 2015, 2016, 2017, 2018, 2019, 2020, 2021, 2022, 2023, 2024, 2025,
                    2030, 2031, 2032, 2033, 2050, 2051, 2055, 2060, 2061)
  and not exists (select 1 from sys_role_menu rm where rm.role_id = 3 and rm.menu_id = m.menu_id)
order by m.menu_id;

select 'role3 授权数' as section, count(*) as granted
from sys_role_menu where role_id = 3
  and menu_id in (2004, 2005, 2011, 2013, 2014, 2015, 2016, 2017, 2018, 2019, 2020, 2021, 2022, 2023, 2024, 2025,
                  2030, 2031, 2032, 2033, 2050, 2051, 2055, 2060, 2061);

-- ---------------------------------------------------------------------------
-- 4. 异常检查（期望全部 0 行 / 0）
-- ---------------------------------------------------------------------------
select '异常' as section, '重复 menu_id' as check_name, count(*) as bad
from (select menu_id from sys_menu group by menu_id having count(*) > 1) x
union all
select '异常', '残留 2006', count(*) from sys_menu where menu_id = 2006
union all
select '异常', '父菜单缺失', count(*)
from sys_menu c
where c.parent_id <> 0 and not exists (select 1 from sys_menu p where p.menu_id = c.parent_id)
  and c.menu_id in (2004, 2005, 2011, 2013, 2014, 2015, 2016, 2017, 2018, 2019, 2020, 2021, 2022, 2023, 2024, 2025,
                    2030, 2031, 2032, 2033, 2050, 2051, 2055, 2060, 2061);
