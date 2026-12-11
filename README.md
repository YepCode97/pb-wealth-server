# pb-wealth-server

面向香港私人银行及财富管理客群的内容展示型微信小程序 + 轻量化内容管理后台服务端（模块化单体）。

## 项目简介

- **定位**：无登录态信息收集、无交易、无审批流的内容展示与更新提醒服务，全面支持**繁体中文（默认首选）/ 简体中文 / 英语**三语内容管理与下发。
- **核心能力**：
  - 首页聚合展示、轮播图与置顶推荐（下线自动过滤）
  - 洞察文章（后台图文视频富文本 + 公众号原文中转）与活动（香港时间 `UTC+8` 自动归组）
  - 不登录一键订阅 + 服务号**动态带参临时二维码**免回小程序绑定 + 存量老粉同步
  - MySQL 批次/明细表持久化 + 状态机断点续推的多语公众号类目模板消息推送引擎（含测试推送与失败补推）
  - 轻量化单角色内容管理后台（JWT + Redis 即时失效、5 次登录失败锁定、AOP 操作日志）
  - 站点配置（分语种品牌宣传视频、FAQ、含版本号的首屏重要免责声明与隐私声明）

## 技术栈

| 分类 | 技术选型 | 说明 |
| :--- | :--- | :--- |
| 语言与运行时 | Java 17 | 统一编码 UTF-8，时区 `Asia/Hong_Kong`（UTC+8） |
| 应用框架 | Spring Boot 3.3.x | 单体模块化架构，轻量健康检查 `/actuator/health` |
| 持久层 | MyBatis-Plus 3.5.x + MySQL 8.0 | 业务表 `t_` 前缀，`BaseEntity` + `BaseMapperX` |
| 缓存与状态 | Redis（Spring Data Redis） | WxJava Token、24h 阅读量防刷、JWT 版本失效、登录限流 |
| 微信生态 | WxJava 4.x（`miniapp` + `mp`） | 香港主体开放平台、动态带参码、回调验签、类目模板消息 |
| 对象存储 | 腾讯云 COS / Local SPI | 公开展示媒体走 COS 公有读 + CDN，本地开发支持 `local` 模式 |
| 工具与文档 | MapStruct + Knife4j（OpenAPI 3） | 对象映射与接口契约文档 |
| 接入与部署 | Nginx + Docker Compose | HTTPS 终止、三类路由鉴权隔离、后台静态托管 |

## 项目结构

```text
pb-wealth-server/
├── AGENTS.md                       # AI 与团队协作唯一规则源
├── CLAUDE.md                       # @AGENTS.md 桥接入口
├── README.md                       # 项目说明与快速开始
├── pom.xml                         # 父级 Maven 聚合配置
├── pb-wealth-framework/            # 轻量通用业务开发框架（零业务耦合，可跨项目复用）
│   └── src/main/java/com/pb/wealth/framework/
│       ├── common/                 # Result / PageResult / PageRequest / BizException / JsonUtils
│       ├── web/                    # RequestContext / RawResponse / GlobalExceptionHandler
│       ├── mybatis/                # BaseEntity / BaseMapperX / 分页与审计自动填充
│       ├── redis/                  # 防刷去重 / 限流 / Token 版本失效辅助
│       ├── storage/                # FileStorageService SPI + LOCAL/COS 实现
│       ├── i18n/                   # LangCode(zh-HK/zh-CN/en) / LangContext / 回退工具
│       └── audit/                  # @OperationLog AOP 审计切面定义
├── pb-wealth-app/                  # 单体业务启动模块
│   ├── Dockerfile
│   └── src/main/java/com/pb/wealth/app/
│       ├── auth/                   # 静默匿名 Token / 管理员 JWT 鉴权
│       ├── content/                # 轮播图 / 文章 / 活动（一文三语）
│       ├── site/                   # 站点配置 / 分语种品牌视频 / FAQ / 含版本号合规声明
│       ├── subscribe/              # 匿名订阅 / 动态带参二维码 / 服务号回调 / 老粉同步
│       ├── push/                   # MySQL 批次明细状态机 / 多语模板消息推送
│       └── admin/                  # 单角色管理员安全 / 操作日志查询
├── deploy/                         # Docker Compose / Nginx 配置 / MySQL 备份脚本模板
└── docs/                           # 开发规范指南、建表 SQL 与变更计划
```

## 快速开始

### 环境要求

- JDK 17+
- Maven 3.9+
- MySQL 8.0+
- Redis 7.0+

### 本地开发

```bash
# 1. 编译全仓
mvn clean compile

# 2. 运行单元测试（不依赖外部 MySQL / Redis / 微信）
mvn test

# 3. 准备本地配置并启动（推荐通过环境变量覆盖敏感项）
mvn spring-boot:run -pl pb-wealth-app -Dspring-boot.run.profiles=local
```

### 容器化部署参考

参见 [deploy/docker-compose.yml](deploy/docker-compose.yml) 与 [deploy/.env.example](deploy/.env.example)，部署时确保 `/actuator/health` 仅在内网可访问。

## 文档导航

- [协作规则（AGENTS.md）](AGENTS.md)
- [文档索引](docs/README.md)
- [后端开发指南](docs/guide/development-guide.md)
- [数据库 SQL 规范](docs/sql/README.md)
