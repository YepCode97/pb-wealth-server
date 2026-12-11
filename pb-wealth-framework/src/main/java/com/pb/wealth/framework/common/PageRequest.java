package com.pb.wealth.framework.common;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import lombok.Data;

/**
 * 通用分页请求参数。
 *
 * @author pb-wealth
 */
@Data
public class PageRequest {

    @Min(value = 1, message = "页码不能小于 1")
    private long pageNo = 1L;

    @Min(value = 1, message = "每页数量不能小于 1")
    @Max(value = 100, message = "每页数量不能超过 100")
    private long pageSize = 20L;
}
