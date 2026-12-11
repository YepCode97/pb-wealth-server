package com.pb.wealth.framework.audit;

import java.lang.annotation.Documented;
import java.lang.annotation.ElementType;
import java.lang.annotation.Retention;
import java.lang.annotation.RetentionPolicy;
import java.lang.annotation.Target;

/**
 * 标记管理后台关键操作日志（由 AOP 切面统一记录并委托业务模块落库）。
 *
 * @author pb-wealth
 */
@Target(ElementType.METHOD)
@Retention(RetentionPolicy.RUNTIME)
@Documented
public @interface OperationLog {

    /**
     * 所属业务模块（如 ARTICLE / ACTIVITY / PUSH / ACCOUNT / SITE）。
     */
    String module();

    /**
     * 操作动作描述（如 PUBLISH / OFFLINE / SEND_PUSH / DISABLE_USER）。
     */
    String action();
}
