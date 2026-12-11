package com.pb.wealth.framework.common;

import lombok.Data;

/**
 * 统一 HTTP 响应包装。
 *
 * @author pb-wealth
 */
@Data
public class Result<T> {

    private int code;
    private String message;
    private T data;
    private String traceId;

    public static <T> Result<T> ok(T data) {
        return ok(data, null);
    }

    public static <T> Result<T> ok(T data, String traceId) {
        Result<T> result = new Result<>();
        result.setCode(CommonErrorCode.SUCCESS.getCode());
        result.setMessage(CommonErrorCode.SUCCESS.getMessage());
        result.setData(data);
        result.setTraceId(traceId);
        return result;
    }

    public static Result<Void> ok() {
        return ok(null, null);
    }

    public static <T> Result<T> fail(ErrorCode errorCode) {
        return fail(errorCode.getCode(), errorCode.getMessage(), null);
    }

    public static <T> Result<T> fail(int code, String message, String traceId) {
        Result<T> result = new Result<>();
        result.setCode(code);
        result.setMessage(message);
        result.setTraceId(traceId);
        return result;
    }
}
