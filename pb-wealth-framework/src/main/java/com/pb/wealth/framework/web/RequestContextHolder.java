package com.pb.wealth.framework.web;

/**
 * 请求上下文 ThreadLocal 管理器。
 *
 * @author pb-wealth
 */
public final class RequestContextHolder {

    private static final ThreadLocal<RequestContext> HOLDER = new ThreadLocal<>();

    private RequestContextHolder() {
    }

    public static void set(RequestContext context) {
        HOLDER.set(context);
    }

    public static RequestContext get() {
        return HOLDER.get();
    }

    public static String getTraceId() {
        RequestContext context = HOLDER.get();
        return context == null ? null : context.getTraceId();
    }

    public static void clear() {
        HOLDER.remove();
    }
}
