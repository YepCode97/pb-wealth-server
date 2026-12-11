-- =============================================================================
-- pb-wealth-server 数据库初始化建表脚本（MySQL 8.0）
-- 说明：
--   1. 字符集 utf8mb4，排序规则 utf8mb4_0900_ai_ci，时间口径统一香港时间 UTC+8
--   2. 全表零物理外键，关联一致性由应用层事务保障；业务表统一 t_ 前缀
--   3. 公共审计字段（id / create_time / update_time / deleted）由 BaseEntity 托管
--   4. 多语言策略：文章与活动拆独立 i18n 子表（支持按语种高效分页与严格过滤）；
--      轮播图 / FAQ / 站点配置 / 合规声明采用 JSON 多语字段（缺失自动回退 zh-HK）
-- =============================================================================

SET NAMES utf8mb4;
SET time_zone = '+08:00';

-- -----------------------------------------------------------------------------
-- 1. 管理员账号表（单角色，支持改密/停用即时失效旧 JWT）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_admin_user` (
    `id`            BIGINT       NOT NULL COMMENT '主键ID（雪花ID）',
    `username`      VARCHAR(64)  NOT NULL COMMENT '登录账号（唯一）',
    `password_hash` VARCHAR(128) NOT NULL COMMENT 'BCrypt 密码哈希',
    `display_name`  VARCHAR(64)  NOT NULL COMMENT '管理员显示名称',
    `status`        TINYINT      NOT NULL DEFAULT 1 COMMENT '账号状态：1-启用，0-停用',
    `token_version` INT          NOT NULL DEFAULT 1 COMMENT 'JWT 令牌版本号（改密或停用时递增，配合 Redis 即时失效旧令牌）',
    `last_login_at` DATETIME     NULL COMMENT '最近登录时间（UTC+8）',
    `last_login_ip` VARCHAR(64)  NULL COMMENT '最近登录IP',
    `create_time`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`   DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`       TINYINT      NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_admin_username` (`username`),
    KEY `idx_admin_status` (`status`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='内容管理后台管理员账号表';

-- -----------------------------------------------------------------------------
-- 2. 后台操作审计日志表（AOP 自动记录）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_operation_log` (
    `id`            BIGINT        NOT NULL COMMENT '主键ID',
    `operator_id`   BIGINT        NULL COMMENT '操作人ID（未登录态可空）',
    `operator_name` VARCHAR(64)   NULL COMMENT '操作人账号名',
    `module`        VARCHAR(32)   NOT NULL COMMENT '业务模块（AUTH/ACCOUNT/BANNER/ARTICLE/ACTIVITY/PUSH/SITE/LEGAL）',
    `action`        VARCHAR(64)   NOT NULL COMMENT '操作动作（LOGIN/CREATE/UPDATE/PUBLISH/OFFLINE/SEND_PUSH等）',
    `request_uri`   VARCHAR(255)  NOT NULL COMMENT '请求路径',
    `http_method`   VARCHAR(16)   NOT NULL COMMENT 'HTTP方法',
    `client_ip`     VARCHAR(64)   NULL COMMENT '客户端IP',
    `success`       TINYINT       NOT NULL DEFAULT 1 COMMENT '执行结果：1-成功，0-失败',
    `error_message` VARCHAR(512)  NULL COMMENT '失败原因摘要',
    `cost_ms`       BIGINT        NOT NULL DEFAULT 0 COMMENT '执行耗时（毫秒）',
    `operate_time`  DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '操作时间（UTC+8）',
    `create_time`   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`   DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`       TINYINT       NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    KEY `idx_oplog_time` (`operate_time`),
    KEY `idx_oplog_module_time` (`module`, `operate_time`),
    KEY `idx_oplog_operator` (`operator_id`, `operate_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='内容管理后台关键操作审计日志表';

-- -----------------------------------------------------------------------------
-- 3. 首页轮播图表（最多 5 张启用，三语 JSON 维护，缺失回退 zh-HK）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_banner` (
    `id`             BIGINT      NOT NULL COMMENT '主键ID',
    `title_i18n`     JSON        NOT NULL COMMENT '三语标题 JSON：{"zh-HK":"...","zh-CN":"...","en":"..."}',
    `image_url_i18n` JSON        NOT NULL COMMENT '三语图片 URL JSON（COS 公有读）：{"zh-HK":"...","zh-CN":"...","en":"..."}',
    `target_type`    VARCHAR(16) NOT NULL COMMENT '跳转目标类型：ARTICLE-文章，ACTIVITY-活动',
    `target_id`      BIGINT      NOT NULL COMMENT '跳转目标内容ID',
    `sort_order`     INT         NOT NULL DEFAULT 0 COMMENT '排序权重（升序展示，越小越靠前）',
    `enabled`        TINYINT     NOT NULL DEFAULT 1 COMMENT '是否启用：1-启用，0-停用',
    `create_time`    DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`    DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`        TINYINT     NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    KEY `idx_banner_enabled_sort` (`enabled`, `deleted`, `sort_order`),
    KEY `idx_banner_target` (`target_type`, `target_id`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小程序首页轮播图表';

-- -----------------------------------------------------------------------------
-- 4. 洞察文章主表（兼容后台图文视频与自有公众号原文）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_article` (
    `id`              BIGINT      NOT NULL COMMENT '主键ID',
    `source_type`     VARCHAR(16) NOT NULL COMMENT '内容来源：CMS-后台录入，MP_ARTICLE-自有公众号原文',
    `column_code`     VARCHAR(32) NOT NULL COMMENT '固定栏目编码（第一行筛选）',
    `tag_code`        VARCHAR(32) NOT NULL COMMENT '固定标签编码（第二行筛选）',
    `publish_date`    DATE        NOT NULL COMMENT '对外展示发布日期（UTC+8）',
    `publish_time`    DATETIME    NULL COMMENT '实际发布时间（用于列表倒序排序）',
    `status`          VARCHAR(16) NOT NULL DEFAULT 'DRAFT' COMMENT '状态：DRAFT-草稿，PUBLISHED-已发布，OFFLINE-已下线',
    `home_pinned`     TINYINT     NOT NULL DEFAULT 0 COMMENT '是否首页置顶：1-置顶，0-否',
    `home_pin_sort`   INT         NOT NULL DEFAULT 0 COMMENT '首页置顶排序权重（升序）',
    `view_count`      BIGINT      NOT NULL DEFAULT 0 COMMENT '累计有效阅读量（Redis 24h 去重后递增）',
    `full_pushed`     TINYINT     NOT NULL DEFAULT 0 COMMENT '是否已成功全量推送：1-已推（默认禁止二次全量重推），0-未推',
    `last_push_time`  DATETIME    NULL COMMENT '最近一次全量推送时间（UTC+8）',
    `create_time`     DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`     DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`         TINYINT     NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    KEY `idx_article_list` (`status`, `deleted`, `column_code`, `tag_code`, `publish_time`),
    KEY `idx_article_home` (`status`, `deleted`, `home_pinned`, `home_pin_sort`, `publish_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='洞察-投资观点文章主表';

-- -----------------------------------------------------------------------------
-- 5. 洞察文章多语言内容子表（一文三语，缺省语种严格不展示）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_article_i18n` (
    `id`              BIGINT        NOT NULL COMMENT '主键ID',
    `article_id`      BIGINT        NOT NULL COMMENT '关联文章主表ID',
    `lang`            VARCHAR(10)   NOT NULL COMMENT '语种代码：zh-HK（必填）/ zh-CN / en',
    `title`           VARCHAR(200)  NOT NULL COMMENT '文章标题',
    `cover_url`       VARCHAR(512)  NOT NULL COMMENT '头图与分享封面 URL（建议兼顾 5:4 分享安全区）',
    `summary`         VARCHAR(1000) NULL COMMENT '重点速览（Key Takeaways，后台录入模式使用）',
    `content_html`    MEDIUMTEXT    NULL COMMENT '图文视频富文本 HTML 正文（source_type=CMS 时使用）',
    `disclaimer_html` TEXT          NULL COMMENT '文末免责声明（空则展示站点对应语种默认免责声明）',
    `mp_article_url`  VARCHAR(1000) NULL COMMENT '已关联自有公众号原文链接（source_type=MP_ARTICLE 时使用）',
    `create_time`     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`     DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`         TINYINT       NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_article_lang` (`article_id`, `lang`),
    KEY `idx_article_i18n_lang` (`lang`, `deleted`, `article_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='洞察文章多语言内容子表';

-- -----------------------------------------------------------------------------
-- 6. 洞察活动主表（按香港时间 UTC+8 end_time 自动归组即将举行/往期）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_activity` (
    `id`            BIGINT      NOT NULL COMMENT '主键ID',
    `source_type`   VARCHAR(16) NOT NULL COMMENT '正文模式：CMS-图文视频富文本，MP_ARTICLE-自有公众号原文',
    `start_time`    DATETIME    NOT NULL COMMENT '活动开始时间（香港时间 UTC+8）',
    `end_time`      DATETIME    NOT NULL COMMENT '活动结束时间（香港时间 UTC+8，用于自动归组）',
    `status`        VARCHAR(16) NOT NULL DEFAULT 'DRAFT' COMMENT '状态：DRAFT-草稿，PUBLISHED-已发布，OFFLINE-已下线',
    `home_pinned`   TINYINT     NOT NULL DEFAULT 0 COMMENT '是否首页置顶：1-置顶，0-否',
    `home_pin_sort` INT         NOT NULL DEFAULT 0 COMMENT '首页置顶排序权重（升序）',
    `create_time`   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`       TINYINT     NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    KEY `idx_activity_group` (`status`, `deleted`, `end_time`, `start_time`),
    KEY `idx_activity_home` (`status`, `deleted`, `home_pinned`, `home_pin_sort`, `start_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='洞察-活动主表';

-- -----------------------------------------------------------------------------
-- 7. 洞察活动多语言内容子表（一活动三语，缺省语种严格不展示）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_activity_i18n` (
    `id`             BIGINT        NOT NULL COMMENT '主键ID',
    `activity_id`    BIGINT        NOT NULL COMMENT '关联活动主表ID',
    `lang`           VARCHAR(10)   NOT NULL COMMENT '语种代码：zh-HK（必填）/ zh-CN / en',
    `title`          VARCHAR(200)  NOT NULL COMMENT '活动名称',
    `cover_url`      VARCHAR(512)  NOT NULL COMMENT '活动主视觉与分享封面 URL（兼顾 5:4 安全区）',
    `location`       VARCHAR(300)  NOT NULL COMMENT '活动地点（小程序详情页支持一键复制）',
    `guests_json`    JSON          NULL COMMENT '嘉宾动态列表 JSON：[{"avatarUrl":"...","name":"...","title":"...","bio":"..."}]',
    `content_html`   MEDIUMTEXT    NULL COMMENT '图文视频富文本 HTML 正文（source_type=CMS 时使用）',
    `mp_article_url` VARCHAR(1000) NULL COMMENT '已关联自有公众号原文链接（source_type=MP_ARTICLE 时使用）',
    `create_time`    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`    DATETIME      NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`        TINYINT       NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_activity_lang` (`activity_id`, `lang`),
    KEY `idx_activity_i18n_lang` (`lang`, `deleted`, `activity_id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='洞察活动多语言内容子表';

-- -----------------------------------------------------------------------------
-- 8. 常见问题 FAQ 表（三语 JSON 维护，缺失回退 zh-HK，前端手风琴交互）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_faq` (
    `id`            BIGINT   NOT NULL COMMENT '主键ID',
    `question_i18n` JSON     NOT NULL COMMENT '三语问题 JSON：{"zh-HK":"...","zh-CN":"...","en":"..."}',
    `answer_i18n`   JSON     NOT NULL COMMENT '三语回答 JSON：{"zh-HK":"...","zh-CN":"...","en":"..."}',
    `sort_order`    INT      NOT NULL DEFAULT 0 COMMENT '排序权重（升序）',
    `enabled`       TINYINT  NOT NULL DEFAULT 1 COMMENT '是否启用：1-启用，0-停用',
    `create_time`   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`   DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`       TINYINT  NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    KEY `idx_faq_enabled_sort` (`enabled`, `deleted`, `sort_order`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='联系我们-常见问题 FAQ 表';

-- -----------------------------------------------------------------------------
-- 9. 站点全局配置表（品牌入口/联系信息/分语种品牌视频/默认免责声明/粉丝同步状态）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_site_config` (
    `id`           BIGINT       NOT NULL COMMENT '主键ID',
    `config_key`   VARCHAR(64)  NOT NULL COMMENT '配置键（唯一，如 home_brand_entry / contact_info / brand_video / article_default_disclaimer / mp_fans_sync_status）',
    `config_value` JSON         NOT NULL COMMENT '结构化 JSON 配置值（支持三语结构）',
    `remark`       VARCHAR(255) NULL COMMENT '配置说明',
    `create_time`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`  DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`      TINYINT      NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_site_config_key` (`config_key`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='站点基础配置表';

-- -----------------------------------------------------------------------------
-- 10. 合规声明文档表（含版本号，支持首屏重要免责声明重弹闭环）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_legal_doc` (
    `id`           BIGINT      NOT NULL COMMENT '主键ID',
    `doc_type`     VARCHAR(32) NOT NULL COMMENT '文档类型：IMPORTANT_NOTICE-首屏重要声明，DISCLAIMER-独立免责声明，PRIVACY_POLICY-隐私声明',
    `version`      INT         NOT NULL DEFAULT 1 COMMENT '文档版本号（重大更新递增时触发小程序首屏重新确认）',
    `title_i18n`   JSON        NOT NULL COMMENT '三语标题 JSON',
    `content_i18n` JSON        NOT NULL COMMENT '三语正文 HTML/文本 JSON',
    `create_time`  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`  DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`      TINYINT     NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_legal_doc_type` (`doc_type`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='合规与免责声明文档表';

-- -----------------------------------------------------------------------------
-- 11. 小程序匿名访客与订阅态表（不采集姓名/手机/头像昵称）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_anon_user` (
    `id`               BIGINT      NOT NULL COMMENT '主键ID（匿名用户内部ID）',
    `miniapp_openid`   VARCHAR(64) NOT NULL COMMENT '微信小程序 OpenID（唯一）',
    `union_id`         VARCHAR(64) NULL COMMENT '微信开放平台 UnionID（未关注新访客首次可能为空，关注带参码后自动回填）',
    `subscribed`       TINYINT     NOT NULL DEFAULT 0 COMMENT '小程序更新提醒订阅态：1-已订阅，0-未订阅/已取消',
    `preferred_lang`   VARCHAR(10) NOT NULL DEFAULT 'zh-HK' COMMENT '访客偏好语种：zh-HK（默认）/ zh-CN / en',
    `subscribe_time`   DATETIME    NULL COMMENT '最近订阅时间（UTC+8）',
    `unsubscribe_time` DATETIME    NULL COMMENT '最近取消订阅时间（UTC+8）',
    `last_active_time` DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '最近静默活跃时间（UTC+8）',
    `create_time`      DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`      DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`          TINYINT     NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_anon_miniapp_openid` (`miniapp_openid`),
    KEY `idx_anon_union_id` (`union_id`),
    KEY `idx_anon_subscribed` (`subscribed`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='小程序匿名访客与订阅态表';

-- -----------------------------------------------------------------------------
-- 12. 服务号粉丝关注映射表（实时回调维护 + 定时/手动存量同步）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_mp_fans` (
    `id`            BIGINT      NOT NULL COMMENT '主键ID',
    `mp_openid`     VARCHAR(64) NOT NULL COMMENT '客户服务号 OpenID（唯一）',
    `union_id`      VARCHAR(64) NULL COMMENT '微信开放平台 UnionID',
    `followed`      TINYINT     NOT NULL DEFAULT 1 COMMENT '关注状态：1-已关注，0-已取关',
    `follow_time`   DATETIME    NULL COMMENT '最近关注时间（UTC+8）',
    `unfollow_time` DATETIME    NULL COMMENT '最近取关时间（UTC+8）',
    `sync_time`     DATETIME    NULL COMMENT '最近同步时间（UTC+8）',
    `create_time`   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`   DATETIME    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`       TINYINT     NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_mp_fans_openid` (`mp_openid`),
    KEY `idx_mp_fans_union_followed` (`union_id`, `followed`, `deleted`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='客户服务号粉丝关注映射表';

-- -----------------------------------------------------------------------------
-- 13. 服务号动态带参临时二维码绑定记录表（修复新访客 code2Session 无 UnionID 断点）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_mp_qr_scene` (
    `id`             BIGINT       NOT NULL COMMENT '主键ID',
    `scene_str`      VARCHAR(64)  NOT NULL COMMENT '微信临时二维码场景字符串（唯一，如 sub_<anonUserId>_<rand>）',
    `anon_user_id`   BIGINT       NOT NULL COMMENT '关联小程序匿名用户ID',
    `miniapp_openid` VARCHAR(64)  NOT NULL COMMENT '关联小程序 OpenID',
    `ticket`         VARCHAR(256) NOT NULL COMMENT '微信二维码 Ticket',
    `qr_url`         VARCHAR(512) NOT NULL COMMENT '二维码图片展示 URL',
    `expire_at`      DATETIME     NOT NULL COMMENT '二维码过期时间（最长 30 天，UTC+8）',
    `bound_mp_openid` VARCHAR(64) NULL COMMENT '扫码关注后回填的服务号 OpenID',
    `bound_at`       DATETIME     NULL COMMENT '完成扫码关注绑定时间（UTC+8）',
    `create_time`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`        TINYINT      NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_qr_scene_str` (`scene_str`),
    KEY `idx_qr_anon_expire` (`anon_user_id`, `expire_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='服务号动态带参临时二维码绑定表';

-- -----------------------------------------------------------------------------
-- 14. 公众号类目模板消息推送批次表（持久化状态机，支持断点续推与测试推送）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_push_batch` (
    `id`              BIGINT       NOT NULL COMMENT '主键ID（批次ID）',
    `article_id`      BIGINT       NOT NULL COMMENT '推送关联的文章ID（支持后台文与公众号原文）',
    `push_type`       VARCHAR(16)  NOT NULL COMMENT '推送类型：FULL-全量推送，TEST-内部测试推送',
    `test_lang`       VARCHAR(10)  NULL COMMENT '测试推送自选语种（仅 push_type=TEST）',
    `test_mp_openid`  VARCHAR(64)  NULL COMMENT '测试推送目标服务号 OpenID（仅 push_type=TEST）',
    `target_count`    INT          NOT NULL DEFAULT 0 COMMENT '本批次目标触达总人数',
    `success_count`   INT          NOT NULL DEFAULT 0 COMMENT '发送成功人数',
    `fail_count`      INT          NOT NULL DEFAULT 0 COMMENT '发送失败人数',
    `status`          VARCHAR(24)  NOT NULL DEFAULT 'PENDING' COMMENT '批次状态：PENDING-待执行，PROCESSING-推送中，COMPLETED-全部成功，PARTIAL_FAILED-部分失败，FAILED-全部失败',
    `operator_id`     BIGINT       NOT NULL COMMENT '发起推送的管理员ID',
    `operator_name`   VARCHAR(64)  NOT NULL COMMENT '发起推送的管理员账号名',
    `started_at`      DATETIME     NULL COMMENT '开始推送时间（UTC+8）',
    `finished_at`     DATETIME     NULL COMMENT '推送结束时间（UTC+8）',
    `create_time`     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`     DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`         TINYINT      NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    KEY `idx_push_batch_article` (`article_id`, `push_type`, `status`),
    KEY `idx_push_batch_status` (`status`, `create_time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='公众号模板消息推送批次表';

-- -----------------------------------------------------------------------------
-- 15. 公众号类目模板消息推送明细表（唯一索引幂等防重，支持失败明细一键补推）
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS `t_push_detail` (
    `id`             BIGINT       NOT NULL COMMENT '主键ID',
    `batch_id`       BIGINT       NOT NULL COMMENT '关联推送批次ID',
    `anon_user_id`   BIGINT       NULL COMMENT '关联匿名用户ID（测试推送可空）',
    `mp_openid`      VARCHAR(64)  NOT NULL COMMENT '目标服务号 OpenID',
    `lang_used`      VARCHAR(10)  NOT NULL COMMENT '实际下发语种（按用户 preferred_lang 匹配，缺失自动回退 zh-HK）',
    `title_snapshot` VARCHAR(200) NOT NULL COMMENT '下发时使用的文章标题快照',
    `miniapp_path`   VARCHAR(255) NOT NULL COMMENT '模板消息直达小程序路径（携带 lang 参数）',
    `status`         VARCHAR(16)  NOT NULL DEFAULT 'PENDING' COMMENT '明细状态：PENDING-待发送，SUCCESS-发送成功，FAILED-发送失败',
    `retry_count`    INT          NOT NULL DEFAULT 0 COMMENT '已重试次数',
    `wx_msg_id`      VARCHAR(64)  NULL COMMENT '微信返回的模板消息 msgid',
    `error_code`     VARCHAR(32)  NULL COMMENT '微信接口失败错误码（如 43004）',
    `error_msg`      VARCHAR(512) NULL COMMENT '失败原因说明',
    `sent_at`        DATETIME     NULL COMMENT '最近发送尝试时间（UTC+8）',
    `create_time`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间（UTC+8）',
    `update_time`    DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间（UTC+8）',
    `deleted`        TINYINT      NOT NULL DEFAULT 0 COMMENT '逻辑删除：0-未删除，1-已删除',
    PRIMARY KEY (`id`),
    UNIQUE KEY `uk_push_detail_batch_openid` (`batch_id`, `mp_openid`),
    KEY `idx_push_detail_status` (`batch_id`, `status`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='公众号模板消息推送明细表';
