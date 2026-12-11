-- =============================================================================
-- pb-wealth-server 初始化种子数据脚本（MySQL 8.0）
-- 说明：
--   1. 使用 INSERT IGNORE 保证脚本可幂等重复执行
--   2. 初始管理员密码占位符切勿直接用于生产，上线部署时必须替换 BCrypt 哈希并首次登录改密
--   3. 全部正式三语文案与合规条款需在 UAT 前替换为客户审定终稿
-- =============================================================================

SET NAMES utf8mb4;
SET time_zone = '+08:00';

-- 1. 初始管理员账号（示例占位：部署前请以实际 BCrypt 哈希替换 password_hash）
INSERT IGNORE INTO `t_admin_user`
(`id`, `username`, `password_hash`, `display_name`, `status`, `token_version`)
VALUES
(1000000000000000001, 'admin', '$2a$10$REPLACE_WITH_REAL_BCRYPT_HASH_BEFORE_DEPLOYMENT', '系统初始管理员', 1, 1);

-- 2. 站点基础配置初始化键
INSERT IGNORE INTO `t_site_config` (`id`, `config_key`, `config_value`, `remark`) VALUES
(1000000000000000101, 'home_brand_entry', JSON_OBJECT(
    'title', JSON_OBJECT('zh-HK', '私人銀行品牌介紹', 'zh-CN', '私人银行品牌介绍', 'en', 'About Private Banking'),
    'subtitle', JSON_OBJECT('zh-HK', '專為高淨值客戶提供環球財富管理視野', 'zh-CN', '专为高净值客户提供环球财富管理视野', 'en', 'Global wealth insights for private banking clients'),
    'imageUrl', JSON_OBJECT('zh-HK', '', 'zh-CN', '', 'en', '')
), '首页底部品牌入口卡片三语配置'),
(1000000000000000102, 'contact_info', JSON_OBJECT(
    'email', 'privatebanking@example.com',
    'mpQrCodeUrl', '',
    'websiteQrCodeUrl', ''
), '联系我们基础信息（邮箱、公众号静态二维码、官网二维码）'),
(1000000000000000103, 'brand_video', JSON_OBJECT(
    'zh-HK', JSON_OBJECT('videoUrl', '', 'posterUrl', ''),
    'zh-CN', JSON_OBJECT('videoUrl', '', 'posterUrl', ''),
    'en', JSON_OBJECT('videoUrl', '', 'posterUrl', '')
), '品牌介绍页宣传视频分语种配置（简/英未填自动复用 zh-HK）'),
(1000000000000000104, 'article_default_disclaimer', JSON_OBJECT(
    'zh-HK', '本內容僅供參考，並不構成任何投資要約、招攬或建議。投資涉及風險，過往表現並不代表未來業績。',
    'zh-CN', '本内容仅供参考，并不构成任何投资要约、招揽或建议。投资涉及风险，过往表现并不代表未来业绩。',
    'en', 'This content is for reference only and does not constitute an offer, solicitation, or investment advice. Investment involves risks.'
), '文章文末默认三语免责声明'),
(1000000000000000105, 'mp_fans_sync_status', JSON_OBJECT(
    'lastSyncTime', NULL,
    'syncedCount', 0,
    'status', 'IDLE'
), '服务号存量粉丝最近同步状态');

-- 3. 合规声明文档初始化（首屏重要声明 / 独立免责声明 / 隐私声明，初始版本 v1）
INSERT IGNORE INTO `t_legal_doc` (`id`, `doc_type`, `version`, `title_i18n`, `content_i18n`) VALUES
(1000000000000000201, 'IMPORTANT_NOTICE', 1,
 JSON_OBJECT('zh-HK', '重要聲明', 'zh-CN', '重要声明', 'en', 'Important Notice'),
 JSON_OBJECT(
     'zh-HK', '本小程序僅供資訊閱覽用途，所載投資觀點及市場資訊並不構成任何證券、金融產品或服務之要約、邀請或投資建議。繼續瀏覽即表示您已閱讀並同意相關免責聲明及私隱聲明。',
     'zh-CN', '本小程序仅供资讯阅览用途，所载投资观点及市场资讯并不构成任何证券、金融产品或服务之要约、邀请或投资建议。继续浏览即表示您已阅读并同意相关免责声明及隐私声明。',
     'en', 'This Mini Program is provided for informational purposes only and does not constitute an offer, solicitation, or advice to buy or sell any financial product. By continuing, you acknowledge and agree to our Disclaimer and Privacy Statement.'
 )),
(1000000000000000202, 'DISCLAIMER', 1,
 JSON_OBJECT('zh-HK', '免責聲明', 'zh-CN', '免责声明', 'en', 'Disclaimer'),
 JSON_OBJECT(
     'zh-HK', '<p>請於上線前替換為客戶法務審定之繁體中文免責聲明全文。</p>',
     'zh-CN', '<p>请于上线前替换为客户法务审定之简体中文免责声明全文。</p>',
     'en', '<p>Please replace with the client-approved English Disclaimer before launch.</p>'
 )),
(1000000000000000203, 'PRIVACY_POLICY', 1,
 JSON_OBJECT('zh-HK', '私隱聲明', 'zh-CN', '隐私声明', 'en', 'Privacy Statement'),
 JSON_OBJECT(
     'zh-HK', '<p>請於上線前替換為客戶法務審定之繁體中文私隱聲明全文。</p>',
     'zh-CN', '<p>请于上线前替换为客户法务审定之简体中文隐私声明全文。</p>',
     'en', '<p>Please replace with the client-approved English Privacy Statement before launch.</p>'
 ));
