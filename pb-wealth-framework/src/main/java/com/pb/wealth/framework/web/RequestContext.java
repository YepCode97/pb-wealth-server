package com.pb.wealth.framework.web;

import com.pb.wealth.framework.i18n.LangCode;
import lombok.Builder;
import lombok.Data;

/**
 * 统一请求上下文（严格隔离小程序匿名态与管理后台管理员态）。
 *
 * @author pb-wealth
 */
@Data
@Builder
public class RequestContext {

    private String traceId;
    private LangCode lang;

    /**
     * 小程序匿名访客标识（仅 /api/mp/** 路由由服务端匿名 Token 解析填充）。
     */
    private Long anonUserId;
    private String miniappOpenId;
    private String unionId;

    /**
     * 管理后台操作人标识（仅 /api/admin/** 路由由管理员 JWT 解析填充）。
     */
    private Long adminUserId;
    private String adminUsername;
}
