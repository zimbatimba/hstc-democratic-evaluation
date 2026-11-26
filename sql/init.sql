-- =============================================================================
-- 中层干部民主测评系统 · 数据库一键初始化（v3.1 / Spring Boot 4）
-- =============================================================================
-- 用法（全新部署）：
--   mysql -uroot -p < sql/init.sql
-- 结果：
--   建库 pollcz（utf8mb4）
--   框架 31 表 + 业务 14 表 + sys_user_sync = 46 表
--   若依菜单 26 条 + M1~M9 补丁后的 25 个业务菜单/按钮
--   权重 6 条、CHECK 28 条、角色 2/3、默认账号 admin/ry/zzb
--
-- 警告：
--   1. 本脚本会 DROP 并重建 pollcz 的框架表与业务表，只用于全新部署；
--      库里有真实名册/答卷时绝对不要执行。
--   2. 默认账号密码均为 admin123，上线前必须改。
--   3. 业务表是空的：导入名册/对象 Excel、建届、建任务、下发后才有数据。
-- =============================================================================
-- =============================================================================
-- [1/5] 01 框架库：sys_*/gen_*/qrtz_* 31 表 + 若依种子 + 初始菜单 2000~2025
-- 来源: \RuoYi-Vue-springboot3\docs\db-design\deploy-pollcz-2026-11-25\01_ruoyi_boot4.sql
-- =============================================================================
-- =============================================================================
-- pollcz 部署 01 · RuoYi Spring Boot 4 框架库
-- =============================================================================
-- 内容：建库 + sys_* / gen_* / qrtz_* 31 张表 + 若依种子数据
--       + 测评菜单 2000~2025（26 条）+ 角色 2/3 与菜单可见范围
-- 来源：D:\RuoYi-Vue-springboot4\sql\init.sql（Boot 4.1.2 / RuoYi 3.9.2）
-- 说明：
--   1. 本脚本只建框架表，不建任何 poll_* 业务表（业务结构见 02）。
--   2. 会 DROP 并重建 pollcz 的 sys_*/gen_*/qrtz_* 表，只用于全新部署。
--   3. sys_user.user_name 已按 v3.1 改为 varchar(64) + uk_user_name。
--   4. 默认账号：admin / ry / zzb，密码均为 admin123（首次登录请改）。
--   5. 若账号没有建库权限（1044），删掉下面 CREATE DATABASE 一行，
--      并在 DataGrip 左侧先选中 pollcz 再执行。
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

create database if not exists `pollcz` default character set utf8mb4 collate utf8mb4_general_ci;
use `pollcz`;
-- ------------------------------------------------------------
-- 来自 ry_20260417.sql
-- ------------------------------------------------------------
-- ----------------------------
-- 1、部门表
-- ----------------------------
drop table if exists sys_dept;
create table sys_dept (
  dept_id           bigint(20)      not null auto_increment    comment '部门id',
  parent_id         bigint(20)      default 0                  comment '父部门id',
  ancestors         varchar(50)     default ''                 comment '祖级列表',
  dept_name         varchar(30)     default ''                 comment '部门名称',
  order_num         int(4)          default 0                  comment '显示顺序',
  leader            varchar(20)     default null               comment '负责人',
  phone             varchar(11)     default null               comment '联系电话',
  email             varchar(50)     default null               comment '邮箱',
  status            char(1)         default '0'                comment '部门状态（0正常 1停用）',
  del_flag          char(1)         default '0'                comment '删除标志（0代表存在 2代表删除）',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time 	    datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  primary key (dept_id)
) engine=innodb auto_increment=200 comment = '部门表';

-- ----------------------------
-- 初始化-部门表数据
-- ----------------------------
insert into sys_dept values(100,  0,   '0',          '若依科技',   0, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(101,  100, '0,100',      '深圳总公司', 1, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(102,  100, '0,100',      '长沙分公司', 2, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(103,  101, '0,100,101',  '研发部门',   1, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(104,  101, '0,100,101',  '市场部门',   2, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(105,  101, '0,100,101',  '测试部门',   3, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(106,  101, '0,100,101',  '财务部门',   4, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(107,  101, '0,100,101',  '运维部门',   5, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(108,  102, '0,100,102',  '市场部门',   1, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);
insert into sys_dept values(109,  102, '0,100,102',  '财务部门',   2, '若依', '15888888888', 'ry@qq.com', '0', '0', 'admin', sysdate(), '', null);


-- ----------------------------
-- 2、用户信息表
-- ----------------------------
drop table if exists sys_user;
create table sys_user (
  user_id           bigint(20)      not null auto_increment    comment '用户ID',
  dept_id           bigint(20)      default null               comment '部门ID',
  user_name         varchar(64)     not null                   comment '用户账号（工号，= poll_user.gh）',
  nick_name         varchar(30)     not null                   comment '用户昵称',
  user_type         varchar(2)      default '00'               comment '用户类型（00系统用户）',
  email             varchar(50)     default ''                 comment '用户邮箱',
  phonenumber       varchar(11)     default ''                 comment '手机号码',
  sex               char(1)         default '0'                comment '用户性别（0男 1女 2未知）',
  avatar            varchar(100)    default ''                 comment '头像地址',
  password          varchar(100)    default ''                 comment '密码',
  status            char(1)         default '0'                comment '账号状态（0正常 1停用）',
  del_flag          char(1)         default '0'                comment '删除标志（0代表存在 2代表删除）',
  login_ip          varchar(128)    default ''                 comment '最后登录IP',
  login_date        datetime                                   comment '最后登录时间',
  pwd_update_date   datetime                                   comment '密码最后更新时间',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time       datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  remark            varchar(500)    default null               comment '备注',
  primary key (user_id),
  unique key uk_user_name (user_name)
) engine=innodb auto_increment=100 comment = '用户信息表';

-- ----------------------------
-- 初始化-用户信息表数据
-- ----------------------------
insert into sys_user values(1,  103, 'admin', '若依', '00', 'ry@163.com', '15888888888', '1', '', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', '127.0.0.1', sysdate(), sysdate(), 'admin', sysdate(), '', null, '管理员');
insert into sys_user values(2,  105, 'ry',    '若依', '00', 'ry@qq.com',  '15666666666', '1', '', '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2', '0', '0', '127.0.0.1', sysdate(), sysdate(), 'admin', sysdate(), '', null, '测试员');


-- ----------------------------
-- 3、岗位信息表
-- ----------------------------
drop table if exists sys_post;
create table sys_post
(
  post_id       bigint(20)      not null auto_increment    comment '岗位ID',
  post_code     varchar(64)     not null                   comment '岗位编码',
  post_name     varchar(50)     not null                   comment '岗位名称',
  post_sort     int(4)          not null                   comment '显示顺序',
  status        char(1)         not null                   comment '状态（0正常 1停用）',
  create_by     varchar(64)     default ''                 comment '创建者',
  create_time   datetime                                   comment '创建时间',
  update_by     varchar(64)     default ''			       comment '更新者',
  update_time   datetime                                   comment '更新时间',
  remark        varchar(500)    default null               comment '备注',
  primary key (post_id)
) engine=innodb comment = '岗位信息表';

-- ----------------------------
-- 初始化-岗位信息表数据
-- ----------------------------
insert into sys_post values(1, 'ceo',  '董事长',    1, '0', 'admin', sysdate(), '', null, '');
insert into sys_post values(2, 'se',   '项目经理',  2, '0', 'admin', sysdate(), '', null, '');
insert into sys_post values(3, 'hr',   '人力资源',  3, '0', 'admin', sysdate(), '', null, '');
insert into sys_post values(4, 'user', '普通员工',  4, '0', 'admin', sysdate(), '', null, '');


-- ----------------------------
-- 4、角色信息表
-- ----------------------------
drop table if exists sys_role;
create table sys_role (
  role_id              bigint(20)      not null auto_increment    comment '角色ID',
  role_name            varchar(30)     not null                   comment '角色名称',
  role_key             varchar(100)    not null                   comment '角色权限字符串',
  role_sort            int(4)          not null                   comment '显示顺序',
  data_scope           char(1)         default '1'                comment '数据范围（1：全部数据权限 2：自定数据权限 3：本部门数据权限 4：本部门及以下数据权限）',
  menu_check_strictly  tinyint(1)      default 1                  comment '菜单树选择项是否关联显示',
  dept_check_strictly  tinyint(1)      default 1                  comment '部门树选择项是否关联显示',
  status               char(1)         not null                   comment '角色状态（0正常 1停用）',
  del_flag             char(1)         default '0'                comment '删除标志（0代表存在 2代表删除）',
  create_by            varchar(64)     default ''                 comment '创建者',
  create_time          datetime                                   comment '创建时间',
  update_by            varchar(64)     default ''                 comment '更新者',
  update_time          datetime                                   comment '更新时间',
  remark               varchar(500)    default null               comment '备注',
  primary key (role_id)
) engine=innodb auto_increment=100 comment = '角色信息表';

-- ----------------------------
-- 初始化-角色信息表数据
-- ----------------------------
insert into sys_role values('1', '超级管理员',  'admin',  1, 1, 1, 1, '0', '0', 'admin', sysdate(), '', null, '超级管理员');
insert into sys_role values('2', '普通角色',    'common', 2, 2, 1, 1, '0', '0', 'admin', sysdate(), '', null, '普通角色');


-- ----------------------------
-- 5、菜单权限表
-- ----------------------------
drop table if exists sys_menu;
create table sys_menu (
  menu_id           bigint(20)      not null auto_increment    comment '菜单ID',
  menu_name         varchar(50)     not null                   comment '菜单名称',
  parent_id         bigint(20)      default 0                  comment '父菜单ID',
  order_num         int(4)          default 0                  comment '显示顺序',
  path              varchar(200)    default ''                 comment '路由地址',
  component         varchar(255)    default null               comment '组件路径',
  query             varchar(255)    default null               comment '路由参数',
  route_name        varchar(50)     default ''                 comment '路由名称',
  is_frame          int(1)          default 1                  comment '是否为外链（0是 1否）',
  is_cache          int(1)          default 0                  comment '是否缓存（0缓存 1不缓存）',
  menu_type         char(1)         default ''                 comment '菜单类型（M目录 C菜单 F按钮）',
  visible           char(1)         default 0                  comment '菜单状态（0显示 1隐藏）',
  status            char(1)         default 0                  comment '菜单状态（0正常 1停用）',
  perms             varchar(100)    default null               comment '权限标识',
  icon              varchar(100)    default '#'                comment '菜单图标',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time       datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  remark            varchar(500)    default ''                 comment '备注',
  primary key (menu_id)
) engine=innodb auto_increment=2000 comment = '菜单权限表';

-- ----------------------------
-- 初始化-菜单信息表数据
-- ----------------------------
-- 一级菜单
insert into sys_menu values('1', '系统管理', '0', '1', 'system',           null, '', '', 1, 0, 'M', '0', '0', '', 'system',   'admin', sysdate(), '', null, '系统管理目录');
insert into sys_menu values('2', '系统监控', '0', '2', 'monitor',          null, '', '', 1, 0, 'M', '0', '0', '', 'monitor',  'admin', sysdate(), '', null, '系统监控目录');
insert into sys_menu values('3', '系统工具', '0', '3', 'tool',             null, '', '', 1, 0, 'M', '0', '0', '', 'tool',     'admin', sysdate(), '', null, '系统工具目录');
insert into sys_menu values('4', '若依官网', '0', '4', 'http://ruoyi.vip', null, '', '', 0, 0, 'M', '0', '0', '', 'guide',    'admin', sysdate(), '', null, '若依官网地址');
-- 二级菜单
insert into sys_menu values('100',  '用户管理', '1',   '1', 'user',       'system/user/index',        '', '', 1, 0, 'C', '0', '0', 'system:user:list',        'user',          'admin', sysdate(), '', null, '用户管理菜单');
insert into sys_menu values('101',  '角色管理', '1',   '2', 'role',       'system/role/index',        '', '', 1, 0, 'C', '0', '0', 'system:role:list',        'peoples',       'admin', sysdate(), '', null, '角色管理菜单');
insert into sys_menu values('102',  '菜单管理', '1',   '3', 'menu',       'system/menu/index',        '', '', 1, 0, 'C', '0', '0', 'system:menu:list',        'tree-table',    'admin', sysdate(), '', null, '菜单管理菜单');
insert into sys_menu values('103',  '部门管理', '1',   '4', 'dept',       'system/dept/index',        '', '', 1, 0, 'C', '0', '0', 'system:dept:list',        'tree',          'admin', sysdate(), '', null, '部门管理菜单');
insert into sys_menu values('104',  '岗位管理', '1',   '5', 'post',       'system/post/index',        '', '', 1, 0, 'C', '0', '0', 'system:post:list',        'post',          'admin', sysdate(), '', null, '岗位管理菜单');
insert into sys_menu values('105',  '字典管理', '1',   '6', 'dict',       'system/dict/index',        '', '', 1, 0, 'C', '0', '0', 'system:dict:list',        'dict',          'admin', sysdate(), '', null, '字典管理菜单');
insert into sys_menu values('106',  '参数设置', '1',   '7', 'config',     'system/config/index',      '', '', 1, 0, 'C', '0', '0', 'system:config:list',      'edit',          'admin', sysdate(), '', null, '参数设置菜单');
insert into sys_menu values('107',  '通知公告', '1',   '8', 'notice',     'system/notice/index',      '', '', 1, 0, 'C', '0', '0', 'system:notice:list',      'message',       'admin', sysdate(), '', null, '通知公告菜单');
insert into sys_menu values('108',  '日志管理', '1',   '9', 'log',        '',                         '', '', 1, 0, 'M', '0', '0', '',                        'log',           'admin', sysdate(), '', null, '日志管理菜单');
insert into sys_menu values('109',  '在线用户', '2',   '1', 'online',     'monitor/online/index',     '', '', 1, 0, 'C', '0', '0', 'monitor:online:list',     'online',        'admin', sysdate(), '', null, '在线用户菜单');
insert into sys_menu values('110',  '定时任务', '2',   '2', 'job',        'monitor/job/index',        '', '', 1, 0, 'C', '0', '0', 'monitor:job:list',        'job',           'admin', sysdate(), '', null, '定时任务菜单');
insert into sys_menu values('111',  '数据监控', '2',   '3', 'druid',      'monitor/druid/index',      '', '', 1, 0, 'C', '0', '0', 'monitor:druid:list',      'druid',         'admin', sysdate(), '', null, '数据监控菜单');
insert into sys_menu values('112',  '服务监控', '2',   '4', 'server',     'monitor/server/index',     '', '', 1, 0, 'C', '0', '0', 'monitor:server:list',     'server',        'admin', sysdate(), '', null, '服务监控菜单');
insert into sys_menu values('113',  '缓存监控', '2',   '5', 'cache',      'monitor/cache/index',      '', '', 1, 0, 'C', '0', '0', 'monitor:cache:list',      'redis',         'admin', sysdate(), '', null, '缓存监控菜单');
insert into sys_menu values('114',  '缓存列表', '2',   '6', 'cacheList',  'monitor/cache/list',       '', '', 1, 0, 'C', '0', '0', 'monitor:cache:list',      'redis-list',    'admin', sysdate(), '', null, '缓存列表菜单');
insert into sys_menu values('115',  '表单构建', '3',   '1', 'build',      'tool/build/index',         '', '', 1, 0, 'C', '0', '0', 'tool:build:list',         'build',         'admin', sysdate(), '', null, '表单构建菜单');
insert into sys_menu values('116',  '代码生成', '3',   '2', 'gen',        'tool/gen/index',           '', '', 1, 0, 'C', '0', '0', 'tool:gen:list',           'code',          'admin', sysdate(), '', null, '代码生成菜单');
insert into sys_menu values('117',  '系统接口', '3',   '3', 'swagger',    'tool/swagger/index',       '', '', 1, 0, 'C', '0', '0', 'tool:swagger:list',       'swagger',       'admin', sysdate(), '', null, '系统接口菜单');
-- 三级菜单
insert into sys_menu values('500',  '操作日志', '108', '1', 'operlog',    'monitor/operlog/index',    '', '', 1, 0, 'C', '0', '0', 'monitor:operlog:list',    'form',          'admin', sysdate(), '', null, '操作日志菜单');
insert into sys_menu values('501',  '登录日志', '108', '2', 'logininfor', 'monitor/logininfor/index', '', '', 1, 0, 'C', '0', '0', 'monitor:logininfor:list', 'logininfor',    'admin', sysdate(), '', null, '登录日志菜单');
-- 用户管理按钮
insert into sys_menu values('1000', '用户查询', '100', '1',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1001', '用户新增', '100', '2',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1002', '用户修改', '100', '3',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1003', '用户删除', '100', '4',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:remove',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1004', '用户导出', '100', '5',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:export',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1005', '用户导入', '100', '6',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:import',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1006', '重置密码', '100', '7',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:user:resetPwd',       '#', 'admin', sysdate(), '', null, '');
-- 角色管理按钮
insert into sys_menu values('1007', '角色查询', '101', '1',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:role:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1008', '角色新增', '101', '2',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:role:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1009', '角色修改', '101', '3',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:role:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1010', '角色删除', '101', '4',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:role:remove',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1011', '角色导出', '101', '5',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:role:export',         '#', 'admin', sysdate(), '', null, '');
-- 菜单管理按钮
insert into sys_menu values('1012', '菜单查询', '102', '1',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:menu:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1013', '菜单新增', '102', '2',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:menu:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1014', '菜单修改', '102', '3',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:menu:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1015', '菜单删除', '102', '4',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:menu:remove',         '#', 'admin', sysdate(), '', null, '');
-- 部门管理按钮
insert into sys_menu values('1016', '部门查询', '103', '1',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:dept:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1017', '部门新增', '103', '2',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:dept:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1018', '部门修改', '103', '3',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:dept:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1019', '部门删除', '103', '4',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:dept:remove',         '#', 'admin', sysdate(), '', null, '');
-- 岗位管理按钮
insert into sys_menu values('1020', '岗位查询', '104', '1',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:post:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1021', '岗位新增', '104', '2',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:post:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1022', '岗位修改', '104', '3',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:post:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1023', '岗位删除', '104', '4',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:post:remove',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1024', '岗位导出', '104', '5',  '', '', '', '', 1, 0, 'F', '0', '0', 'system:post:export',         '#', 'admin', sysdate(), '', null, '');
-- 字典管理按钮
insert into sys_menu values('1025', '字典查询', '105', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:dict:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1026', '字典新增', '105', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:dict:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1027', '字典修改', '105', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:dict:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1028', '字典删除', '105', '4', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:dict:remove',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1029', '字典导出', '105', '5', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:dict:export',         '#', 'admin', sysdate(), '', null, '');
-- 参数设置按钮
insert into sys_menu values('1030', '参数查询', '106', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:config:query',        '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1031', '参数新增', '106', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:config:add',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1032', '参数修改', '106', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:config:edit',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1033', '参数删除', '106', '4', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:config:remove',       '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1034', '参数导出', '106', '5', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:config:export',       '#', 'admin', sysdate(), '', null, '');
-- 通知公告按钮
insert into sys_menu values('1035', '公告查询', '107', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:notice:query',        '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1036', '公告新增', '107', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:notice:add',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1037', '公告修改', '107', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:notice:edit',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1038', '公告删除', '107', '4', '#', '', '', '', 1, 0, 'F', '0', '0', 'system:notice:remove',       '#', 'admin', sysdate(), '', null, '');
-- 操作日志按钮
insert into sys_menu values('1039', '操作查询', '500', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:operlog:query',      '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1040', '操作删除', '500', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:operlog:remove',     '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1041', '日志导出', '500', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:operlog:export',     '#', 'admin', sysdate(), '', null, '');
-- 登录日志按钮
insert into sys_menu values('1042', '登录查询', '501', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:logininfor:query',   '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1043', '登录删除', '501', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:logininfor:remove',  '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1044', '日志导出', '501', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:logininfor:export',  '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1045', '账户解锁', '501', '4', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:logininfor:unlock',  '#', 'admin', sysdate(), '', null, '');
-- 在线用户按钮
insert into sys_menu values('1046', '在线查询', '109', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:online:query',       '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1047', '批量强退', '109', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:online:batchLogout', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1048', '单条强退', '109', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:online:forceLogout', '#', 'admin', sysdate(), '', null, '');
-- 定时任务按钮
insert into sys_menu values('1049', '任务查询', '110', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:job:query',          '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1050', '任务新增', '110', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:job:add',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1051', '任务修改', '110', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:job:edit',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1052', '任务删除', '110', '4', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:job:remove',         '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1053', '状态修改', '110', '5', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:job:changeStatus',   '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1054', '任务导出', '110', '6', '#', '', '', '', 1, 0, 'F', '0', '0', 'monitor:job:export',         '#', 'admin', sysdate(), '', null, '');
-- 代码生成按钮
insert into sys_menu values('1055', '生成查询', '116', '1', '#', '', '', '', 1, 0, 'F', '0', '0', 'tool:gen:query',             '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1056', '生成修改', '116', '2', '#', '', '', '', 1, 0, 'F', '0', '0', 'tool:gen:edit',              '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1057', '生成删除', '116', '3', '#', '', '', '', 1, 0, 'F', '0', '0', 'tool:gen:remove',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1058', '导入代码', '116', '4', '#', '', '', '', 1, 0, 'F', '0', '0', 'tool:gen:import',            '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1059', '预览代码', '116', '5', '#', '', '', '', 1, 0, 'F', '0', '0', 'tool:gen:preview',           '#', 'admin', sysdate(), '', null, '');
insert into sys_menu values('1060', '生成代码', '116', '6', '#', '', '', '', 1, 0, 'F', '0', '0', 'tool:gen:code',              '#', 'admin', sysdate(), '', null, '');


-- ----------------------------
-- 6、用户和角色关联表  用户N-1角色
-- ----------------------------
drop table if exists sys_user_role;
create table sys_user_role (
  user_id   bigint(20) not null comment '用户ID',
  role_id   bigint(20) not null comment '角色ID',
  primary key(user_id, role_id)
) engine=innodb comment = '用户和角色关联表';

-- ----------------------------
-- 初始化-用户和角色关联表数据
-- ----------------------------
insert into sys_user_role values ('1', '1');
insert into sys_user_role values ('2', '2');


-- ----------------------------
-- 7、角色和菜单关联表  角色1-N菜单
-- ----------------------------
drop table if exists sys_role_menu;
create table sys_role_menu (
  role_id   bigint(20) not null comment '角色ID',
  menu_id   bigint(20) not null comment '菜单ID',
  primary key(role_id, menu_id)
) engine=innodb comment = '角色和菜单关联表';

-- ----------------------------
-- 初始化-角色和菜单关联表数据
-- ----------------------------
insert into sys_role_menu values ('2', '1');
insert into sys_role_menu values ('2', '2');
insert into sys_role_menu values ('2', '3');
insert into sys_role_menu values ('2', '4');
insert into sys_role_menu values ('2', '100');
insert into sys_role_menu values ('2', '101');
insert into sys_role_menu values ('2', '102');
insert into sys_role_menu values ('2', '103');
insert into sys_role_menu values ('2', '104');
insert into sys_role_menu values ('2', '105');
insert into sys_role_menu values ('2', '106');
insert into sys_role_menu values ('2', '107');
insert into sys_role_menu values ('2', '108');
insert into sys_role_menu values ('2', '109');
insert into sys_role_menu values ('2', '110');
insert into sys_role_menu values ('2', '111');
insert into sys_role_menu values ('2', '112');
insert into sys_role_menu values ('2', '113');
insert into sys_role_menu values ('2', '114');
insert into sys_role_menu values ('2', '115');
insert into sys_role_menu values ('2', '116');
insert into sys_role_menu values ('2', '117');
insert into sys_role_menu values ('2', '500');
insert into sys_role_menu values ('2', '501');
insert into sys_role_menu values ('2', '1000');
insert into sys_role_menu values ('2', '1001');
insert into sys_role_menu values ('2', '1002');
insert into sys_role_menu values ('2', '1003');
insert into sys_role_menu values ('2', '1004');
insert into sys_role_menu values ('2', '1005');
insert into sys_role_menu values ('2', '1006');
insert into sys_role_menu values ('2', '1007');
insert into sys_role_menu values ('2', '1008');
insert into sys_role_menu values ('2', '1009');
insert into sys_role_menu values ('2', '1010');
insert into sys_role_menu values ('2', '1011');
insert into sys_role_menu values ('2', '1012');
insert into sys_role_menu values ('2', '1013');
insert into sys_role_menu values ('2', '1014');
insert into sys_role_menu values ('2', '1015');
insert into sys_role_menu values ('2', '1016');
insert into sys_role_menu values ('2', '1017');
insert into sys_role_menu values ('2', '1018');
insert into sys_role_menu values ('2', '1019');
insert into sys_role_menu values ('2', '1020');
insert into sys_role_menu values ('2', '1021');
insert into sys_role_menu values ('2', '1022');
insert into sys_role_menu values ('2', '1023');
insert into sys_role_menu values ('2', '1024');
insert into sys_role_menu values ('2', '1025');
insert into sys_role_menu values ('2', '1026');
insert into sys_role_menu values ('2', '1027');
insert into sys_role_menu values ('2', '1028');
insert into sys_role_menu values ('2', '1029');
insert into sys_role_menu values ('2', '1030');
insert into sys_role_menu values ('2', '1031');
insert into sys_role_menu values ('2', '1032');
insert into sys_role_menu values ('2', '1033');
insert into sys_role_menu values ('2', '1034');
insert into sys_role_menu values ('2', '1035');
insert into sys_role_menu values ('2', '1036');
insert into sys_role_menu values ('2', '1037');
insert into sys_role_menu values ('2', '1038');
insert into sys_role_menu values ('2', '1039');
insert into sys_role_menu values ('2', '1040');
insert into sys_role_menu values ('2', '1041');
insert into sys_role_menu values ('2', '1042');
insert into sys_role_menu values ('2', '1043');
insert into sys_role_menu values ('2', '1044');
insert into sys_role_menu values ('2', '1045');
insert into sys_role_menu values ('2', '1046');
insert into sys_role_menu values ('2', '1047');
insert into sys_role_menu values ('2', '1048');
insert into sys_role_menu values ('2', '1049');
insert into sys_role_menu values ('2', '1050');
insert into sys_role_menu values ('2', '1051');
insert into sys_role_menu values ('2', '1052');
insert into sys_role_menu values ('2', '1053');
insert into sys_role_menu values ('2', '1054');
insert into sys_role_menu values ('2', '1055');
insert into sys_role_menu values ('2', '1056');
insert into sys_role_menu values ('2', '1057');
insert into sys_role_menu values ('2', '1058');
insert into sys_role_menu values ('2', '1059');
insert into sys_role_menu values ('2', '1060');

-- ----------------------------
-- 8、角色和部门关联表  角色1-N部门
-- ----------------------------
drop table if exists sys_role_dept;
create table sys_role_dept (
  role_id   bigint(20) not null comment '角色ID',
  dept_id   bigint(20) not null comment '部门ID',
  primary key(role_id, dept_id)
) engine=innodb comment = '角色和部门关联表';

-- ----------------------------
-- 初始化-角色和部门关联表数据
-- ----------------------------
insert into sys_role_dept values ('2', '100');
insert into sys_role_dept values ('2', '101');
insert into sys_role_dept values ('2', '105');


-- ----------------------------
-- 9、用户与岗位关联表  用户1-N岗位
-- ----------------------------
drop table if exists sys_user_post;
create table sys_user_post
(
  user_id   bigint(20) not null comment '用户ID',
  post_id   bigint(20) not null comment '岗位ID',
  primary key (user_id, post_id)
) engine=innodb comment = '用户与岗位关联表';

-- ----------------------------
-- 初始化-用户与岗位关联表数据
-- ----------------------------
insert into sys_user_post values ('1', '1');
insert into sys_user_post values ('2', '2');


-- ----------------------------
-- 10、操作日志记录
-- ----------------------------
drop table if exists sys_oper_log;
create table sys_oper_log (
  oper_id           bigint(20)      not null auto_increment    comment '日志主键',
  title             varchar(50)     default ''                 comment '模块标题',
  business_type     int(2)          default 0                  comment '业务类型（0其它 1新增 2修改 3删除）',
  method            varchar(200)    default ''                 comment '方法名称',
  request_method    varchar(10)     default ''                 comment '请求方式',
  operator_type     int(1)          default 0                  comment '操作类别（0其它 1后台用户 2手机端用户）',
  oper_name         varchar(50)     default ''                 comment '操作人员',
  dept_name         varchar(50)     default ''                 comment '部门名称',
  oper_url          varchar(255)    default ''                 comment '请求URL',
  oper_ip           varchar(128)    default ''                 comment '主机地址',
  oper_location     varchar(255)    default ''                 comment '操作地点',
  oper_param        varchar(2000)   default ''                 comment '请求参数',
  json_result       varchar(2000)   default ''                 comment '返回参数',
  status            int(1)          default 0                  comment '操作状态（0正常 1异常）',
  error_msg         varchar(2000)   default ''                 comment '错误消息',
  oper_time         datetime                                   comment '操作时间',
  cost_time         bigint(20)      default 0                  comment '消耗时间',
  primary key (oper_id),
  key idx_sys_oper_log_bt (business_type),
  key idx_sys_oper_log_s  (status),
  key idx_sys_oper_log_ot (oper_time)
) engine=innodb auto_increment=100 comment = '操作日志记录';


-- ----------------------------
-- 11、字典类型表
-- ----------------------------
drop table if exists sys_dict_type;
create table sys_dict_type
(
  dict_id          bigint(20)      not null auto_increment    comment '字典主键',
  dict_name        varchar(100)    default ''                 comment '字典名称',
  dict_type        varchar(100)    default ''                 comment '字典类型',
  status           char(1)         default '0'                comment '状态（0正常 1停用）',
  create_by        varchar(64)     default ''                 comment '创建者',
  create_time      datetime                                   comment '创建时间',
  update_by        varchar(64)     default ''                 comment '更新者',
  update_time      datetime                                   comment '更新时间',
  remark           varchar(500)    default null               comment '备注',
  primary key (dict_id),
  unique (dict_type)
) engine=innodb auto_increment=100 comment = '字典类型表';

insert into sys_dict_type values(1,  '用户性别', 'sys_user_sex',        '0', 'admin', sysdate(), '', null, '用户性别列表');
insert into sys_dict_type values(2,  '菜单状态', 'sys_show_hide',       '0', 'admin', sysdate(), '', null, '菜单状态列表');
insert into sys_dict_type values(3,  '系统开关', 'sys_normal_disable',  '0', 'admin', sysdate(), '', null, '系统开关列表');
insert into sys_dict_type values(4,  '任务状态', 'sys_job_status',      '0', 'admin', sysdate(), '', null, '任务状态列表');
insert into sys_dict_type values(5,  '任务分组', 'sys_job_group',       '0', 'admin', sysdate(), '', null, '任务分组列表');
insert into sys_dict_type values(6,  '系统是否', 'sys_yes_no',          '0', 'admin', sysdate(), '', null, '系统是否列表');
insert into sys_dict_type values(7,  '通知类型', 'sys_notice_type',     '0', 'admin', sysdate(), '', null, '通知类型列表');
insert into sys_dict_type values(8,  '通知状态', 'sys_notice_status',   '0', 'admin', sysdate(), '', null, '通知状态列表');
insert into sys_dict_type values(9,  '操作类型', 'sys_oper_type',       '0', 'admin', sysdate(), '', null, '操作类型列表');
insert into sys_dict_type values(10, '系统状态', 'sys_common_status',   '0', 'admin', sysdate(), '', null, '登录状态列表');


-- ----------------------------
-- 12、字典数据表
-- ----------------------------
drop table if exists sys_dict_data;
create table sys_dict_data
(
  dict_code        bigint(20)      not null auto_increment    comment '字典编码',
  dict_sort        int(4)          default 0                  comment '字典排序',
  dict_label       varchar(100)    default ''                 comment '字典标签',
  dict_value       varchar(100)    default ''                 comment '字典键值',
  dict_type        varchar(100)    default ''                 comment '字典类型',
  css_class        varchar(100)    default null               comment '样式属性（其他样式扩展）',
  list_class       varchar(100)    default null               comment '表格回显样式',
  is_default       char(1)         default 'N'                comment '是否默认（Y是 N否）',
  status           char(1)         default '0'                comment '状态（0正常 1停用）',
  create_by        varchar(64)     default ''                 comment '创建者',
  create_time      datetime                                   comment '创建时间',
  update_by        varchar(64)     default ''                 comment '更新者',
  update_time      datetime                                   comment '更新时间',
  remark           varchar(500)    default null               comment '备注',
  primary key (dict_code)
) engine=innodb auto_increment=100 comment = '字典数据表';

insert into sys_dict_data values(1,  1,  '男',       '0',       'sys_user_sex',        '',   '',        'Y', '0', 'admin', sysdate(), '', null, '性别男');
insert into sys_dict_data values(2,  2,  '女',       '1',       'sys_user_sex',        '',   '',        'N', '0', 'admin', sysdate(), '', null, '性别女');
insert into sys_dict_data values(3,  3,  '未知',     '2',       'sys_user_sex',        '',   '',        'N', '0', 'admin', sysdate(), '', null, '性别未知');
insert into sys_dict_data values(4,  1,  '显示',     '0',       'sys_show_hide',       '',   'primary', 'Y', '0', 'admin', sysdate(), '', null, '显示菜单');
insert into sys_dict_data values(5,  2,  '隐藏',     '1',       'sys_show_hide',       '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '隐藏菜单');
insert into sys_dict_data values(6,  1,  '正常',     '0',       'sys_normal_disable',  '',   'primary', 'Y', '0', 'admin', sysdate(), '', null, '正常状态');
insert into sys_dict_data values(7,  2,  '停用',     '1',       'sys_normal_disable',  '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '停用状态');
insert into sys_dict_data values(8,  1,  '正常',     '0',       'sys_job_status',      '',   'primary', 'Y', '0', 'admin', sysdate(), '', null, '正常状态');
insert into sys_dict_data values(9,  2,  '暂停',     '1',       'sys_job_status',      '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '停用状态');
insert into sys_dict_data values(10, 1,  '默认',     'DEFAULT', 'sys_job_group',       '',   '',        'Y', '0', 'admin', sysdate(), '', null, '默认分组');
insert into sys_dict_data values(11, 2,  '系统',     'SYSTEM',  'sys_job_group',       '',   '',        'N', '0', 'admin', sysdate(), '', null, '系统分组');
insert into sys_dict_data values(12, 1,  '是',       'Y',       'sys_yes_no',          '',   'primary', 'Y', '0', 'admin', sysdate(), '', null, '系统默认是');
insert into sys_dict_data values(13, 2,  '否',       'N',       'sys_yes_no',          '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '系统默认否');
insert into sys_dict_data values(14, 1,  '通知',     '1',       'sys_notice_type',     '',   'warning', 'Y', '0', 'admin', sysdate(), '', null, '通知');
insert into sys_dict_data values(15, 2,  '公告',     '2',       'sys_notice_type',     '',   'success', 'N', '0', 'admin', sysdate(), '', null, '公告');
insert into sys_dict_data values(16, 1,  '正常',     '0',       'sys_notice_status',   '',   'primary', 'Y', '0', 'admin', sysdate(), '', null, '正常状态');
insert into sys_dict_data values(17, 2,  '关闭',     '1',       'sys_notice_status',   '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '关闭状态');
insert into sys_dict_data values(18, 99, '其他',     '0',       'sys_oper_type',       '',   'info',    'N', '0', 'admin', sysdate(), '', null, '其他操作');
insert into sys_dict_data values(19, 1,  '新增',     '1',       'sys_oper_type',       '',   'info',    'N', '0', 'admin', sysdate(), '', null, '新增操作');
insert into sys_dict_data values(20, 2,  '修改',     '2',       'sys_oper_type',       '',   'info',    'N', '0', 'admin', sysdate(), '', null, '修改操作');
insert into sys_dict_data values(21, 3,  '删除',     '3',       'sys_oper_type',       '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '删除操作');
insert into sys_dict_data values(22, 4,  '授权',     '4',       'sys_oper_type',       '',   'primary', 'N', '0', 'admin', sysdate(), '', null, '授权操作');
insert into sys_dict_data values(23, 5,  '导出',     '5',       'sys_oper_type',       '',   'warning', 'N', '0', 'admin', sysdate(), '', null, '导出操作');
insert into sys_dict_data values(24, 6,  '导入',     '6',       'sys_oper_type',       '',   'warning', 'N', '0', 'admin', sysdate(), '', null, '导入操作');
insert into sys_dict_data values(25, 7,  '强退',     '7',       'sys_oper_type',       '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '强退操作');
insert into sys_dict_data values(26, 8,  '生成代码', '8',       'sys_oper_type',       '',   'warning', 'N', '0', 'admin', sysdate(), '', null, '生成操作');
insert into sys_dict_data values(27, 9,  '清空数据', '9',       'sys_oper_type',       '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '清空操作');
insert into sys_dict_data values(28, 1,  '成功',     '0',       'sys_common_status',   '',   'primary', 'N', '0', 'admin', sysdate(), '', null, '正常状态');
insert into sys_dict_data values(29, 2,  '失败',     '1',       'sys_common_status',   '',   'danger',  'N', '0', 'admin', sysdate(), '', null, '停用状态');


-- ----------------------------
-- 13、参数配置表
-- ----------------------------
drop table if exists sys_config;
create table sys_config (
  config_id         int(5)          not null auto_increment    comment '参数主键',
  config_name       varchar(100)    default ''                 comment '参数名称',
  config_key        varchar(100)    default ''                 comment '参数键名',
  config_value      varchar(500)    default ''                 comment '参数键值',
  config_type       char(1)         default 'N'                comment '系统内置（Y是 N否）',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time       datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  remark            varchar(500)    default null               comment '备注',
  primary key (config_id)
) engine=innodb auto_increment=100 comment = '参数配置表';

insert into sys_config values(1, '主框架页-默认皮肤样式名称',     'sys.index.skinName',               'skin-blue',     'Y', 'admin', sysdate(), '', null, '蓝色 skin-blue、绿色 skin-green、紫色 skin-purple、红色 skin-red、黄色 skin-yellow' );
insert into sys_config values(2, '用户管理-账号初始密码',         'sys.user.initPassword',            '123456',        'Y', 'admin', sysdate(), '', null, '初始化密码 123456' );
insert into sys_config values(3, '主框架页-侧边栏主题',           'sys.index.sideTheme',              'theme-dark',    'Y', 'admin', sysdate(), '', null, '深色主题theme-dark，浅色主题theme-light' );
insert into sys_config values(4, '账号自助-验证码开关',           'sys.account.captchaEnabled',       'true',          'Y', 'admin', sysdate(), '', null, '是否开启验证码功能（true开启，false关闭）');
insert into sys_config values(5, '账号自助-是否开启用户注册功能', 'sys.account.registerUser',         'false',         'Y', 'admin', sysdate(), '', null, '是否开启注册用户功能（true开启，false关闭）');
insert into sys_config values(6, '用户登录-黑名单列表',           'sys.login.blackIPList',            '',              'Y', 'admin', sysdate(), '', null, '设置登录IP黑名单限制，多个匹配项以;分隔，支持匹配（*通配、网段）');
insert into sys_config values(7, '用户管理-初始密码修改策略',     'sys.account.initPasswordModify',   '1',             'Y', 'admin', sysdate(), '', null, '0：初始密码修改策略关闭，没有任何提示，1：提醒用户，如果未修改初始密码，则在登录时就会提醒修改密码对话框');
insert into sys_config values(8, '用户管理-账号密码更新周期',     'sys.account.passwordValidateDays', '0',             'Y', 'admin', sysdate(), '', null, '密码更新周期（填写数字，数据初始化值为0不限制，若修改必须为大于0小于365的正整数），如果超过这个周期登录系统时，则在登录时就会提醒修改密码对话框');
insert into sys_config values(9, '用户管理-密码字符范围',         'sys.account.chrtype',              '0',             'Y', 'admin', sysdate(), '', null, '默认任意字符范围，0任意（密码可以输入任意字符），1数字（密码只能为0-9数字），2英文字母（密码只能为a-z和A-Z字母），3字母和数字（密码必须包含字母，数字）,4字母数字和特殊字符（目前支持的特殊字符包括：~!@#$%^&*()-=_+）');


-- ----------------------------
-- 14、系统访问记录
-- ----------------------------
drop table if exists sys_logininfor;
create table sys_logininfor (
  info_id        bigint(20)     not null auto_increment   comment '访问ID',
  user_name      varchar(50)    default ''                comment '用户账号',
  ipaddr         varchar(128)   default ''                comment '登录IP地址',
  login_location varchar(255)   default ''                comment '登录地点',
  browser        varchar(50)    default ''                comment '浏览器类型',
  os             varchar(50)    default ''                comment '操作系统',
  status         char(1)        default '0'               comment '登录状态（0成功 1失败）',
  msg            varchar(255)   default ''                comment '提示消息',
  login_time     datetime                                 comment '访问时间',
  primary key (info_id),
  key idx_sys_logininfor_s  (status),
  key idx_sys_logininfor_lt (login_time)
) engine=innodb auto_increment=100 comment = '系统访问记录';


-- ----------------------------
-- 15、定时任务调度表
-- ----------------------------
drop table if exists sys_job;
create table sys_job (
  job_id              bigint(20)    not null auto_increment    comment '任务ID',
  job_name            varchar(64)   default ''                 comment '任务名称',
  job_group           varchar(64)   default 'DEFAULT'          comment '任务组名',
  invoke_target       varchar(500)  not null                   comment '调用目标字符串',
  cron_expression     varchar(255)  default ''                 comment 'cron执行表达式',
  misfire_policy      varchar(20)   default '3'                comment '计划执行错误策略（1立即执行 2执行一次 3放弃执行）',
  concurrent          char(1)       default '1'                comment '是否并发执行（0允许 1禁止）',
  status              char(1)       default '0'                comment '状态（0正常 1暂停）',
  create_by           varchar(64)   default ''                 comment '创建者',
  create_time         datetime                                 comment '创建时间',
  update_by           varchar(64)   default ''                 comment '更新者',
  update_time         datetime                                 comment '更新时间',
  remark              varchar(500)  default ''                 comment '备注信息',
  primary key (job_id, job_name, job_group)
) engine=innodb auto_increment=100 comment = '定时任务调度表';

insert into sys_job values(1, '系统默认（无参）', 'DEFAULT', 'ryTask.ryNoParams',        '0/10 * * * * ?', '3', '1', '1', 'admin', sysdate(), '', null, '');
insert into sys_job values(2, '系统默认（有参）', 'DEFAULT', 'ryTask.ryParams(\'ry\')',  '0/15 * * * * ?', '3', '1', '1', 'admin', sysdate(), '', null, '');
insert into sys_job values(3, '系统默认（多参）', 'DEFAULT', 'ryTask.ryMultipleParams(\'ry\', true, 2000L, 316.50D, 100)',  '0/20 * * * * ?', '3', '1', '1', 'admin', sysdate(), '', null, '');


-- ----------------------------
-- 16、定时任务调度日志表
-- ----------------------------
drop table if exists sys_job_log;
create table sys_job_log (
  job_log_id          bigint(20)     not null auto_increment    comment '任务日志ID',
  job_name            varchar(64)    not null                   comment '任务名称',
  job_group           varchar(64)    not null                   comment '任务组名',
  invoke_target       varchar(500)   not null                   comment '调用目标字符串',
  job_message         varchar(500)                              comment '日志信息',
  status              char(1)        default '0'                comment '执行状态（0正常 1失败）',
  exception_info      varchar(2000)  default ''                 comment '异常信息',
  start_time          datetime                                  comment '执行开始时间',
  end_time            datetime                                  comment '执行结束时间',
  create_time         datetime                                  comment '创建时间',
  primary key (job_log_id)
) engine=innodb comment = '定时任务调度日志表';


-- ----------------------------
-- 17、通知公告表
-- ----------------------------
drop table if exists sys_notice;
create table sys_notice (
  notice_id         int(4)          not null auto_increment    comment '公告ID',
  notice_title      varchar(50)     not null                   comment '公告标题',
  notice_type       char(1)         not null                   comment '公告类型（1通知 2公告）',
  notice_content    longblob        default null               comment '公告内容',
  status            char(1)         default '0'                comment '公告状态（0正常 1关闭）',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time       datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  remark            varchar(255)    default null               comment '备注',
  primary key (notice_id)
) engine=innodb auto_increment=10 comment = '通知公告表';

-- ----------------------------
-- 初始化-公告信息表数据
-- ----------------------------
insert into sys_notice values('1', '温馨提醒：2018-07-01 若依新版本发布啦', '2', '新版本内容', '0', 'admin', sysdate(), '', null, '管理员');
insert into sys_notice values('2', '维护通知：2018-07-01 若依系统凌晨维护', '1', '维护内容',   '0', 'admin', sysdate(), '', null, '管理员');
insert into sys_notice values('3', '若依开源框架介绍', '1', '<p><span style=\"color: rgb(230, 0, 0);\">项目介绍</span></p><p><font color=\"#333333\">RuoYi开源项目是为企业用户定制的后台脚手架框架，为企业打造的一站式解决方案，降低企业开发成本，提升开发效率。主要包括用户管理、角色管理、部门管理、菜单管理、参数管理、字典管理、</font><span style=\"color: rgb(51, 51, 51);\">岗位管理</span><span style=\"color: rgb(51, 51, 51);\">、定时任务</span><span style=\"color: rgb(51, 51, 51);\">、</span><span style=\"color: rgb(51, 51, 51);\">服务监控、登录日志、操作日志、代码生成等功能。其中，还支持多数据源、数据权限、国际化、Redis缓存、Docker部署、滑动验证码、第三方认证登录、分布式事务、</span><font color=\"#333333\">分布式文件存储</font><span style=\"color: rgb(51, 51, 51);\">、分库分表处理等技术特点。</span></p><p><img src=\"https://foruda.gitee.com/images/1773931848342439032/a4d22313_1815095.png\" style=\"width: 64px;\"><br></p><p><span style=\"color: rgb(230, 0, 0);\">官网及演示</span></p><p><span style=\"color: rgb(51, 51, 51);\">若依官网地址：&nbsp;</span><a href=\"http://ruoyi.vip\" target=\"_blank\">http://ruoyi.vip</a><a href=\"http://ruoyi.vip\" target=\"_blank\"></a></p><p><span style=\"color: rgb(51, 51, 51);\">若依文档地址：&nbsp;</span><a href=\"http://doc.ruoyi.vip\" target=\"_blank\">http://doc.ruoyi.vip</a><br></p><p><span style=\"color: rgb(51, 51, 51);\">演示地址【不分离版】：&nbsp;</span><a href=\"http://demo.ruoyi.vip\" target=\"_blank\">http://demo.ruoyi.vip</a></p><p><span style=\"color: rgb(51, 51, 51);\">演示地址【分离版本】：&nbsp;</span><a href=\"http://vue.ruoyi.vip\" target=\"_blank\">http://vue.ruoyi.vip</a></p><p><span style=\"color: rgb(51, 51, 51);\">演示地址【微服务版】：&nbsp;</span><a href=\"http://cloud.ruoyi.vip\" target=\"_blank\">http://cloud.ruoyi.vip</a></p><p><span style=\"color: rgb(51, 51, 51);\">演示地址【移动端版】：&nbsp;</span><a href=\"http://h5.ruoyi.vip\" target=\"_blank\">http://h5.ruoyi.vip</a></p><p><br style=\"color: rgb(48, 49, 51); font-family: &quot;Helvetica Neue&quot;, Helvetica, Arial, sans-serif; font-size: 12px;\"></p>', '0', 'admin', sysdate(), '', null, '管理员');


-- ----------------------------
-- 18、公告已读记录表
-- ----------------------------
drop table if exists sys_notice_read;
create table sys_notice_read (
  read_id          bigint(20)       not null auto_increment    comment '已读主键',
  notice_id        int(4)           not null                   comment '公告id',
  user_id          bigint(20)       not null                   comment '用户id',
  read_time        datetime         not null                   comment '阅读时间',
  primary key (read_id),
  unique key uk_user_notice (user_id, notice_id)   comment '同一用户同一公告只记录一次'
) engine=innodb auto_increment=1 comment='公告已读记录表';


-- ----------------------------
-- 19、代码生成业务表
-- ----------------------------
drop table if exists gen_table;
create table gen_table (
  table_id          bigint(20)      not null auto_increment    comment '编号',
  table_name        varchar(200)    default ''                 comment '表名称',
  table_comment     varchar(500)    default ''                 comment '表描述',
  sub_table_name    varchar(64)     default null               comment '关联子表的表名',
  sub_table_fk_name varchar(64)     default null               comment '子表关联的外键名',
  class_name        varchar(100)    default ''                 comment '实体类名称',
  tpl_category      varchar(200)    default 'crud'             comment '使用的模板（crud单表操作 tree树表操作）',
  tpl_web_type      varchar(30)     default ''                 comment '前端模板类型（element-ui模版 element-plus模版）',
  package_name      varchar(100)                               comment '生成包路径',
  module_name       varchar(30)                                comment '生成模块名',
  business_name     varchar(30)                                comment '生成业务名',
  function_name     varchar(50)                                comment '生成功能名',
  function_author   varchar(50)                                comment '生成功能作者',
  form_col_num      int(1)          default 1                  comment '表单布局（单列 双列 三列）',
  gen_type          char(1)         default '0'                comment '生成代码方式（0zip压缩包 1自定义路径）',
  gen_path          varchar(200)    default '/'                comment '生成路径（不填默认项目路径）',
  options           varchar(1000)                              comment '其它生成选项',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time 	    datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  remark            varchar(500)    default null               comment '备注',
  primary key (table_id)
) engine=innodb auto_increment=1 comment = '代码生成业务表';


-- ----------------------------
-- 20、代码生成业务表字段
-- ----------------------------
drop table if exists gen_table_column;
create table gen_table_column (
  column_id         bigint(20)      not null auto_increment    comment '编号',
  table_id          bigint(20)                                 comment '归属表编号',
  column_name       varchar(200)                               comment '列名称',
  column_comment    varchar(500)                               comment '列描述',
  column_type       varchar(100)                               comment '列类型',
  java_type         varchar(500)                               comment 'JAVA类型',
  java_field        varchar(200)                               comment 'JAVA字段名',
  is_pk             char(1)                                    comment '是否主键（1是）',
  is_increment      char(1)                                    comment '是否自增（1是）',
  is_required       char(1)                                    comment '是否必填（1是）',
  is_insert         char(1)                                    comment '是否为插入字段（1是）',
  is_edit           char(1)                                    comment '是否编辑字段（1是）',
  is_list           char(1)                                    comment '是否列表字段（1是）',
  is_query          char(1)                                    comment '是否查询字段（1是）',
  query_type        varchar(200)    default 'EQ'               comment '查询方式（等于、不等于、大于、小于、范围）',
  html_type         varchar(200)                               comment '显示类型（文本框、文本域、下拉框、复选框、单选框、日期控件）',
  dict_type         varchar(200)    default ''                 comment '字典类型',
  sort              int                                        comment '排序',
  create_by         varchar(64)     default ''                 comment '创建者',
  create_time 	    datetime                                   comment '创建时间',
  update_by         varchar(64)     default ''                 comment '更新者',
  update_time       datetime                                   comment '更新时间',
  primary key (column_id)
) engine=innodb auto_increment=1 comment = '代码生成业务表字段';

-- ------------------------------------------------------------
-- 来自 quartz.sql
-- ------------------------------------------------------------
DROP TABLE IF EXISTS QRTZ_FIRED_TRIGGERS;
DROP TABLE IF EXISTS QRTZ_PAUSED_TRIGGER_GRPS;
DROP TABLE IF EXISTS QRTZ_SCHEDULER_STATE;
DROP TABLE IF EXISTS QRTZ_LOCKS;
DROP TABLE IF EXISTS QRTZ_SIMPLE_TRIGGERS;
DROP TABLE IF EXISTS QRTZ_SIMPROP_TRIGGERS;
DROP TABLE IF EXISTS QRTZ_CRON_TRIGGERS;
DROP TABLE IF EXISTS QRTZ_BLOB_TRIGGERS;
DROP TABLE IF EXISTS QRTZ_TRIGGERS;
DROP TABLE IF EXISTS QRTZ_JOB_DETAILS;
DROP TABLE IF EXISTS QRTZ_CALENDARS;

-- ----------------------------
-- 1、存储每一个已配置的 jobDetail 的详细信息
-- ----------------------------
create table QRTZ_JOB_DETAILS (
    sched_name           varchar(120)    not null            comment '调度名称',
    job_name             varchar(200)    not null            comment '任务名称',
    job_group            varchar(200)    not null            comment '任务组名',
    description          varchar(250)    null                comment '相关介绍',
    job_class_name       varchar(250)    not null            comment '执行任务类名称',
    is_durable           varchar(1)      not null            comment '是否持久化',
    is_nonconcurrent     varchar(1)      not null            comment '是否并发',
    is_update_data       varchar(1)      not null            comment '是否更新数据',
    requests_recovery    varchar(1)      not null            comment '是否接受恢复执行',
    job_data             blob            null                comment '存放持久化job对象',
    primary key (sched_name, job_name, job_group)
) engine=innodb comment = '任务详细信息表';

-- ----------------------------
-- 2、 存储已配置的 Trigger 的信息
-- ----------------------------
create table QRTZ_TRIGGERS (
    sched_name           varchar(120)    not null            comment '调度名称',
    trigger_name         varchar(200)    not null            comment '触发器的名字',
    trigger_group        varchar(200)    not null            comment '触发器所属组的名字',
    job_name             varchar(200)    not null            comment 'qrtz_job_details表job_name的外键',
    job_group            varchar(200)    not null            comment 'qrtz_job_details表job_group的外键',
    description          varchar(250)    null                comment '相关介绍',
    next_fire_time       bigint(13)      null                comment '上一次触发时间（毫秒）',
    prev_fire_time       bigint(13)      null                comment '下一次触发时间（默认为-1表示不触发）',
    priority             integer         null                comment '优先级',
    trigger_state        varchar(16)     not null            comment '触发器状态',
    trigger_type         varchar(8)      not null            comment '触发器的类型',
    start_time           bigint(13)      not null            comment '开始时间',
    end_time             bigint(13)      null                comment '结束时间',
    calendar_name        varchar(200)    null                comment '日程表名称',
    misfire_instr        smallint(2)     null                comment '补偿执行的策略',
    job_data             blob            null                comment '存放持久化job对象',
    primary key (sched_name, trigger_name, trigger_group),
    foreign key (sched_name, job_name, job_group) references QRTZ_JOB_DETAILS(sched_name, job_name, job_group)
) engine=innodb comment = '触发器详细信息表';

-- ----------------------------
-- 3、 存储简单的 Trigger，包括重复次数，间隔，以及已触发的次数
-- ----------------------------
create table QRTZ_SIMPLE_TRIGGERS (
    sched_name           varchar(120)    not null            comment '调度名称',
    trigger_name         varchar(200)    not null            comment 'qrtz_triggers表trigger_name的外键',
    trigger_group        varchar(200)    not null            comment 'qrtz_triggers表trigger_group的外键',
    repeat_count         bigint(7)       not null            comment '重复的次数统计',
    repeat_interval      bigint(12)      not null            comment '重复的间隔时间',
    times_triggered      bigint(10)      not null            comment '已经触发的次数',
    primary key (sched_name, trigger_name, trigger_group),
    foreign key (sched_name, trigger_name, trigger_group) references QRTZ_TRIGGERS(sched_name, trigger_name, trigger_group)
) engine=innodb comment = '简单触发器的信息表';

-- ----------------------------
-- 4、 存储 Cron Trigger，包括 Cron 表达式和时区信息
-- ---------------------------- 
create table QRTZ_CRON_TRIGGERS (
    sched_name           varchar(120)    not null            comment '调度名称',
    trigger_name         varchar(200)    not null            comment 'qrtz_triggers表trigger_name的外键',
    trigger_group        varchar(200)    not null            comment 'qrtz_triggers表trigger_group的外键',
    cron_expression      varchar(200)    not null            comment 'cron表达式',
    time_zone_id         varchar(80)                         comment '时区',
    primary key (sched_name, trigger_name, trigger_group),
    foreign key (sched_name, trigger_name, trigger_group) references QRTZ_TRIGGERS(sched_name, trigger_name, trigger_group)
) engine=innodb comment = 'Cron类型的触发器表';

-- ----------------------------
-- 5、 Trigger 作为 Blob 类型存储(用于 Quartz 用户用 JDBC 创建他们自己定制的 Trigger 类型，JobStore 并不知道如何存储实例的时候)
-- ---------------------------- 
create table QRTZ_BLOB_TRIGGERS (
    sched_name           varchar(120)    not null            comment '调度名称',
    trigger_name         varchar(200)    not null            comment 'qrtz_triggers表trigger_name的外键',
    trigger_group        varchar(200)    not null            comment 'qrtz_triggers表trigger_group的外键',
    blob_data            blob            null                comment '存放持久化Trigger对象',
    primary key (sched_name, trigger_name, trigger_group),
    foreign key (sched_name, trigger_name, trigger_group) references QRTZ_TRIGGERS(sched_name, trigger_name, trigger_group)
) engine=innodb comment = 'Blob类型的触发器表';

-- ----------------------------
-- 6、 以 Blob 类型存储存放日历信息， quartz可配置一个日历来指定一个时间范围
-- ---------------------------- 
create table QRTZ_CALENDARS (
    sched_name           varchar(120)    not null            comment '调度名称',
    calendar_name        varchar(200)    not null            comment '日历名称',
    calendar             blob            not null            comment '存放持久化calendar对象',
    primary key (sched_name, calendar_name)
) engine=innodb comment = '日历信息表';

-- ----------------------------
-- 7、 存储已暂停的 Trigger 组的信息
-- ---------------------------- 
create table QRTZ_PAUSED_TRIGGER_GRPS (
    sched_name           varchar(120)    not null            comment '调度名称',
    trigger_group        varchar(200)    not null            comment 'qrtz_triggers表trigger_group的外键',
    primary key (sched_name, trigger_group)
) engine=innodb comment = '暂停的触发器表';

-- ----------------------------
-- 8、 存储与已触发的 Trigger 相关的状态信息，以及相联 Job 的执行信息
-- ---------------------------- 
create table QRTZ_FIRED_TRIGGERS (
    sched_name           varchar(120)    not null            comment '调度名称',
    entry_id             varchar(95)     not null            comment '调度器实例id',
    trigger_name         varchar(200)    not null            comment 'qrtz_triggers表trigger_name的外键',
    trigger_group        varchar(200)    not null            comment 'qrtz_triggers表trigger_group的外键',
    instance_name        varchar(200)    not null            comment '调度器实例名',
    fired_time           bigint(13)      not null            comment '触发的时间',
    sched_time           bigint(13)      not null            comment '定时器制定的时间',
    priority             integer         not null            comment '优先级',
    state                varchar(16)     not null            comment '状态',
    job_name             varchar(200)    null                comment '任务名称',
    job_group            varchar(200)    null                comment '任务组名',
    is_nonconcurrent     varchar(1)      null                comment '是否并发',
    requests_recovery    varchar(1)      null                comment '是否接受恢复执行',
    primary key (sched_name, entry_id)
) engine=innodb comment = '已触发的触发器表';

-- ----------------------------
-- 9、 存储少量的有关 Scheduler 的状态信息，假如是用于集群中，可以看到其他的 Scheduler 实例
-- ---------------------------- 
create table QRTZ_SCHEDULER_STATE (
    sched_name           varchar(120)    not null            comment '调度名称',
    instance_name        varchar(200)    not null            comment '实例名称',
    last_checkin_time    bigint(13)      not null            comment '上次检查时间',
    checkin_interval     bigint(13)      not null            comment '检查间隔时间',
    primary key (sched_name, instance_name)
) engine=innodb comment = '调度器状态表';

-- ----------------------------
-- 10、 存储程序的悲观锁的信息(假如使用了悲观锁)
-- ---------------------------- 
create table QRTZ_LOCKS (
    sched_name           varchar(120)    not null            comment '调度名称',
    lock_name            varchar(40)     not null            comment '悲观锁名称',
    primary key (sched_name, lock_name)
) engine=innodb comment = '存储的悲观锁信息表';

-- ----------------------------
-- 11、 Quartz集群实现同步机制的行锁表
-- ---------------------------- 
create table QRTZ_SIMPROP_TRIGGERS (
    sched_name           varchar(120)    not null            comment '调度名称',
    trigger_name         varchar(200)    not null            comment 'qrtz_triggers表trigger_name的外键',
    trigger_group        varchar(200)    not null            comment 'qrtz_triggers表trigger_group的外键',
    str_prop_1           varchar(512)    null                comment 'String类型的trigger的第一个参数',
    str_prop_2           varchar(512)    null                comment 'String类型的trigger的第二个参数',
    str_prop_3           varchar(512)    null                comment 'String类型的trigger的第三个参数',
    int_prop_1           int             null                comment 'int类型的trigger的第一个参数',
    int_prop_2           int             null                comment 'int类型的trigger的第二个参数',
    long_prop_1          bigint          null                comment 'long类型的trigger的第一个参数',
    long_prop_2          bigint          null                comment 'long类型的trigger的第二个参数',
    dec_prop_1           numeric(13,4)   null                comment 'decimal类型的trigger的第一个参数',
    dec_prop_2           numeric(13,4)   null                comment 'decimal类型的trigger的第二个参数',
    bool_prop_1          varchar(1)      null                comment 'Boolean类型的trigger的第一个参数',
    bool_prop_2          varchar(1)      null                comment 'Boolean类型的trigger的第二个参数',
    primary key (sched_name, trigger_name, trigger_group),
    foreign key (sched_name, trigger_name, trigger_group) references QRTZ_TRIGGERS(sched_name, trigger_name, trigger_group)
) engine=innodb comment = '同步机制的行锁表';

commit;

-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- 来自 poll_menu.sql
-- ------------------------------------------------------------
-- ----------------------------
-- 中层干部民主测评系统 · 菜单初始化脚本
-- 说明：菜单 ID 从 2000 开始，避开若依默认数据（最大 1060）
-- 执行前请确认 sys_menu 已导入（ry_20260417.sql）
-- 重复执行安全：先按 ID 删除再插入
-- ----------------------------

delete from sys_menu where menu_id in (2000, 2001, 2002, 2003, 2004, 2005, 2006, 2007, 2008, 2009);

-- 测评管理（目录，路由 /poll）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2000, '测评管理', 0, 1, 'poll', null, '', '', 1, 0, 'M', '0', '0', '', 'education', 'admin', sysdate(), '', null, '测评管理目录');

-- 中层领导班子测评（/poll/evaluate/target1）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2001, '中层领导班子测评', 2000, 1, 'evaluate/target1', 'poll/evaluate/target1', '', '', 1, 0, 'C', '0', '0', 'poll:evaluate:target1', 'form', 'admin', sysdate(), '', null, '班子测评列表');

-- 中层干部测评（/poll/evaluate/target2）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2002, '中层干部测评', 2000, 2, 'evaluate/target2', 'poll/evaluate/target2', '', '', 1, 0, 'C', '0', '0', 'poll:evaluate:target2', 'form', 'admin', sysdate(), '', null, '干部测评列表');

-- 后台管理（目录，路由 /admin）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2003, '后台管理', 0, 2, 'admin', null, '', '', 1, 0, 'M', '0', '0', '', 'system', 'admin', sysdate(), '', null, '后台管理目录');

-- 评议人管理（/admin/user）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2004, '评议人管理', 2003, 1, 'evaluator', 'poll/user/index', '', '', 1, 0, 'C', '0', '0', 'poll:user:list', 'peoples', 'admin', sysdate(), '', null, '评议人及完成情况');

-- 测评任务（/admin/task）：建任务、下发、结束
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2005, '测评任务', 2003, 2, 'task', 'poll/task/index', '', '', 1, 0, 'C', '0', '0', 'poll:task:list', 'job', 'admin', sysdate(), '', null, '任务下发与结束');

-- 按钮权限
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2006, '更新完成情况', 2004, 1, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:refresh', '#', 'admin', sysdate(), '', null, '');

insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2007, '任务下发', 2005, 1, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:task:dispatch', '#', 'admin', sysdate(), '', null, '');

insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2008, '新增任务', 2005, 2, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:task:add', '#', 'admin', sysdate(), '', null, '');

insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2009, '修改任务', 2005, 3, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:task:edit', '#', 'admin', sysdate(), '', null, '');

-- 普通角色需要单独授权（admin 角色默认拥有全部菜单，无需插入）
-- insert into sys_role_menu (role_id, menu_id) values (2, 2000), (2, 2001), (2, 2002);


-- ------------------------------------------------------------
-- 来自 poll_menu_v2.sql
-- ------------------------------------------------------------
-- ----------------------------
-- 第二批菜单：结果查询、测评对象维护，以及新增的按钮权限
-- 幂等：先按 ID 删除再插入
-- ----------------------------

delete from sys_menu where menu_id between 2010 and 2025;

-- 结果查询（/admin/result）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2010, '结果查询', 2003, 3, 'result', 'poll/result/index', '', '', 1, 0, 'C', '0', '0', 'poll:result:list', 'chart', 'admin', sysdate(), '', null, '测评结果汇总与分项');

-- 测评对象维护（/admin/target）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2011, '测评对象', 2003, 4, 'target', 'poll/target/index', '', '', 1, 0, 'C', '0', '0', 'poll:target:list', 'list', 'admin', sysdate(), '', null, '班子与干部名册维护');

-- 按钮：结果导出
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2012, '结果导出', 2010, 1, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:result:export', '#', 'admin', sysdate(), '', null, '');

-- 按钮：评议人导入/导出/增删改
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2013, '评议人导入', 2004, 2, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:import', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2014, '评议人导出', 2004, 3, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:export', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2015, '评议人新增', 2004, 4, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:add', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2016, '评议人修改', 2004, 5, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:edit', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2017, '评议人删除', 2004, 6, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:remove', '#', 'admin', sysdate(), '', null, '');

-- 按钮：对象导入
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2018, '对象导入', 2011, 1, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:target:import', '#', 'admin', sysdate(), '', null, '');

-- 按钮：未交名单导出
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2019, '未交名单导出', 2005, 4, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:task:export', '#', 'admin', sysdate(), '', null, '');
-- 按钮：测评对象的增删改查导出（后端 @PreAuthorize 用到，之前漏配）
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2020, '新增对象', 2011, 2, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:target:add', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2021, '修改对象', 2011, 3, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:target:edit', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2022, '删除对象', 2011, 4, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:target:remove', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2023, '导出对象', 2011, 5, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:target:export', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2024, '对象详情', 2011, 6, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:target:query', '#', 'admin', sysdate(), '', null, '');
insert into sys_menu (menu_id, menu_name, parent_id, order_num, path, component, query, route_name, is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time, update_by, update_time, remark)
values (2025, '人员详情', 2004, 7, '', null, '', '', 1, 0, 'F', '0', '0', 'poll:user:query', '#', 'admin', sysdate(), '', null, '');


-- ------------------------------------------------------------
-- 角色与菜单可见范围
-- 原则：不删任何 sys_menu 记录，只控制「哪个角色看得见哪些菜单」
--   role 2 评议人   → 测评管理 + 两个填表菜单
--   role 3 业务管理员 → 后台管理 + 四个子菜单 + 全部按钮
--   role 1 超级管理员 → 绕过权限校验，能看到全部（只用于应急）
-- ------------------------------------------------------------
update sys_role set role_name = '评议人', role_key = 'poll_evaluator',
       remark = '只能看测评管理下两个填表菜单'
 where role_id = 2;

insert into sys_role (role_id, role_name, role_key, role_sort, data_scope, menu_check_strictly,
                      dept_check_strictly, status, del_flag, create_by, create_time, remark)
values (3, '业务管理员', 'poll_admin', 3, '1', 1, 1, '0', '0', 'admin', sysdate(),
        '测评后台：评议人、任务、结果、对象')
on duplicate key update role_name = values(role_name), role_key = values(role_key), remark = values(remark);

delete from sys_role_menu where role_id in (2, 3);

insert into sys_role_menu (role_id, menu_id) values
  (2, 2000), (2, 2001), (2, 2002);

insert into sys_role_menu (role_id, menu_id) values
  (3, 2003),
  (3, 2004), (3, 2006), (3, 2013), (3, 2014), (3, 2015), (3, 2016), (3, 2017), (3, 2025),
  (3, 2005), (3, 2007), (3, 2008), (3, 2009), (3, 2019),
  (3, 2010), (3, 2012),
  (3, 2011), (3, 2018), (3, 2020), (3, 2021), (3, 2022), (3, 2023), (3, 2024);
-- ------------------------------------------------------------
-- 业务管理员示例账号：zzb / admin123（与 admin 同密码）
-- 登录后请立刻在「个人中心 → 修改密码」里改掉
-- 不需要的话可以直接删掉这一段
-- ------------------------------------------------------------
insert into sys_user (user_id, dept_id, user_name, nick_name, user_type, email, phonenumber, sex, avatar, password,
                      status, del_flag, pwd_update_date, create_by, create_time, remark)
values (99, null, 'zzb', '组织部管理员', '00', '', '', '0', '',
        '$2a$10$7JB720yubVSZvUI0rEqK/.VqGOZTH.ulu33dHOiBE8ByOhJIrdAu2',
        '0', '0', sysdate(), 'admin', sysdate(), '业务管理员账号，首次登录请改密码');

insert into sys_user_role (user_id, role_id) values (99, 3);
SET FOREIGN_KEY_CHECKS = 1;

-- 01 结束

-- =============================================================================
-- [2/5] 02 业务结构 v3.1：14 张 poll_* + sys_user_sync
-- 来源: \RuoYi-Vue-springboot3\docs\db-design\deploy-pollcz-2026-11-25\02_business_v31.sql
-- =============================================================================
-- =============================================================================
-- pollcz 部署 02 · 业务库结构 v3.1（空表）
-- =============================================================================
-- 内容：14 张 poll_* 业务表 + sys_user_sync（账号同步留痕）
-- 口径：db-design\ddl-2026-11-22-v3.sql（v3.1，2026-11-22 评审版）
-- 生成：已在本机临时库 pollcz_build 按「现网结构 → 执行 ddl v3」演练后导出，
--       与 ddl 脚本执行结果逐表一致（CHECK / 唯一键 / 排序规则均保留）。
-- 说明：
--   1. 业务表全部为空，不含名册、对象、任务、待办、投票。
--   2. 班子域 poll_bz_*、干部域 poll_gb_* 各 5 张，两套同构。
--   3. 无物理外键；关联由应用层维护（与 v3.1 设计一致）。
--   4. 字符集统一 utf8mb4 / utf8mb4_general_ci。
--   5. 当前 Spring Boot 4 后端代码仍读写旧的 poll_target / poll_task_detail /
--      poll_result，本结构需要配套的 v3.1 代码改造才能跑，详见 README。
-- =============================================================================

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;
use `pollcz`;

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
DROP TABLE IF EXISTS `poll_batch`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_batch` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `batch_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL,
  `batch_year` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `status` tinyint NOT NULL DEFAULT '0',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP,
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_name` (`batch_name`),
  CONSTRAINT `ck_batch_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评届次';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_user`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_user` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `gh` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工号（= sys_user.user_name，跨届可重复）',
  `batch_id` bigint NOT NULL DEFAULT '1',
  `xm` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '姓名',
  `szdw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '所在单位名称 (冗余字段，方便导入和展示)',
  `current_identity` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT 'BEN' COMMENT '当前身份: BEN-本单位教职工, MID-中层干部, LEADER-校领导',
  `status` tinyint(1) DEFAULT '0' COMMENT '状态: 0-正常, 1-停用',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_gh` (`batch_id`,`gh`),
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  KEY `idx_gh` (`gh`) COMMENT '跨届按工号查人',
  CONSTRAINT `ck_user_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评人员表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_weight_rule`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_weight_rule` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `dept_type` tinyint NOT NULL COMMENT '单位类型: 1-教学科研, 2-党政教辅',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '评价主体: BEN(本单位), MID(中层), LEADER(校领导)',
  `weight` decimal(5,2) NOT NULL COMMENT '权重(如0.40)',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_dept_identity` (`dept_type`,`identity_type`),
  CONSTRAINT `ck_weight_range` CHECK (((`weight` > 0) and (`weight` <= 1)))
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='权重规则表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_task`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_task` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `batch_id` bigint NOT NULL DEFAULT '1',
  `target_type` tinyint NOT NULL COMMENT '任务类型: 1-评班子, 2-评干部',
  `status` tinyint DEFAULT '0' COMMENT '状态: 0-未开始/进行中, 1-已结束/计算完毕',
  `create_time` datetime DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `create_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '创建人',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  `weight_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,
  `archive_time` datetime DEFAULT NULL COMMENT '成绩归档时间（任务结束时写入）',
  `archive_by` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT '' COMMENT '归档操作人',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_type` (`batch_id`,`target_type`),
  CONSTRAINT `ck_task_status` CHECK ((`status` in (0,1))),
  CONSTRAINT `ck_task_type` CHECK ((`target_type` in (1,2)))
) ENGINE=InnoDB AUTO_INCREMENT=12 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='测评任务表';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_target` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id',
  `dept_type` tinyint NOT NULL COMMENT '单位类型 1-教学科研 2-党政教辅',
  `mc` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '班子名称（当届文本快照）',
  `szdw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位名称（当届文本快照，无编码）',
  `sort` int NOT NULL DEFAULT '0' COMMENT '展示顺序',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-启用 1-停用',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_mc` (`batch_id`,`mc`),
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  CONSTRAINT `ck_bz_target_dept` CHECK ((`dept_type` in (1,2))),
  CONSTRAINT `ck_bz_target_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评对象（按届存）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_detail` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id（target_type=1）',
  `user_id` bigint NOT NULL COMMENT '参评人 → poll_user.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评身份快照 BEN/MID/LEADER',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-未交 1-已交',
  `submit_time` datetime DEFAULT NULL COMMENT '提交时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下发时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`,`user_id`,`target_id`),
  KEY `idx_task_status` (`task_id`,`status`),
  KEY `idx_user_status` (`user_id`,`status`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_bz_detail_status` CHECK ((`status` in (0,1))),
  CONSTRAINT `ck_bz_detail_submit` CHECK (((`status` = 0) or (`submit_time` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评待办';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_result`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_result` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '主体快照 BEN/MID/LEADER（只到身份不到人）',
  `ticket_code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '匿名票据码（历史 18~32 位，新票 32 位）',
  `overall_score` decimal(3,1) NOT NULL COMMENT '总体评价折算分',
  `sub_items_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '分项选择 JSON',
  `create_time` date NOT NULL COMMENT '提交日期（只到天，防与明细配对）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_bz_result_score` CHECK ((`overall_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子测评结果（匿名、只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_score_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_score_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `dept_type` tinyint NOT NULL COMMENT '算分时的单位类型（复核权重口径）',
  `votes` int NOT NULL DEFAULT '0' COMMENT '总票数',
  `ben_votes` int NOT NULL DEFAULT '0' COMMENT '本单位票数',
  `mid_votes` int NOT NULL DEFAULT '0' COMMENT '中层票数',
  `leader_votes` int NOT NULL DEFAULT '0' COMMENT '校领导票数',
  `ben_avg` decimal(4,2) DEFAULT NULL COMMENT '本单位均分',
  `mid_avg` decimal(4,2) DEFAULT NULL COMMENT '中层均分',
  `leader_avg` decimal(4,2) DEFAULT NULL COMMENT '校领导均分',
  `total_score` decimal(4,2) NOT NULL DEFAULT '0.00' COMMENT '加权总分',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_bz_score_total` CHECK ((`total_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子成绩归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_bz_item_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_bz_item_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_bz_target.id',
  `item_no` tinyint NOT NULL COMMENT '评价项序号 1~10（文案见 PollConstants）',
  `a_cnt` int NOT NULL DEFAULT '0' COMMENT 'A 好',
  `b_cnt` int NOT NULL DEFAULT '0' COMMENT 'B 较好',
  `c_cnt` int NOT NULL DEFAULT '0' COMMENT 'C 一般',
  `d_cnt` int NOT NULL DEFAULT '0' COMMENT 'D 较差',
  `e_cnt` int NOT NULL DEFAULT '0' COMMENT 'E 差',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target_item` (`task_id`,`target_id`,`item_no`),
  CONSTRAINT `ck_bz_item_no` CHECK ((`item_no` between 1 and 10))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='班子分项得票归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_target`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_target` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id',
  `gh` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '工号（同届唯一，跨届可重复）',
  `dept_type` tinyint NOT NULL COMMENT '单位类型 1-教学科研 2-党政教辅',
  `mc` varchar(200) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '姓名（当届文本快照）',
  `szdw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '所在单位名称（当届文本快照，无编码）',
  `zw` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '现任职务',
  `sort` int NOT NULL DEFAULT '0' COMMENT '展示顺序',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-启用 1-停用',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_batch_gh` (`batch_id`,`gh`),
  KEY `idx_gh` (`gh`) COMMENT '跨届按工号查人',
  KEY `idx_batch_szdw` (`batch_id`,`szdw`),
  CONSTRAINT `ck_gb_target_dept` CHECK ((`dept_type` in (1,2))),
  CONSTRAINT `ck_gb_target_status` CHECK ((`status` in (0,1)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评对象（按届存）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_detail`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_detail` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id（target_type=2）',
  `user_id` bigint NOT NULL COMMENT '参评人 → poll_user.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '参评身份快照 BEN/MID/LEADER',
  `status` tinyint NOT NULL DEFAULT '0' COMMENT '状态 0-未交 1-已交',
  `submit_time` datetime DEFAULT NULL COMMENT '提交时间',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '下发时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_user_target` (`task_id`,`user_id`,`target_id`),
  KEY `idx_task_status` (`task_id`,`status`),
  KEY `idx_user_status` (`user_id`,`status`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_gb_detail_status` CHECK ((`status` in (0,1))),
  CONSTRAINT `ck_gb_detail_submit` CHECK (((`status` = 0) or (`submit_time` is not null)))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评待办';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_result`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_result` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `identity_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '主体快照 BEN/MID/LEADER（只到身份不到人）',
  `ticket_code` varchar(32) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT '匿名票据码（历史 18~32 位，新票 32 位）',
  `overall_score` decimal(3,1) NOT NULL COMMENT '总体评价折算分',
  `sub_items_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '分项选择 JSON',
  `create_time` date NOT NULL COMMENT '提交日期（只到天，防与明细配对）',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_ticket_code` (`ticket_code`),
  KEY `idx_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_gb_result_score` CHECK ((`overall_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部测评结果（匿名、只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_score_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_score_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `dept_type` tinyint NOT NULL COMMENT '算分时的单位类型（复核权重口径）',
  `votes` int NOT NULL DEFAULT '0' COMMENT '总票数',
  `ben_votes` int NOT NULL DEFAULT '0' COMMENT '本单位票数',
  `mid_votes` int NOT NULL DEFAULT '0' COMMENT '中层票数',
  `leader_votes` int NOT NULL DEFAULT '0' COMMENT '校领导票数',
  `ben_avg` decimal(4,2) DEFAULT NULL COMMENT '本单位均分',
  `mid_avg` decimal(4,2) DEFAULT NULL COMMENT '中层均分',
  `leader_avg` decimal(4,2) DEFAULT NULL COMMENT '校领导均分',
  `total_score` decimal(4,2) NOT NULL DEFAULT '0.00' COMMENT '加权总分',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target` (`task_id`,`target_id`),
  CONSTRAINT `ck_gb_score_total` CHECK ((`total_score` between 0 and 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部成绩归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `poll_gb_item_snapshot`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `poll_gb_item_snapshot` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `task_id` bigint NOT NULL COMMENT '任务 → poll_task.id',
  `target_id` bigint NOT NULL COMMENT '对象 → poll_gb_target.id',
  `item_no` tinyint NOT NULL COMMENT '评价项序号 1~5',
  `a_cnt` int NOT NULL DEFAULT '0' COMMENT 'A 好',
  `b_cnt` int NOT NULL DEFAULT '0' COMMENT 'B 较好',
  `c_cnt` int NOT NULL DEFAULT '0' COMMENT 'C 一般',
  `d_cnt` int NOT NULL DEFAULT '0' COMMENT 'D 较差',
  `e_cnt` int NOT NULL DEFAULT '0' COMMENT 'E 差',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '归档时间',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_task_target_item` (`task_id`,`target_id`,`item_no`),
  CONSTRAINT `ck_gb_item_no` CHECK ((`item_no` between 1 and 5))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='干部分项得票归档快照（只增不改）';
/*!40101 SET character_set_client = @saved_cs_client */;
DROP TABLE IF EXISTS `sys_user_sync`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `sys_user_sync` (
  `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  `user_name` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '账号/工号（不建外键，长度与 sys_user.user_name 对齐）',
  `action` varchar(10) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL COMMENT '动作 CREATE-建号 UPDATE-属性变更',
  `source` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci NOT NULL DEFAULT 'CAS' COMMENT '来源 CAS-惰性登录 JOB-定时任务',
  `before_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '变更前（仅变更字段）',
  `after_json` text CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci COMMENT '变更后（仅变更字段）',
  `message` varchar(300) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '备注 / 失败原因',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '同步时间',
  PRIMARY KEY (`id`),
  KEY `idx_user_time` (`user_name`,`create_time`),
  KEY `idx_source_time` (`source`,`create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='账号同步留痕（CAS 登录 / 定时任务写入）';
/*!40101 SET character_set_client = @saved_cs_client */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;


SET FOREIGN_KEY_CHECKS = 1;

-- 02 结束

-- =============================================================================
-- [3/5] 04 权重种子：6 条
-- 来源: \RuoYi-Vue-springboot3\docs\db-design\deploy-pollcz-2026-11-25\04_optional_seed_weights.sql
-- =============================================================================
-- =============================================================================
-- pollcz 部署 04（可选）· 权重规则 6 条
-- =============================================================================
-- 用途：只有用 02（v3.1 结构）时才需要。业务表是空的，没有这 6 条权重，
--       建任务/算分时结果会全是 0 分。
-- 说明：
--   教学科研（dept_type=1）：本单位 40% / 中层 20% / 校领导 40%
--   党政教辅（dept_type=2）：本单位 30% / 中层 30% / 校领导 40%
--   满足不变量 I1：每个 dept_type 三个权重之和 = 100%。
-- 重复执行安全：先清空再插入。
-- =============================================================================

use `pollcz`;

delete from poll_weight_rule;

insert into poll_weight_rule (dept_type, identity_type, weight) values
  (1, 'BEN',    0.40),
  (1, 'MID',    0.20),
  (1, 'LEADER', 0.40),
  (2, 'BEN',    0.30),
  (2, 'MID',    0.30),
  (2, 'LEADER', 0.40);

select dept_type, identity_type, weight
from poll_weight_rule
order by dept_type, field(identity_type, 'BEN', 'MID', 'LEADER');


-- =============================================================================
-- [4/5] 05 审查修复：NOT NULL + CHECK 19→28
-- 来源: \RuoYi-Vue-springboot3\docs\db-design\deploy-pollcz-2026-11-25\05_review_fixes_optional.sql
-- =============================================================================
-- =============================================================================
-- pollcz 部署 05（可选）· 审查修复：P0 + P1 + 注释
-- =============================================================================
-- 依据：db-design\DB-REVIEW-2026-11-25.md §5.1 / §5.2
-- 用法：在 01 + 02 执行完之后、`03_verify.sql` 之前或之后执行均可（表为空时最安全）。
-- 已验证：本机 pollcz_fix 实跑通过；CHECK 由 19 变 28；
--         5 个非法写入（身份/分数/状态/提交时间/票数合计）全部被拒，4 个合法写入通过。
-- 注意：
--   1. 执行后 03_verify.sql 第 05 项「CHECK 约束 = 19」应改为 28，否则会显示 FAIL。
--   2. 若库里已有数据，先确认无 NULL create_time / status、无非法身份，再执行 NOT NULL 与 CHECK。
--   3. 本文件不改 02 脚本；下次重建仍会回到 19 个 CHECK，直到 ddl 脚本同步修改。
-- =============================================================================

SET NAMES utf8mb4;
use `pollcz`;

-- ---------- P0：文档一致性 ----------

-- 1) 干部工号长度与 poll_user.gh、sys_user.user_name 对齐（文档要求 64）
ALTER TABLE `poll_gb_target`
  MODIFY COLUMN `gh` varchar(64) COLLATE utf8mb4_general_ci NOT NULL
  COMMENT '工号（同届唯一，跨届可重复）';

-- 2) 去掉会“串届”的默认值（漏传 batch_id 时不应静默落到第 1 届）
ALTER TABLE `poll_user` ALTER COLUMN `batch_id` DROP DEFAULT;
ALTER TABLE `poll_task` ALTER COLUMN `batch_id` DROP DEFAULT;

-- 3) 创建时间收紧为 NOT NULL（文档 §5.1/§5.2/§5.4 均要求 N）
ALTER TABLE `poll_batch` MODIFY COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间';
ALTER TABLE `poll_user`  MODIFY COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间';
ALTER TABLE `poll_task`  MODIFY COLUMN `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间';

-- ---------- P1：数据质量 ----------

-- 4) 状态可空会让 CHECK 对 NULL 放行，先收紧 NOT NULL
ALTER TABLE `poll_user` MODIFY COLUMN `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0-正常, 1-停用';
ALTER TABLE `poll_task` MODIFY COLUMN `status` tinyint NOT NULL DEFAULT 0 COMMENT '状态: 0-进行中, 1-已结束';

-- 5) 身份值域（否则非法身份会静默进入三个来源分桶）
ALTER TABLE `poll_user`      ADD CONSTRAINT `ck_user_identity`      CHECK (`current_identity` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_bz_detail` ADD CONSTRAINT `ck_bz_detail_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_gb_detail` ADD CONSTRAINT `ck_gb_detail_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_bz_result` ADD CONSTRAINT `ck_bz_result_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));
ALTER TABLE `poll_gb_result` ADD CONSTRAINT `ck_gb_result_identity` CHECK (`identity_type` IN ('BEN','MID','LEADER'));

-- 6) 分数只允许业务等次折算值（DROP 与 ADD 分开写，避免同名约束冲突）
ALTER TABLE `poll_bz_result` DROP CHECK `ck_bz_result_score`;
ALTER TABLE `poll_bz_result` ADD CONSTRAINT `ck_bz_result_score`
  CHECK (`overall_score` IN (0.2,0.4,0.6,0.8,1.0));
ALTER TABLE `poll_gb_result` DROP CHECK `ck_gb_result_score`;
ALTER TABLE `poll_gb_result` ADD CONSTRAINT `ck_gb_result_score`
  CHECK (`overall_score` IN (0.2,0.4,0.6,0.8,1.0));

-- 7) 提交状态与时间双向一致
ALTER TABLE `poll_bz_detail` DROP CHECK `ck_bz_detail_submit`;
ALTER TABLE `poll_bz_detail` ADD CONSTRAINT `ck_bz_detail_submit`
  CHECK ((`status` = 1 AND `submit_time` IS NOT NULL) OR (`status` = 0 AND `submit_time` IS NULL));
ALTER TABLE `poll_gb_detail` DROP CHECK `ck_gb_detail_submit`;
ALTER TABLE `poll_gb_detail` ADD CONSTRAINT `ck_gb_detail_submit`
  CHECK ((`status` = 1 AND `submit_time` IS NOT NULL) OR (`status` = 0 AND `submit_time` IS NULL));

-- 8) 票数合计
ALTER TABLE `poll_bz_score_snapshot` ADD CONSTRAINT `ck_bz_votes_sum`
  CHECK (`votes` = `ben_votes` + `mid_votes` + `leader_votes`);
ALTER TABLE `poll_gb_score_snapshot` ADD CONSTRAINT `ck_gb_votes_sum`
  CHECK (`votes` = `ben_votes` + `mid_votes` + `leader_votes`);

-- 9) 审计表值域
ALTER TABLE `sys_user_sync` ADD CONSTRAINT `ck_sync_action` CHECK (`action` IN ('CREATE','UPDATE'));
ALTER TABLE `sys_user_sync` ADD CONSTRAINT `ck_sync_source` CHECK (`source` IN ('CAS','JOB'));

-- ---------- 注释补齐（P2，一并做掉） ----------

ALTER TABLE `poll_batch`
  MODIFY COLUMN `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  MODIFY COLUMN `batch_name` varchar(100) COLLATE utf8mb4_general_ci NOT NULL COMMENT '届名称（全局唯一）',
  MODIFY COLUMN `batch_year` varchar(10) COLLATE utf8mb4_general_ci DEFAULT NULL COMMENT '年份标签，如 2024',
  MODIFY COLUMN `status` tinyint NOT NULL DEFAULT 0 COMMENT '0 进行中 / 1 已结束';

ALTER TABLE `poll_task`
  MODIFY COLUMN `id` bigint NOT NULL AUTO_INCREMENT COMMENT '主键',
  MODIFY COLUMN `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id',
  MODIFY COLUMN `weight_json` text COLLATE utf8mb4_general_ci COMMENT '下发时冻结的权重快照';

ALTER TABLE `poll_user`
  MODIFY COLUMN `batch_id` bigint NOT NULL COMMENT '所属届 → poll_batch.id';

ALTER TABLE `poll_user` COMMENT = '评议人名册（按届存）';

-- ---------- 自检：应为 28 个 CHECK、0 个缺失注释 ----------
select constraint_type, count(*) as n
from information_schema.table_constraints
where constraint_schema = database() group by 1;

select count(*) as columns_missing_comment
from information_schema.columns
where table_schema = database() and table_name like 'poll\_%' and column_comment = '';


-- =============================================================================
-- [5/5] 06 菜单补丁：M1~M9 页面/按钮权限
-- 来源: \RuoYi-Vue-springboot3\docs\db-design\sql\poll-menu-all-20261125.sql
-- =============================================================================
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

