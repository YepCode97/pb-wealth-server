package com.pb.wealth.framework.i18n;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * 平台支持语种（香港私行客群默认首选繁体中文）。
 *
 * @author pb-wealth
 */
@Getter
@RequiredArgsConstructor
public enum LangCode {

    ZH_HK("zh-HK"),
    ZH_CN("zh-CN"),
    EN("en");

    public static final LangCode DEFAULT = ZH_HK;

    private final String code;

    public static LangCode resolveOrDefault(String raw) {
        if (raw == null || raw.isBlank()) {
            return DEFAULT;
        }
        String normalized = raw.trim().replace('_', '-');
        for (LangCode lang : values()) {
            if (lang.code.equalsIgnoreCase(normalized)) {
                return lang;
            }
        }
        if ("zh-tw".equalsIgnoreCase(normalized) || "zh-hant".equalsIgnoreCase(normalized)) {
            return ZH_HK;
        }
        if ("zh-hans".equalsIgnoreCase(normalized) || "zh".equalsIgnoreCase(normalized)) {
            return ZH_CN;
        }
        if (normalized.toLowerCase().startsWith("en-")) {
            return EN;
        }
        return DEFAULT;
    }
}
