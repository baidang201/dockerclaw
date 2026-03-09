#!/bin/sh
# 动态注入 gateway 配置，避免修改多个 openclaw.json 文件

CONFIG_FILE="/home/node/.openclaw/openclaw.json"

# 如果配置文件不存在，先让 OpenClaw 生成默认配置
if [ ! -f "$CONFIG_FILE" ]; then
    echo "[entrypoint] Config not found, generating default..."
    # 使用 --help 触发配置生成，但不实际启动服务
    node /app/openclaw.mjs gateway --help >/dev/null 2>&1 || true
fi

# 修改配置：添加外部访问所需的设置
node -e "
    const fs = require('fs');
    let config;

    try {
        config = JSON.parse(fs.readFileSync('$CONFIG_FILE', 'utf8'));
    } catch (e) {
        // 如果文件格式有问题，创建最小配置
        config = {};
    }

    // 确保 gateway 对象存在
    config.gateway = config.gateway || {};

    // 设置绑定模式为 lan（允许外部访问）
    config.gateway.bind = 'lan';

    // 设置控制 UI 的来源回退模式
    config.gateway.controlUi = config.gateway.controlUi || {};
    config.gateway.controlUi.dangerouslyAllowHostHeaderOriginFallback = true;

    fs.writeFileSync('$CONFIG_FILE', JSON.stringify(config, null, 2));
" 2>&1

# 启动 gateway，将所有参数传递给它
exec node /app/openclaw.mjs gateway "$@"
