package com.pb.wealth.framework.i18n;

/**
 * 当前请求语种上下文。
 *
 * @author pb-wealth
 */
public final class LangContext {

    private static final ThreadLocal<LangCode> HOLDER = new ThreadLocal<>();

    private LangContext() {
    }

    public static void set(LangCode langCode) {
        HOLDER.set(langCode == null ? LangCode.DEFAULT : langCode);
    }

    public static LangCode get() {
        LangCode lang = HOLDER.get();
        return lang == null ? LangCode.DEFAULT : lang;
    }

    public static void clear() {
        HOLDER.remove();
    }
}
