package com.pb.wealth.framework.common;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

/**
 * 通用错误码定义。
 *
 * @author pb-wealth
 */
@Getter
@RequiredArgsConstructor
public enum CommonErrorCode implements ErrorCode {

    SUCCESS(0, "OK"),
    BAD_REQUEST(40000, "请求参数不合法"),
    UNAUTHORIZED(40100, "未认证或登录态已失效"),
    FORBIDDEN(40300, "无权限执行当前操作"),
    NOT_FOUND(40400, "请求资源不存在或已下线"),
    CONFLICT(40900, "当前状态冲突或存在重复提交"),
    TOO_MANY_REQUESTS(42900, "请求过于频繁，请稍后再试"),
    INTERNAL_ERROR(50000, "系统繁忙，请稍后再试");

    private final int code;
    private final String message;
}
