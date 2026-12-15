#!/bin/sh
set -e

# 1. 检查是否以 root 权限运行
if [ "$(id -u)" -ne 0 ]; then
    echo "错误: 请使用 root 权限运行此脚本 (例如: sudo sh $0)"
    exit 1
fi

echo "当前内核版本: $(uname -r)"

# 2. 写入配置到 /etc/sysctl.d/99-bbr.conf
CONF_FILE="/etc/sysctl.d/99-bbr.conf"
echo "正在写入 BBR + FQ 配置到 $CONF_FILE ..."

cat <<EOF > "$CONF_FILE"
net.core.default_qdisc=fq
net.ipv4.tcp_congestion_control=bbr
EOF

# 3. 加载并应用配置
echo "正在应用内核参数..."
sysctl --system >/dev/null 2>&1 || sysctl -p "$CONF_FILE"

# 4. 验证是否生效
echo "----------------------------------------"
QDISC=$(sysctl -n net.core.default_qdisc 2>/dev/null || true)
CC=$(sysctl -n net.ipv4.tcp_congestion_control 2>/dev/null || true)

echo "当前队列规则 (default_qdisc): $QDISC"
echo "当前拥塞控制 (tcp_congestion_control): $CC"

if [ "$QDISC" = "fq" ] && [ "$CC" = "bbr" ]; then
    echo "成功: BBR + FQ 已成功启用！"
else
    echo "警告: BBR + FQ 未能生效，请确认你的 Linux 内核版本 >= 4.9。"
    exit 1
fi
