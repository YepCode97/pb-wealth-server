package com.pb.wealth.framework.redis;

import lombok.RequiredArgsConstructor;
import org.springframework.data.redis.core.StringRedisTemplate;
import org.springframework.stereotype.Component;

import java.time.Duration;

/**
 * Redis 轻量辅助组件（承接 24h 阅读去重、登录失败限流、JWT 版本校验等通用场景）。
 *
 * @author pb-wealth
 */
@Component
@RequiredArgsConstructor
public class RedisHelper {

    private final StringRedisTemplate stringRedisTemplate;

    /**
     * 原子去重占位（用于文章阅读量 24h 防刷、推送防并发提交）。
     *
     * @return true 表示首次占位成功；false 表示窗口期内已存在
     */
    public boolean setIfAbsent(String key, String value, Duration ttl) {
        Boolean acquired = stringRedisTemplate.opsForValue().setIfAbsent(key, value, ttl);
        return Boolean.TRUE.equals(acquired);
    }

    /**
     * 窗口计数递增（用于后台连续登录失败 5 次锁定 15 分钟）。
     */
    public long incrementWithTtl(String key, Duration ttl) {
        Long count = stringRedisTemplate.opsForValue().increment(key);
        if (count != null && count == 1L) {
            stringRedisTemplate.expire(key, ttl);
        }
        return count == null ? 0L : count;
    }

    public String get(String key) {
        return stringRedisTemplate.opsForValue().get(key);
    }

    public void set(String key, String value, Duration ttl) {
        if (ttl == null) {
            stringRedisTemplate.opsForValue().set(key, value);
        } else {
            stringRedisTemplate.opsForValue().set(key, value, ttl);
        }
    }

    public void delete(String key) {
        stringRedisTemplate.delete(key);
    }
}
