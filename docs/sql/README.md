# 数据库 SQL 规范

- 统一使用 **MySQL 8.0**，字符集 `utf8mb4`，排序规则 `utf8mb4_0900_ai_ci`。
- 业务表统一使用 `t_` 前缀，字段与表均须附带清晰中文注释。
- 公共字段由 `BaseEntity` 托管：`id`（BIGINT 主键）、`create_time`、`update_time`、`deleted`（逻辑删除标记 `0/1`）。
- 时间字段与活动自动归组口径统一采用香港时间 **UTC+8**。
- SQL 变更文件按版本号前向递增命名（如 `V001__init_schema.sql`、`V002__init_seed_admin.sql`），上线后禁止直接修改已执行历史脚本。
