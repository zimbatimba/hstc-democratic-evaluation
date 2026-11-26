# 技术栈（2026-11-25 修订）

> 触发：团队确定后续使用 **Spring Boot 4 + JDK 21**。
> 基线：RuoYi-Vue **master（Spring Boot 4.x 分支）**，当前锁 Spring Boot **4.1.2**。
> 数据库 v3.1、前端页面和业务模块设计不变；变的是后端运行时和框架基线。

---

## 1. 结论

| 项 | 结论 |
|---|---|
| JDK | **21 LTS**（Boot 4 最低 17，推荐 21；团队定 21） |
| 框架 | **RuoYi-Vue master（Boot 4 分支）**，Spring Boot **4.1.2** |
| 迁移方式 | **换框架基线 + 移植 `ruoyi-poll`**，不是把本地 3.9.2 的 pom 改个版本号 |
| 数据库 | MySQL 8.4.11 不变；v3.1 的 16 张业务表不变 |
| 缓存 | Redis 不变（token / 验证码 / 缓存 / 后续 CAS nonce） |
| 前端 | Vue 3.5.26 + Element Plus 2.13.1 + Vite 6.4.1 不变 |
| 业务代码 | 小改：Jackson 2 → Jackson 3（或改用 fastjson2）、JJWT 0.9 → 0.13、Security 7 配置、springdoc 2 → 3 |

---

## 2. 版本对照

以 RuoYi master 的 `pom.xml` 为准（2026-11-25 拉取）：

| 层 | 现在（Boot 3 基线） | 新基线（Boot 4） | 影响 |
|---|---|---|---|
| JDK | 17.0.16 | **21 LTS** | 运行时升级；代码可用 21 语法 |
| RuoYi | 3.9.2 / Boot 3.5.16 | **master / Boot 4.1.2** | 框架基线整体替换 |
| Spring Framework | 6.2.x | **7.0.x** | 部分 API 移除/调整 |
| Spring Security | 6.x | **7.x** | 配置 DSL、授权管理器变化 |
| Servlet / Tomcat | 6.0 / 10.1 | **6.1 / 11** | 内嵌容器升级 |
| MyBatis starter | 3.0.5 | **4.1.0** | 配置兼容，XML 不变 |
| PageHelper | 2.1.1 | **4.1.1** | 分页插件升级 |
| Druid | `druid-spring-boot-3-starter` 1.2.28 | **`druid-spring-boot-4-starter` 1.2.28** | 换 starter 坐标 |
| JJWT | 0.9.1（单包） | **0.13.0（api/impl/jackson）** | Token 代码要按新 API 改 |
| springdoc | 2.9.0 | **3.2.0** | Boot 4 专用；注解不变 |
| POI | 5.5.1 | **6.0.0** | Excel 工具跟着框架走 |
| fastjson2 | 2.0.64 | **2.0.66** | 基本无感 |
| Velocity | 2.3 | **2.4.1** | 代码生成模板 |
| OSHI | 7.4.4 | **7.7.3** | 监控信息 |
| Jackson | 2.x（`com.fasterxml.jackson`） | **3.x（`tools.jackson`）** | 自定义 JSON 代码要改 |
| MySQL | 8.4.11 | 8.4.11 | 不变 |
| Redis | 6379 / db2 | 不变 | 本机仍未启动 |
| Vue / Element Plus / Vite | 3.5.26 / 2.13.1 / 6.4.1 | 不变 | 前端不动 |
| Node | 24.15.0 | 24.15.0 | 不变 |

参考：
- Spring Boot 4 系统要求（Java 17+，Servlet 6.1 / Tomcat 11）：[docs.spring.io](https://docs.spring.io/spring-boot/4.0/system-requirements.html)
- RuoYi-Vue 多版本分支说明（master 为 Boot 4.x）：[doc.ruoyi.vip](https://doc.ruoyi.vip/ruoyi-vue/)
- RuoYi master pom（Boot 4.1.2、JJWT 0.13.0、springdoc 3.2.0）：[gitee.com](https://gitee.com/y_project/RuoYi-Vue/blob/master/pom.xml)
- springdoc 3.x 对应 Boot 4：[springdoc.org](https://springdoc.org/)

> 说明：Spring Boot 当前最新稳定是 4.2.x，但 **RuoYi master 锁的是 4.1.2**。建议跟 RuoYi 的版本，不单独追 4.2，等 RuoYi 升级再跟。

---

## 3. 为什么不能只改版本号

Spring Boot 4 不是 3.5 的小版本，它换了四样东西：

1. **Spring Framework 7**：部分 6.x 的 API 被移除或改了签名；
2. **Spring Security 7**：`SecurityFilterChain` 的 DSL、授权规则写法都变了；
3. **Servlet 6.1 / Tomcat 11**：`jakarta.servlet` 版本上调；
4. **Jackson 3**：包名从 `com.fasterxml.jackson` 换到 `tools.jackson`。

本地 `RuoYi-Vue-springboot3` 是 **3.9.2 + Boot 3.5.16**，直接改 pom 会在 Security 配置、Jackson 导入、第三方 starter 上连续报错。正确路径是：

> **以 RuoYi-Vue master（Boot 4 分支）为基线，把 `ruoyi-poll` 模块和菜单 SQL 移植过去。**

RuoYi master 已经把 Security 7 / Jackson 3 / Druid boot-4 starter / JJWT 0.13 / springdoc 3 都适配好了，我们只需要处理业务模块里的少量 Jackson 2 代码。

---

## 4. 业务代码影响清单

`ruoyi-poll` 里目前只有 3 处 Jackson 2：

| 文件 | 用法 | 处理 |
|---|---|---|
| `PollEvaluateServiceImpl` | `ObjectMapper`、`JsonNode` 解析 `weight_json` / `sub_items_json` | 改用 **fastjson2**（项目已有依赖），或换 Jackson 3 的 `tools.jackson.databind` |
| `PollTaskDetail` | `@JsonFormat` 日期格式 | 确认 Jackson 3 注解包名；不行就改全局日期格式或去掉注解 |

其他：

- **JJWT**：业务模块没有直接 import，Token 逻辑在 `ruoyi-framework`，RuoYi master 已按 0.13 改好；
- **Spring Security 7**：`@PreAuthorize("@ss.hasPermi(...)")` 不变；CAS 接入要按 Security 7 的 DSL 写；
- **springdoc 3**：`@Tag` / `@Operation` 注解不变，配置分组可能要微调；
- **POI 6**：`ExcelUtil` 在框架里，业务代码只传实体和表头，基本不动；
- **MyBatis 4 starter**：Mapper XML 和接口不变；
- **Druid**：只换 starter 坐标，配置项不变；
- **Kaptcha**：RuoYi master 仍是 2.3.3，先在 JDK 21 上验证；有问题换 EasyCaptcha；
- **Quartz**：Boot 4 管理的版本，`sys_job` 表不变。

---

## 5. 迁移步骤

1. **装 JDK 21**：当前机器只有 1.8 和 17，先装 Temurin 21 并切 `JAVA_HOME`；
2. **拉 RuoYi-Vue master**（Boot 4 分支）到新分支 `boot4`，`java.version` 设 21；
3. **移植 `ruoyi-poll`**：controller / service / mapper / domain / XML / 菜单 SQL 整体搬过去；
4. **修编译**：Jackson 2 的 3 处、JJWT（框架已改）、Security 7 配置、springdoc 3；
5. **起依赖**：MySQL 8.4.11、Redis 6379；先跑登录/菜单/CRUD 冒烟；
6. **跑业务链路**：建届 → 名册 → 对象 → 权重 → 下发 → 投票 → 结果 → 归档；
7. **保留 Boot 3 分支**（`refactor/v3`）作为回退，直到 Boot 4 全链路通过；
8. 数据库 v3.1 不动，前端不动。

---

## 6. 本机准备清单

| 项 | 现状 | 要做什么 |
|---|---|---|
| JDK 21 | 未安装（只有 1.8 / 17.0.16） | 装 Temurin 21，IDEA 里切 SDK |
| Maven | 未安装，项目也没有 `mvnw` | 用 IDEA 自带 Maven，或装 Maven 3.9.x |
| MySQL | 8.4.11 已运行 | 不用动 |
| Redis | 6379 未启动 | 先启动 Redis，否则登录直接报错 |
| Node | 24.15.0 已装 | 不用动 |
| 前端依赖 | 已有 `node_modules` | 不用动 |

---

## 7. 风险与待确认

| # | 风险 | 处理 |
|---|---|---|
| 1 | RuoYi master 锁 4.1.2，Boot 最新 4.2.x | 跟 RuoYi，不单独追；等 RuoYi 升级再跟 |
| 2 | Jackson 3 注解包名/API 变化 | 优先把业务 JSON 换成 fastjson2，减少 Jackson 依赖面 |
| 3 | Kaptcha 2.3.3 年久 | JDK 21 上先验证；不行换 EasyCaptcha |
| 4 | Security 7 下 CAS 接入 | 按新 DSL 写 filter/handler，nonce 存 Redis |
| 5 | 第三方库对 Boot 4 的适配 | 以 RuoYi master 的版本为准，不自行升级 |
| 6 | 前端是否跟 RuoYi-Vue3 master | 当前 3.9.2 可继续用，接口不变 |

---

## 8. 一句话

**JDK 21 + Spring Boot 4.1.2 + RuoYi master（Boot 4 分支）**；数据库和前端不动，业务代码只改 Jackson 那几处，迁移的关键是“换框架基线”，不是“升级依赖”。
