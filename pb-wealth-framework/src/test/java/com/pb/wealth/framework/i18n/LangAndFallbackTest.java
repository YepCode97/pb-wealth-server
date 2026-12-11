package com.pb.wealth.framework.i18n;

import org.junit.jupiter.api.Test;

import java.util.EnumMap;
import java.util.Map;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

/**
 * 多语言工具单元测试。
 *
 * @author pb-wealth
 */
class LangAndFallbackTest {

    @Test
    void shouldDefaultToTraditionalChinese() {
        assertEquals(LangCode.ZH_HK, LangCode.resolveOrDefault(null));
        assertEquals(LangCode.ZH_HK, LangCode.resolveOrDefault(""));
        assertEquals(LangCode.ZH_HK, LangCode.resolveOrDefault("unknown"));
        assertEquals(LangCode.ZH_HK, LangCode.resolveOrDefault("zh_HK"));
        assertEquals(LangCode.ZH_CN, LangCode.resolveOrDefault("zh-CN"));
        assertEquals(LangCode.EN, LangCode.resolveOrDefault("en-US"));
    }

    @Test
    void shouldFallbackForBaseContentAndFilterStrictlyForArticles() {
        Map<LangCode, String> map = new EnumMap<>(LangCode.class);
        map.put(LangCode.ZH_HK, "私人銀行洞察");
        map.put(LangCode.ZH_CN, "私人银行洞察");

        assertEquals("私人銀行洞察", I18nFallbackUtils.resolveWithDefaultFallback(map, LangCode.EN));
        assertEquals("私人银行洞察", I18nFallbackUtils.resolveWithDefaultFallback(map, LangCode.ZH_CN));
        assertNull(I18nFallbackUtils.resolveStrict(map, LangCode.EN));
        assertEquals("私人银行洞察", I18nFallbackUtils.resolveStrict(map, LangCode.ZH_CN));
    }
}
