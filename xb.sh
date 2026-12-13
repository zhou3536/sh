#!/bin/bash
set -e

# 检查是否以 root 权限运行
if [ "$(id -u)" -ne 0 ]; then
    echo "错误: 请使用 root 用户运行此脚本 (或使用 sudo)"
    exit 1
fi

# 检查是否安装了 curl
if ! command -v curl >/dev/null 2>&1; then
    echo "错误: 未找到 curl，请先安装 curl"
    exit 1
fi

# 检测系统架构
ARCH=$(uname -m)
case "$ARCH" in
    x86_64|amd64)
        DOWNLOAD_URL="https://rr.855655.xyz/xb/xb-linux-amd64"
        ;;
    aarch64|arm64)
        DOWNLOAD_URL="https://rr.855655.xyz/xb/xb-linux-arm64"
        ;;
    *)
        echo "错误: 不支持的系统架构 ($ARCH)"
        exit 1
        ;;
esac

TARGET_DIR="/app/xb"
TARGET_BIN="${TARGET_DIR}/xb"
TMP_BIN="/tmp/xb.tmp"
SERVICE_FILE="/etc/systemd/system/xb.service"

echo "检测到架构: $ARCH"
echo "正在下载: $DOWNLOAD_URL"

# 仅使用 curl 下载到临时文件
curl -fsSL "$DOWNLOAD_URL" -o "$TMP_BIN"

# 创建目标目录
mkdir -p "$TARGET_DIR"

# 如果服务正在运行，先停止以便替换文件
if systemctl is-active --quiet xb; then
    echo "正在停止现有的 xb 服务..."
    systemctl stop xb
fi

# 移动并赋予执行权限
mv -f "$TMP_BIN" "$TARGET_BIN"
chmod +x "$TARGET_BIN"
echo "文件已保存至: $TARGET_BIN"

# 创建或更新 systemd 服务文件
cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=xb service
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=${TARGET_DIR}
ExecStart=${TARGET_BIN}
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
EOF

# 重载配置、设置开机自启并启动服务
systemctl daemon-reload
systemctl enable xb
systemctl restart xb

echo "xb 服务已成功安装/更新并启动！"
systemctl status xb --no-pager
