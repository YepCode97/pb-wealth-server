package com.pb.wealth.framework.common;

import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.Collections;
import java.util.List;

/**
 * 通用分页响应模型。
 *
 * @author pb-wealth
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class PageResult<T> {

    private List<T> records;
    private long total;
    private long pageNo;
    private long pageSize;

    public static <T> PageResult<T> empty(long pageNo, long pageSize) {
        return new PageResult<>(Collections.emptyList(), 0L, pageNo, pageSize);
    }

    public static <T> PageResult<T> of(List<T> records, long total, long pageNo, long pageSize) {
        return new PageResult<>(records == null ? Collections.emptyList() : records, total, pageNo, pageSize);
    }
}
