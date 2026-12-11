package com.pb.wealth.framework.web;

import com.pb.wealth.framework.common.BizException;
import com.pb.wealth.framework.common.CommonErrorCode;
import com.pb.wealth.framework.common.Result;
import jakarta.validation.ConstraintViolationException;
import lombok.extern.slf4j.Slf4j;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.util.stream.Collectors;

/**
 * 全局异常统一转换为 Result 响应。
 *
 * @author pb-wealth
 */
@Slf4j
@RestControllerAdvice
public class GlobalExceptionHandler {

    @ExceptionHandler(BizException.class)
    public Result<Void> handleBizException(BizException ex) {
        log.warn("Business exception [code={}, traceId={}]: {}", ex.getCode(), RequestContextHolder.getTraceId(), ex.getMessage());
        return Result.fail(ex.getCode(), ex.getMessage(), RequestContextHolder.getTraceId());
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public Result<Void> handleValidationException(MethodArgumentNotValidException ex) {
        String message = ex.getBindingResult().getFieldErrors().stream()
                .map(FieldError::getDefaultMessage)
                .collect(Collectors.joining("; "));
        return Result.fail(CommonErrorCode.BAD_REQUEST.getCode(), message, RequestContextHolder.getTraceId());
    }

    @ExceptionHandler(ConstraintViolationException.class)
    public Result<Void> handleConstraintViolation(ConstraintViolationException ex) {
        return Result.fail(CommonErrorCode.BAD_REQUEST.getCode(), ex.getMessage(), RequestContextHolder.getTraceId());
    }

    @ExceptionHandler(Exception.class)
    public Result<Void> handleUnhandledException(Exception ex) {
        log.error("Unhandled exception [traceId={}]", RequestContextHolder.getTraceId(), ex);
        return Result.fail(CommonErrorCode.INTERNAL_ERROR.getCode(), CommonErrorCode.INTERNAL_ERROR.getMessage(), RequestContextHolder.getTraceId());
    }
}
