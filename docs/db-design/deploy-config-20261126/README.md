# 后端远程环境配置（2026-11-26）

配合 `db-design/sql/remote-patch-20261126/` 的 SQL 补丁使用：SQL 把**库**准备好，本目录把**后端**指到远程库。

## 先分清现状

| 场景 | 配置文件 | 现状 |
|---|---|---|
| 本地开发 | `ruoyi-admin/src/main/resources/application.yml` + `application-druid.yml` | 指向 `localhost:3306/pollcz`，Redis 本机无密码 |
| 远程部署 | 本目录 `application-prod.yml`（外置） | 指向 `192.168.12.36:3307/pollcz` |

**不要直接改本地那两个文件去连远程**——本地冒烟、回归、归档演练都依赖 localhost，改了会全断。远程部署用外置覆盖。

## 方案 A：外置覆盖（推荐，密码不进 jar）

服务器目录：

```
/opt/ruoyi/
├── ruoyi-admin.jar
├── config/
│   └── application-prod.yml      ← 本目录文件放这里
├── uploadPath/                    ← 需存在且可写
└── logs/                          ← 需存在且可写
```

启动命令：

```bash
cd /opt/ruoyi
export DB_PASSWORD='远程库口令'
export TOKEN_SECRET='至少32位随机串，可用 openssl rand -hex 32 生成'
export REDIS_HOST=127.0.0.1
export REDIS_PASSWORD=''
export REDIS_DATABASE=0
export UPLOAD_PATH=/opt/ruoyi/uploadPath
export LOG_FILE=/opt/ruoyi/logs/ruoyi-admin.log

java -jar ruoyi-admin.jar \
  --spring.profiles.active=druid,prod \
  --spring.config.additional-location=file:/opt/ruoyi/config/
```

> profile 顺序很重要：`druid,prod` 表示先加载 `application-druid.yml`，再用 `application-prod.yml` 覆盖。
> 写反成 `prod,druid` 会被 jar 内的本地数据源覆盖回去。

用 systemd 托管时，把上面的 `export` 换成 `Environment=` 或 `EnvironmentFile=` 即可，不要写在 jar 里。

## 方案 B：直接替换 jar 内配置（仅内网临时环境）

把 `application-druid-remote.yml` 的内容覆盖到
`ruoyi-admin/src/main/resources/application-druid.yml`，重新打包。

缺点：库口令留在构建产物里，换环境要重新打包。**正式环境不建议。**

## 必须改的 7 项

| 配置 | 位置 | 说明 |
|---|---|---|
| `DB_PASSWORD` | 环境变量 | 远程 `polltest` 口令，必填无默认 |
| `TOKEN_SECRET` | 环境变量 | 默认 `abcdefghijklmnopqrstuvwxyz` 是公开值，必须换；不设置启动失败 |
| `REDIS_*` | 环境变量 | 远程服务器 Redis 地址/密码；**不能再用 localhost 的假设** |
| `UPLOAD_PATH` | 环境变量 | Linux 路径，需提前 `mkdir -p` |
| `springdoc.swagger-ui.enabled` | 已默认 false | 生产关 Swagger |
| Druid 监控台 | 已默认 false | 需要时再开，并限制 `DRUID_CONSOLE_ALLOW` |
| **验证码开关** | **数据库** `sys_config` | yaml 里没有！见下 |

验证码开关在库里，不在 yaml：

```sql
update sys_config set config_value = 'true'
where config_key = 'sys.account.captchaEnabled';
```

（本地开发为了自动化测试改成了 `false`，远程/生产必须改回 `true`。）

## 和 SQL 补丁的配合顺序

1. 远程库跑 `remote-patch-20261126/00 → 01 → 02`（菜单/权限）
2. 远程库确认 `sys_config` 验证码 = true（上面那句）
3. 服务器放 `application-prod.yml`，设好环境变量
4. 启动后端，看日志里 Druid 连接池是否初始化成功
5. 前端 `npm run build:prod` 后部署 dist，Nginx 反代到 8080
6. 浏览器登录，确认左侧出现「届次/名册/对象/权重/测评任务/结果查询/账号同步」

## 启动后自检

```bash
# 端口
ss -lntp | grep 8080

# 健康检查（RuoYi 无 actuator，用登录接口）
curl -s -X POST http://127.0.0.1:8080/login \
  -H 'Content-Type: application/json' \
  -d '{"username":"admin","password":"admin123"}'
# 期望：{"msg":"操作成功","code":200,"token":"..."}
```

若登录返回验证码错误，说明库里 `captchaEnabled` 还是 true 而前端没传 code——要么前端带验证码，要么按上面 SQL 关掉。

## 常见启动报错

| 报错 | 原因 | 处理 |
|---|---|---|
| `Access denied for user 'polltest'` | 口令错 / 账号无远程权限 | 核对 `DB_PASSWORD`，确认 `polltest@%` 已授权 |
| `Communications link failure` | 3307 不通 / 防火墙 | `telnet 192.168.12.36 3307` |
| `SSL Connection / Public Key Retrieval` | 远程 MySQL 未开 SSL | 已用 `useSSL=false&allowPublicKeyRetrieval=true` |
| `Could not resolve placeholder 'DB_PASSWORD'` | 环境变量没设 | 按上面 export，或改用 `EnvironmentFile` |
| `Unable to connect to Redis` | Redis 地址/密码不对 | 核对 `REDIS_*`；远程 Redis 若有密码必须填 |
| `Table 'pollcz.poll_bz_target' doesn't exist` | 远程库还没跑 v3.1 结构补丁 | 先跑部署包 `01/02/03`，再跑菜单补丁 |
| `Table 'pollcz.QRTZ_LOCKS' doesn't exist` | 大小写敏感库 + 只有小写 qrtz 表 | 见部署包 `06_audit_leftovers.sql` / `07_cleanup_leftovers.sql` |

## 安全清单

- 口令只走环境变量 / 密钥管理，不进 git、不进镜像、不进日志
- `TOKEN_SECRET` 每环境独立
- Druid 监控台与 Swagger 生产关闭
- 数据库账号最小权限（正式环境不建议直接给 `polltest` 全库 DDL 权限，运行账号只需 DML）
- 若经 Nginx，`X-Forwarded-For` 要透传并开 `ruoyi.addressEnabled=true`
