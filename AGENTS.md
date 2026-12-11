# 项目协作规则（pb-wealth-server）

本文件是所有编码代理（Codex / Claude / Antigravity 等）共用的项目级规则唯一事实源；`CLAUDE.md` 仅做 `@AGENTS.md` 桥接。用户当前指令优先；任何子模块补充规范不得放宽以下硬约束。

## 一、项目定位与事实源

`pb-wealth-server` 是面向香港私人银行及财富管理客群的内容展示型微信小程序 + 轻量化内容管理后台的服务端（模块化单体）。

- **技术基线**：Java 17、Spring Boot 3.3.x、MyBatis-Plus 3.5.x、WxJava 4.x（`miniapp` + `mp`）、Spring Data Redis、MySQL 8.0、MapStruct、Knife4j（OpenAPI 3）、Spring Boot Actuator（仅内网 `/actuator/health`）。
- **核心架构约束**：单应用模块化单体，**禁止引入** Spring Cloud、Nacos、Gateway、OpenFeign、Dubbo、RabbitMQ、Zipkin 或分布式集群组件，坚持最小功能闭环。
- **读取顺序**：
  1. 先读本文件与根目录 `README.md`。
  2. 编码前读取 [后端开发指南](docs/guide/development-guide.md)。
  3. 变更数据库结构时查阅 `docs/sql/`。

## 二、不可放宽的架构与开发约束

### 1. 模块与分层
- **模块职责**：
  - `pb-wealth-framework`：零业务耦合的通用业务开发框架（`common`、`web`、`mybatis`、`redis`、`storage`、`i18n`、`audit`）。**禁止反向依赖** `pb-wealth-app` 或写入业务 DTO/业务状态语义。
  - `pb-wealth-app`：单体业务启动模块，按领域分包：`auth`、`content`、`site`、`subscribe`、`push`、`admin`。
- **严格分层**：`Controller → Service → DAO (ServiceImpl) → Mapper (BaseMapperX)`。
  - Controller 只做入参校验、上下文获取、调用 Service 与返回结果，**不写业务编排或 SQL 查询**。
  - Service **不直接注入 Mapper 或拼接 `QueryWrapper`/`LambdaQueryWrapper`**，数据访问必须下沉至 DAO。
  - DAO 继承 MyBatis-Plus `ServiceImpl` 封装单表/复合查询；Mapper 继承 `BaseMapperX`。
- **通用能力复用**：统一响应使用 `Result<T>` / `PageResult<T>`，业务异常抛出 `BizException`，对象转换使用 MapStruct，JSON 序列化使用 `JsonUtils`，文件存储只依赖 `FileStorageService` SPI（不直接在业务 Service 中耦合腾讯云 COS SDK）。

### 2. 路由与安全隔离
- 严格区分三类入口，配合 Nginx 路由隔离：
  - `/api/mp/**`：小程序 C 端接口，由静默 `wx.login` 换取服务端签发的**匿名会话 Token**（含 `miniappOpenId` 与可选 `unionId`），**严禁信任前端直接传入的 `openId`/`unionId`**。
  - `/api/admin/**`：管理后台 B 端接口，使用管理员 JWT 鉴权；改密或停用账号时必须通过 Redis 版本号/黑名单使旧 JWT 即刻失效；连续登录失败 5 次锁定 15 分钟；禁止停用自身或最后一个启用管理员。
  - `/api/wx/callback/**`：微信服务号事件回调，必须执行微信签名校验；使用 `@RawResponse` 绕过统一 JSON 包装，并在 **5 秒内快速应答**（耗时逻辑异步幂等处理）。
- `/actuator/health` 仅用于 Docker/Nginx 内网存活探活，**不得对公网开放**其他 Actuator 端点。
- 禁止在代码、配置文件、测试或 Git 历史中提交真实密钥、AppSecret、COS SecretKey 或生产密码。

### 3. 数据、多语言与媒体规范
- **数据表规范**：业务表统一 `t_` 前缀，Entity 继承 `BaseEntity`（统一托管 `id`、`createTime`、`updateTime`、`deleted`），不重复定义公共审计字段；MySQL 8.0，字符集 `utf8mb4`，时间口径统一香港时间 `UTC+8`。
- **多语言口径（繁中首选）**：支持 `zh-HK`（默认繁体中文）、`zh-CN`（简体中文）、`en`（英语）。
  - 统一通过 `LangContext` 解析请求语种（默认 `zh-HK`）；
  - **文章与活动**：采用“一文三语”存储，缺省语种在对应语言视图下**过滤不展示**；
  - **轮播图、首页品牌入口、FAQ、合规声明**：临时缺失对应语种时**自动回退 `zh-HK`**；
  - **品牌宣传视频**：支持分语种配置，简/英未填时自动复用 `zh-HK` 默认视频。
- **合规声明版本门禁**：独立免责声明维护 `version` 版本号，后台显式触发升级时供小程序首屏重新提示确认。
- **对象存储**：公开展示图文/视频存 COS 公有读 + HTTPS/CDN；本地开发切换 `storage.type=local`，避免开发期强依赖云账号；数据库保存规范路径/URL，并做好上传文件大小、MIME 与路径穿越校验。

### 4. 核心业务闭环（订阅、阅读量与推送）
- **新访客无 `UnionID` 闭环**：未关注服务号的新访客 `code2Session` 可能无 `UnionID`，引导关注必须生成**服务号动态带参临时二维码**（携带匿名标识，30 天有效），在 `subscribe` 事件中通过 `qrscene_` 自动绑定 `miniappOpenId ↔ UnionID ↔ mpOpenId`。
- **阅读量防刷**：按 `miniappOpenId + articleId` 在 Redis 中 **24 小时去重**（后台文章与公众号原文中转均计入）。
- **推送持久化与安全**：批量模板消息必须落库 MySQL 推送批次表与明细表（唯一索引防重）+ 状态机异步限流推送与重启断点补偿；按订阅者 `preferred_lang` 匹配对应语种标题（缺失自动回退 `zh-HK`）；支持自选语种内部测试推送与失败明细一键补推；已成功全量推送文章默认禁止二次全量重推。

## 三、验证与 Git 规范

- **编译与测试**：Java 改动至少执行 `mvn clean compile`；核心逻辑、DAO、状态机与框架改动须补充单元测试并执行 `mvn test`（单元测试须 mock Redis/MySQL/WxJava/COS 外部依赖，不依赖外部环境即可运行）。
- **实证原则**：仅报告实际执行并验证通过的命令与结果；未运行真实外部联调（微信/COS/生产库）时必须明确标注。
- **Git 规范**：
  - 默认主分支 `main`；新文件作者注释统一 `pb-wealth`。
  - 提交信息使用中文 Conventional Commits：`<type>(<scope>): <subject>`（常用 `feat`、`fix`、`refactor`、`docs`、`test`、`chore`）。
  - 提交前核对 `git status --short` 与 `git diff --check`，显式暂存目标文件，**禁止 `git add .` / `git add -A`**；未经明确授权不自动 push 或改写历史。
