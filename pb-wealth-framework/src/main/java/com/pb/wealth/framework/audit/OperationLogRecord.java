package com.pb.wealth.framework.audit;

import lombok.Builder;
import lombok.Data;

import java.time.LocalDateTime;

/**
 * 标准化操作审计事件记录。
 *
 * @author pb-wealth
 */
@Data
@Builder
public class OperationLogRecord {

    private Long operatorId;
    private String operatorName;
    private String module;
    private String action;
    private String requestUri;
    private String httpMethod;
    private String clientIp;
    private boolean success;
    private String errorMessage;
    private long costMs;
    private LocalDateTime operateTime;
}
