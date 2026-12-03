# 中层干部民主测评系统 · 后端

Spring Boot 4.1.2 + JDK 21 + MyBatis（XML）+ MySQL 8 + Redis + Druid。

## 快速开始

### 1. 数据库（用现成的）

不需要建库，直接连内网库：

| 项 | 值 |
|---|---|
| 地址 | `192.168.12.36:3307` |
| 库名 | `pollcz` |
| 账号 | `polltest` |
| 口令 | 找管理员要 |

库里已是 v3.1 结构（46 表：框架 31 + 业务 14 + `sys_user_sync`），含菜单补丁、6 条权重、默认账号。

> 只在完全离线的新机器上才需要自建：`mysql -uroot -p < sql/init.sql`，会 DROP 重建，别对着现网库跑。

### 2. 改配置

`ruoyi-admin/src/main/resources/application-druid.yml`：

```yaml
master:
  url: jdbc:mysql://192.168.12.36:3307/pollcz?useUnicode=true&characterEncoding=utf8&zeroDateTimeBehavior=convertToNull&useSSL=false&allowPublicKeyRetrieval=true&serverTimezone=GMT%2B8
  username: polltest
  password: CHANGE_ME     # ← 填 polltest 的口令
```

Redis 在 `application.yml` 的 `spring.data.redis`，默认 `localhost:6379` 无密码。

### 3. 启动

```bash
mvn -pl ruoyi-admin -am -DskipTests clean package
java -jar ruoyi-admin/target/ruoyi-admin.jar    # 需要 JDK 21
```

监听 **8080**。接口文档：`http://localhost:8080/swagger-ui/index.html`，选 `poll` 分组。

默认账号：`admin / admin123`（超管）、`zzb / admin123`（业务管理员）、`ry / admin123`。

## 业务代码在哪

```text
ruoyi-poll/src/main/java/com/ruoyi/poll/
├── controller/   9 个
│      PollBatchController      届次
│      PollUserController       名册
│      PollTargetController     对象（班子/干部两个 tab）
│      PollWeightController     权重规则 + 冻结权重
│      PollTaskController       任务、下发、撤回、进度、对账、归档
│      PollEvaluateController   测评端：待办、表单、提交、我的完成率
│      PollResultController     结果：排名、分项、参评率、导出
│      PollArchiveController    历届档案
│      PollSyncController       账号同步
├── service/      业务服务（接口 + impl）
├── support/
│   ├── domain/   双域领域层
│   │      PollDomain          组合接口（type/label）
│   │      TargetStore         对象读写（9 方法）
│   │      DetailStore         下发矩阵/明细/待办/提交（12 方法）
│   │      ResultStore         实时聚合/归档快照（10 方法）
│   │      BzDomain / GbDomain 两域实现
│   │      PollDomainRouter    按 target_type 选域（唯一 switch）
│   │      PollDomainSupport   分批写入/比率/公共校验
│   │      TargetImporter      导入模板（Hooks 注入域差异）
│   ├── ScoreCalculator.java   加权总分、并列排名、样本不足判定
│   └── PollGuard.java         下发锁定、有票保护
├── mapper/       11 个 MyBatis 接口
├── domain/       实体 + vo/
└── constant/     PollEnums（TargetType/Identity/Level）、PollConstants
```

SQL 全在 `ruoyi-poll/src/main/resources/mapper/poll/*.xml`。

## 表关系（业务主线）

```text
poll_batch 届
 └─ poll_user 名册（按届）        ┐
 └─ poll_bz_target / poll_gb_target 对象（按届） ┘
        ↓ 建任务
   poll_task（类型 + 状态 + 权重快照 weight_json）
        ↓ 下发（矩阵 = 名册 × 对象）
   poll_bz_detail / poll_gb_detail（谁评谁，0 未交 / 1 已交）
        ↓ 提交（匿名）
   poll_bz_result / poll_gb_result（身份 + 票根，不含工号）
        ↓ 结束归档
   poll_*_score_snapshot / poll_*_item_snapshot（只读快照）
```

## 接口分组

| 前缀 | 权限 | 说明 |
|---|---|---|
| `/poll/evaluate/**` | 登录即可 | 测评端：我的待办、表单、提交 |
| `/poll/batch/**` | `poll:batch:*` | 届次 |
| `/poll/roster/**` | `poll:roster:*` | 名册（导入/导出/增删改） |
| `/poll/target/**` | `poll:target:*` | 对象（班子/干部） |
| `/poll/weight/**` | `poll:weight:*` | 权重规则、冻结权重 |
| `/poll/task/**` | `poll:task:*` | 任务、下发、对账、归档 |
| `/poll/result/**` | `poll:result:*` | 结果查询与导出 |
| `/poll/archive/**` | 登录即可 | 历届档案 |
| `/poll/sync/**` | `poll:sync:*` | 账号同步 |

## 文档

**离线单文件版**：[`docs/项目文档.html`](docs/项目文档.html)（2.2 MB，浏览器直接打开，含全部设计文档 + SQL + 原型，无需联网）。

Markdown 源文件在 `docs/db-design/`：

| 文档 | 内容 |
|---|---|
| `TECH-STACK-2026-11-25.md` | 技术栈与版本基线 |
| `DATABASE-GUIDE-2026-11-22.md` | 46 表字段、索引、约束 |
| `DESIGN-2026-11-22-v3.md` | 数据库设计决策（双域、快照、匿名） |
| `BUSINESS-RULES-2026-11-25.md` | 业务规则与不变量 |
| `CODE-DESIGN-2026-11-25.md` | 后端代码设计（分层、双域路由、接口契约） |
| `DB-REVIEW-2026-11-25.md` | 数据库评审与修复记录 |
| `DEV-PROGRESS-2026-11-25.md` | 进度、验证记录、遗留项 |
| `CAS-LOGIN-IMPLEMENTATION-2026-11-26.html` | CAS 统一认证方案（未实施） |
| `deploy-pollcz-2026-11-25/` | 空库部署、数据导入、校验脚本 |
| `sql/remote-patch-20261126/` | 已有库的菜单补丁包（预检/执行/核对/回滚） |

## 其他仓库

- 前端：`chenzheng/chenzheng-ruoyiVue3`
- 老系统（JSP）：`guocai/oripoll`，仅作对照，勿在其上开发



