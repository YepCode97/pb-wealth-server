# 后端开发指南（pb-wealth-server）

本指南补充 `AGENTS.md` 中的日常开发约定，所有业务模块开发均应复用 `pb-wealth-framework`，避免重复造轮子。

## 1. 分层职责与包结构约定

每个领域包（如 `content`、`site`、`subscribe`、`push`、`admin`、`auth`）内部按统一职责组织：

```text
com.pb.wealth.app.<domain>/
├── controller/     # 仅做参数校验、路由映射与调用 Service；禁止编写 SQL 或业务逻辑
├── service/        # 业务编排与事务边界；只依赖 DAO 与其他领域 Service，不直接依赖 Mapper
├── dao/            # 继承 ServiceImpl<XxxMapper, XxxEntity>，封装 LambdaQueryWrapper/分页/聚合查询
├── mapper/         # 继承 BaseMapperX<XxxEntity>
├── entity/         # 继承 BaseEntity，对应数据库 t_ 表
├── dto/            # 请求入参 DTO（配合 jakarta.validation 注解）
├── vo/             # 响应出参 VO
└── converter/      # MapStruct 转换器
```

## 2. 路由前缀与鉴权规则

| 路径前缀 | 使用方 | 鉴权方式 | 响应包装 |
| :--- | :--- | :--- | :--- |
| `/api/mp/**` | 微信小程序 | 静默 `wx.login` 签发的匿名会话 Token | 统一 `Result<T>` |
| `/api/admin/**` | 内容管理后台 | 管理员 JWT + Redis 版本校验 | 统一 `Result<T>` |
| `/api/wx/callback/**` | 微信服务号服务端 | 微信签名验签 | `@RawResponse` 原样返回 |
| `/actuator/health` | Docker / Nginx 内网探活 | Nginx 阻断公网访问 | Spring Actuator JSON |

## 3. 多语言（繁[默认] / 简 / 英）开发约定

- 语种枚举统一使用 `LangCode`：`ZH_HK`（`zh-HK`，默认繁体中文）、`ZH_CN`（`zh-CN`，简体中文）、`EN`（`en`，英语）。
- C 端请求通过 Header `X-Lang` 或 Query `lang` 传入，由统一过滤器写入 `LangContext`（缺失或非法值默认回退 `zh-HK`）。
- **缺省展示策略**：
  - **文章与活动**：严格过滤，若目标语种未录入则不在该语种列表/详情中展示。
  - **轮播图、品牌入口、FAQ、免责/隐私声明、品牌宣传视频**：优先取目标语种，缺失时通过 `I18nFallbackUtils` 回退至 `zh-HK`。
- **模板消息推送**：读取订阅记录中的 `preferred_lang`，匹配目标语种标题，缺失自动回退 `zh-HK`，小程序跳转路径携带 `lang` 参数。

## 4. 对象存储与富文本约定

- 业务 Service 仅注入 `FileStorageService` 接口：
  - 本地开发（`storage.type=local`）：使用 `LocalFileStorageService`，无需腾讯云密钥即可完成上传与联调。
  - 预发/生产（`storage.type=cos`）：使用腾讯云 COS 公有读实现 + HTTPS/CDN 域名。
- 上传接口必须校验文件大小上限、允许的 MIME/后缀白名单并强制生成安全随机对象路径，严禁信任原始文件名拼接路径。

## 5. 推送状态机与事务边界

- 发起全量推送前必须检查：文章已发布 + 该文章尚未成功全量推送（防重复打扰）+ 分布式/Redis 并发防重锁。
- 推送批次（`t_push_batch`）与明细（`t_push_detail`，唯一索引 `(batch_id, mp_openid)`）在同一本地事务中落库，异步限流消费者逐条更新状态并在服务重启后由补偿任务继续未完成批次。
- 微信回调接口必须在 5 秒内返回 `success`，耗时逻辑（反查 `user/info`、回填 `UnionID`）通过有界异步线程池与幂等键处理。

## 6. 测试要求

- 新增或修改 `pb-wealth-framework` 工具类、核心 Service、状态机或安全逻辑时，必须补充 JUnit 5 单元测试。
- 单元测试严禁连接真实 MySQL、Redis、微信或 COS；外部依赖通过 Mockito 隔离。
