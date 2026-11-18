#!/usr/bin/env bash
set -e

echo "=== [1/4] 环境检查与 Node.js 升级 ==="
if ! command -v node >/dev/null 2>&1 || [ $(node -v | cut -d'.' -f1 | tr -d 'v') -lt 18 ]; then
  echo "当前 Node 版本为 $(node -v 2>/dev/null || echo '未安装')，正在从国内源下载 Node.js 20..."
  curl -sSL https://npmmirror.com/mirrors/node/v20.18.0/node-v20.18.0-linux-x64.tar.gz -o /tmp/node20.tar.gz
  mkdir -p /tmp/node20
  tar -zxf /tmp/node20.tar.gz -C /tmp/node20 --strip-components 1
  export PATH="/tmp/node20/bin:$PATH"
fi
echo "使用 Node.js 版本: $(node -v)"
echo "使用 npm 版本: $(npm -v)"

echo "=== [2/4] 设置认证凭证与环境变量 ==="
: "${CLOUDFLARE_API_TOKEN:?Please set CLOUDFLARE_API_TOKEN}"
export CLOUDFLARE_ACCOUNT_ID="${CLOUDFLARE_ACCOUNT_ID:-c9bd81d548281ed42de6ced9c0eaa9cd}"
export CLOUDFLARE_D1_DATABASE_ID="${CLOUDFLARE_D1_DATABASE_ID:-27c09369-b1c4-4209-9305-bc6346468449}"

echo "=== [3/4] 检查与生成 wrangler.jsonc ==="
if [ ! -f "wrangler.jsonc" ]; then
  cat << 'EOF' > wrangler.jsonc
{
  "$schema": "node_modules/wrangler/config-schema.json",
  "name": "nexusmind",
  "main": "src/worker.py",
  "compatibility_date": "2026-09-18",
  "compatibility_flags": ["python_workers"],
  "account_id": "c9bd81d548281ed42de6ced9c0eaa9cd",
  "workers_dev": true,
  "routes": [
    {
      "pattern": "nexusmind.jingguohua.cc.cd",
      "zone_name": "jingguohua.cc.cd",
      "custom_domain": true
    }
  ],
  "assets": {
    "directory": "./src/nexusmind/web",
    "binding": "ASSETS",
    "run_worker_first": ["/api/*", "/mcp/*", "/health", "/docs*", "/openapi.json"]
  },
  "d1_databases": [
    {
      "binding": "DB",
      "database_name": "nexusmind",
      "database_id": "27c09369-b1c4-4209-9305-bc6346468449",
      "migrations_dir": "migrations"
    }
  ],
  "vars": {}
}
EOF
fi
sed -i "s/\"account_id\": \".*\"/\"account_id\": \"$CLOUDFLARE_ACCOUNT_ID\"/" wrangler.jsonc
sed -i "s/\"database_id\": \".*\"/\"database_id\": \"$CLOUDFLARE_D1_DATABASE_ID\"/" wrangler.jsonc

echo "=== [4/4] 执行 Wrangler 部署 ==="
npm config set registry https://registry.npmmirror.com
npx --yes wrangler@4.106.0 deploy
echo "=== 部署任务成功完成！NexusMind 已发布至 Cloudflare ==="
