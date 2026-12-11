package com.pb.wealth.framework.i18n;

import java.util.Map;

/**
 * 三语内容缺省回退工具（轮播/站点配置/FAQ/合规声明/推送标题使用）。
 *
 * @author pb-wealth
 */
public final class I18nFallbackUtils {

    private I18nFallbackUtils() {
    }

    /**
     * 优先返回目标语种值；缺失或空白时回退默认繁体中文（zh-HK）。
     */
    public static String resolveWithDefaultFallback(Map<LangCode, String> values, LangCode target) {
        if (values == null || values.isEmpty()) {
            return null;
        }
        LangCode resolvedTarget = target == null ? LangCode.DEFAULT : target;
        String direct = values.get(resolvedTarget);
        if (direct != null && !direct.isBlank()) {
            return direct;
        }
        String fallback = values.get(LangCode.DEFAULT);
        return (fallback == null || fallback.isBlank()) ? null : fallback;
    }

    /**
     * 严格匹配目标语种（文章/活动列表与详情使用：缺省不回退、直接过滤）。
     */
    public static String resolveStrict(Map<LangCode, String> values, LangCode target) {
        if (values == null || values.isEmpty()) {
            return null;
        }
        LangCode resolvedTarget = target == null ? LangCode.DEFAULT : target;
        String direct = values.get(resolvedTarget);
        return (direct == null || direct.isBlank()) ? null : direct;
    }
}
