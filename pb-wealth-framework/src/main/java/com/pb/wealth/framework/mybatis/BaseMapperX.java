package com.pb.wealth.framework.mybatis;

import com.baomidou.mybatisplus.core.mapper.BaseMapper;

/**
 * 增强型 BaseMapper（所有业务 Mapper 统一继承本接口）。
 *
 * @author pb-wealth
 */
public interface BaseMapperX<T> extends BaseMapper<T> {
}
