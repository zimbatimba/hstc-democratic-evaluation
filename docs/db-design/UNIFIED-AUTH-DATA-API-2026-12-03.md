# 统一认证登录与数据中心 api 对接方案（2026-12-03）

> 依据：学校《系统api文档》（2025-11-25）+ 2026-12-03 需求确认（“我们应该只需要更新教师信息，写个按需就行”）
>
> 结论一句话：**登录按文档的“统一认证 + access-token”流程记录待接入；数据 api 只接“教师信息”，按需手动触发。** 本期已落地教师同步的代码骨架（默认关闭），登录仍保留本地账号 + 验证码。

## 1. 结论摘要

| 能力 | 文档要求 | 本期决策 | 落地形态 |
| --- | --- | --- | --- |
| 登录认证 | 统一认证服务；前端重定向统一认证页；gateway 调后端权限服务换 access-token；后端取登录用户信息（学号） | 采用该流程，替代 2026-11-26 CAS（ST 票据）方案稿 | 仅方案 + 预留接入点，**不改运行代码** |
| 数据 api | 子系统内部数据同步服务 → 统一认证 api 取权限 token → 调数据中心 api → 同步本地库 | 只同步“教师”，其余一概不接 | 已落地骨架，`poll.datacenter.enabled=false` 默认关闭 |
| 更新频率 | 学院/专业/班级/成绩/奖惩/教师/勤工俭学每学期一次；学生信息每月一次 | 教师信息**按需**手动触发 | `POST /poll/teacher/sync`，不建定时任务 |
| 权限与用户状态 | 由子系统自己管理 | 不变 | `sys_role` / `sys_menu` / `sys_user.status` 保持本地管辖 |

## 2. 文档要求 vs 现状

| 文档条目 | 现状 | 差距 | 本期处理 |
| --- | --- | --- | --- |
| 使用统一认证服务 | 本地账号 + 图形验证码登录（RuoYi 原生） | 无统一认证对接；有一份 CAS ST 方案稿未实施 | 出 access-token 方案（第 3 节） |
| 获取登录用户信息（学号） | 账号即工号（`sys_user.user_name`），无学号概念 | 需改为“外部工号 → 本地账号”的映射 | 方案中明确工号=学号口径 |
| 权限和用户状态由子系统管理 | 已满足（本地角色/菜单/状态） | 无 | 不动 |
| 数据 api 由内部同步服务调用 | 只有 Excel 名册导入（`poll_user`），无任何外部同步 | 无数据中心客户端、无教师主数据 | 新增教师同步骨架（第 4 节） |
| 数据更新频率 | 人工维护 | 无调度 | 按需触发，不排期 |

## 3. 登录方案（按文档流程图）

### 3.1 时序

1. 用户在前端点“统一认证登录”。
2. 前端重定向到统一认证页面，携带 `params`（`clientId` / `redirectUri` / `state` 等待学校确认）。
3. 认证通过后回到前端，带回 `access-token`（回调地址形态待确认，建议 URL fragment）。
4. 前端 `POST /unified/login { accessToken, params }`。
5. 后端带着 `params` 调“后端权限服务（使用统一认证 api）”，换回/校验 `access-token`，取得登录用户信息（工号）。
6. 后端按工号查本地 `sys_user`：命中则登录；未命中且工号在本届名册 `poll_user` 中则惰性建号（`role_id=2`，写 `sys_user_sync` 留痕）。
7. 签发本地 RuoYi token 返回前端；用户状态（停用/离职）仍按 `sys_user.status` 判断。

### 3.2 与 2026-11-26 CAS 方案稿的差异

| 项 | CAS 方案稿（ST 票据） | 本文（access-token） |
| --- | --- | --- |
| 认证凭据 | Service Ticket（一次性） | access-token（文档以它贯通前端/网关/后端） |
| 后端接口 | `GET /cas/login`、`GET /cas/callback` | `POST /unified/login`（前端拿 token 换本地 token） |
| 服务地址 | 服务端固定 `service` 常量 | `params` 由前端携带，`redirectUri` 需注册 |
| 惰性建号 | 工号命中名册才建号，`role_id=2`，`sys_user_sync.source=CAS` | 不变，来源改为 `UNIFIED` |
| 灰度双开关 | `cas.enabled` + `VITE_APP_CAS_ENABLED` | `poll.unified-auth.enabled` + `VITE_APP_UNIFIED_AUTH_ENABLED` |
| 工作量 | 13.5 人日 | 3–5 人日（流程更短，但需换 token 校验接口） |

### 3.3 落地要点（待学校确认后实现）

- 前端：登录页增加“统一认证登录”按钮；新增回调页（建议 `/unified-callback`）读 `access-token` 后调后端；保留账号密码登录作为应急通道。
- 后端：新增 `POST /unified/login`，`SecurityConfig` 放行；校验接口地址/字段集中在 `PollUnifiedAuthClient`；成功/失败都写 `sys_user_sync`。
- 待确认：① `params` 由谁生成、字段名；② access-token 校验接口 URL/方法/返回字段；③ 回调域名白名单；④ 退出登录是否需回统一认证。

### 3.4 为什么本期不改登录代码

文档只给了流程图，**没有接口地址、参数名和返回字段**。登录是唯一入口，半成品通道一旦被误配为默认登录方式，会导致全校无法登录。因此本期只出方案、留接口位；拿到联调凭据后再按 3.3 实施。

## 4. 数据 api：教师信息按需同步

### 4.1 范围

只同步 **教师信息**：工号（`gh`）、姓名（`xm`）、所在单位（`szdw`）、在职状态（`status`）。不接学院、专业、班级、成绩、奖惩、勤工俭学、学生信息——本系统投票资格完全由名册工号决定，其余数据没有业务依赖。

### 4.2 数据模型

新增 `poll_teacher`（教师主数据，跨届，不随 `batch_id` 变化）：

| 字段 | 类型 | 说明 |
| --- | --- | --- |
| `id` | bigint | 主键 |
| `gh` | varchar(64) | 工号，唯一键 `uk_gh` |
| `xm` | varchar(64) | 姓名 |
| `szdw` | varchar(255) | 所在单位 |
| `status` | char(1) | 0 在职 / 1 离职 |
| `last_sync_time` | datetime | 最近一次同步时间 |
| `create_time` / `update_time` | datetime | 审计字段 |

与名册的关系：`poll_user` 仍是每届一份、Excel 导入/人工维护。`poll_teacher` 后续可用于导入校验与建号来源（本期不做联动，避免改变现有导入语义）。

### 4.3 同步语义

- 按工号 **upsert**（`INSERT ... ON DUPLICATE KEY UPDATE`），幂等，可重复执行。
- **只增改不删**：数据中心没返回的教师不会被删除，本地人工补录的数据不会被抄掉。
- 工号或姓名为空的行跳过；同一工号重复出现时以最后一条为准。
- 整批写入包在一个事务里，失败全部回滚；空结果直接返回 0，不清库。

### 4.4 触发方式

| 接口 | 权限 | 说明 |
| --- | --- | --- |
| `POST /poll/teacher/sync` | `poll:sync:run` | 按需触发，返回写入条数，写操作日志 |
| `GET /poll/teacher/list` | `poll:sync:list` | 查看本地教师信息（分页、按工号/姓名/单位过滤） |
| `GET /poll/teacher/config` | `poll:sync:list` | 返回同步开关状态，前端据此决定按钮是否可用 |

不建定时任务：文档的“每学期一次”是数据更新频率上限，本系统只在管理员需要时拉一次。

### 4.5 配置

```yaml
poll:
  datacenter:
    # 总开关：默认关闭，零外部依赖
    enabled: false
    # 数据中心服务地址
    base-url: ${POLL_DATACENTER_BASE_URL:}
    # 权限 token（文档：统一认证 api → 权限 token → 数据中心 api），走环境变量，勿提交真实值
    token: ${POLL_DATACENTER_TOKEN:}
    # 教师信息接口路径
    teacher-path: /api/v1/teachers
    # 超时（毫秒）
    connect-timeout: 3000
    read-timeout: 5000
```

### 4.6 接口契约草案（**待学校确认**）

- 鉴权链路：统一认证 api 取权限 token → 数据中心 api。骨架按**静态 Bearer token** 实现；若实际是“先换短时 token”，在 `PollDataCenterRestClient` 里加一步换取即可。
- 请求：`GET {base-url}{teacher-path}`，Header `Authorization: Bearer {token}`；可选分页/增量参数（`pageNum`、`pageSize`、`updatedSince`）。
- 响应：`{"code":200,"msg":"","data":[{"gh":"...","xm":"...","szdw":"...","status":"0"}]}`，兼容裸数组与 `rows`/`list`/`result` 包装。
- 字段别名：解析时兼容 `teacherNo/jobNo/name/unit/deptName` 等常见写法，拿到真实文档后集中在 `PollDataCenterRestClient#parse` 调整。
- 错误：非 200、结构无法识别、网络异常 → 抛 `ServiceException`，前端提示，不写库。

### 4.7 本期已落地代码

| 文件 | 职责 |
| --- | --- |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/config/PollDataCenterProperties.java` | `poll.datacenter.*` 配置绑定 + `isReady()` |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/domain/PollTeacherInfo.java` | 教师信息领域对象 |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/mapper/PollTeacherMapper.java` | 列表 / 批量 upsert |
| `ruoyi-poll/src/main/resources/mapper/poll/PollTeacherMapper.xml` | 上述 SQL |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/service/IPollDataCenterClient.java` | 数据中心客户端端口（便于替换/测试） |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/service/impl/PollDataCenterRestClient.java` | JDK HttpClient 调用 + JSON 解析 + 超时 |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/service/IPollTeacherSyncService.java` | 同步服务接口 |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/service/impl/PollTeacherSyncServiceImpl.java` | 开关校验、清洗去重、事务 upsert |
| `ruoyi-poll/src/main/java/com/ruoyi/poll/controller/PollTeacherController.java` | `/poll/teacher/{config,list,sync}` |
| `sql/migrate-2026-12-03-poll-teacher.sql` | `poll_teacher` 建表（可选迁移） |
| `ruoyi-poll/src/test/java/com/ruoyi/poll/service/PollTeacherSyncServiceImplTest.java` | 关闭/去重/空结果 三个用例 |

### 4.8 拿到真实接口后的接入步骤

1. 改 `teacher-path`、补分页/增量参数、按真实字段名调整 `PollDataCenterRestClient#parse` 的别名映射。
2. 配置 `POLL_DATACENTER_BASE_URL`、`POLL_DATACENTER_TOKEN`，在测试环境 `enabled: true` 联调一次。
3. 执行 `sql/migrate-2026-12-03-poll-teacher.sql`（未建表时同步会报错）。
4. 前端在账号同步页加“同步教师信息”按钮，先调 `/config` 判断开关。
5. 联调通过后再考虑与名册导入联动（校验工号是否在校、补全单位）。

## 5. 安全

- token 只从环境变量/配置中心注入，不进日志、不下发前端；日志只打“返回 N 条”。
- 外部调用走 HTTPS；连接 3s、读取 5s 超时；手动触发不做自动重试，避免把数据中心打挂。
- 触发权限沿用 `poll:sync:run`（当前仅校管理员/超管），操作写 `@Log` 审计。
- 外部数据只落 `poll_teacher`，不碰 `sys_user` 与名册；误同步可清表重拉。

## 6. 工作量

| 事项 | 估计 | 状态 |
| --- | --- | --- |
| 教师同步骨架（配置/客户端/服务/接口/建表/单测） | 0.5 人日 | 已完成 |
| 真实接口联调（字段映射、token、分页） | 1–2 人日 | 待接口 |
| 统一认证登录接入（前端回调页 + 后端 `/unified/login` + 灰度） | 3–5 人日 | 待接口 |
| 教师主数据与名册联动 | 1 人日 | 排期外 |

前置依赖：统一认证跳转参数、access-token 校验接口、数据中心教师接口地址与字段口径、回调域名白名单。

## 7. 待确认问题（给学校 / 信息中心）

1. 统一认证页跳转的 `params`（`clientId`、`redirectUri`、`state`）由谁生成、字段名是什么？
2. 后端“使用统一认证 api”校验 access-token 的地址、方法、返回字段？
3. 数据中心教师接口的地址、鉴权方式（固定 token / 先换短时 token）、分页与增量参数、字段命名？
4. `szdw`（所在单位）口径是否与名册一致（学院/部门全称）？离职教师是否仍需保留？
5. 是否有测试环境与 IP 白名单要求？

## 8. 风险与回滚

- 默认 `enabled=false`：不配即不生效，接口 404/超时都不影响启动与现有功能。
- `poll_teacher` 独立表，可 `DROP TABLE` 回滚；未参与计票与结果计算。
- 登录方案未落地，现有本地登录完全不受影响。

## 9. 本次验证记录（2026-12-03）

| 项 | 方式 | 结果 |
| --- | --- | --- |
| 编译打包 | `mvn -pl ruoyi-admin -am -DskipTests package`（JDK 21） | 通过 |
| 单元测试 | `mvn -pl ruoyi-poll -am test` | poll 模块 16/16 通过（新增 3 个教师同步用例：开关关闭拒绝、清洗去重、空结果不写库） |
| 启动冒烟 | 本地 MySQL `pollcz` 启动 `ruoyi-admin.jar`（端口 18080） | 启动成功；`/v3/api-docs/poll` 中出现 `/poll/teacher/config`、`/poll/teacher/list`、`/poll/teacher/sync` |
| 鉴权 | 未登录请求 `/poll/teacher/config` | 返回 401「认证失败，无法访问系统资源」，符合预期 |
| 建表 + upsert | 本地 MySQL 执行 `sql/migrate-2026-12-03-poll-teacher.sql` 与批量 upsert（测试行随后清理） | DDL 通过；二次写入按 `uk_gh` 更新，未产生重复行 |

> 说明：`poll_teacher` 仅在**本地开发库**建了表，远程库（192.168.12.36:3307/pollcz）未执行，上线前需按 4.8 步骤手工执行迁移。
