#!/usr/bin/env bash
set -euo pipefail

# MySQL 定时逻辑备份脚本模板（配合 crontab 每日凌晨执行）
# 需提前通过环境变量或 ~/.my.cnf 提供凭据，禁止在脚本中硬编码密码。

BACKUP_DIR="${BACKUP_DIR:-/data/backups/mysql}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
MYSQL_HOST="${MYSQL_HOST:-127.0.0.1}"
MYSQL_PORT="${MYSQL_PORT:-3306}"
MYSQL_DATABASE="${MYSQL_DATABASE:-pb_wealth}"
MYSQL_USERNAME="${MYSQL_USERNAME:-pb_wealth_backup}"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
TARGET_FILE="${BACKUP_DIR}/${MYSQL_DATABASE}_${TIMESTAMP}.sql.gz"

mkdir -p "${BACKUP_DIR}"

mysqldump \
  --host="${MYSQL_HOST}" \
  --port="${MYSQL_PORT}" \
  --user="${MYSQL_USERNAME}" \
  --single-transaction \
  --routines \
  --triggers \
  --default-character-set=utf8mb4 \
  "${MYSQL_DATABASE}" | gzip > "${TARGET_FILE}"

find "${BACKUP_DIR}" -type f -name "${MYSQL_DATABASE}_*.sql.gz" -mtime +"${RETENTION_DAYS}" -delete
echo "[OK] Backup created: ${TARGET_FILE}"
