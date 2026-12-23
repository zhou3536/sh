#!/bin/bash

# 确保以 root 权限运行
if [ "$EUID" -ne 0 ]; then
  echo "请使用 root 权限或 sudo 运行此脚本！"
  exit 1
fi

echo "=== 0. 修改 root 密码 ==="
read -s -p "请输入新的 root 密码 (直接回车跳过): " new_pass
echo "" # 换行

if [ -z "$new_pass" ]; then
  echo "未输入，跳过修改 root 密码。"
else
  read -s -p "请再次输入新的 root 密码确认: " confirm_pass
  echo "" # 换行

  if [ "$new_pass" != "$confirm_pass" ]; then
    echo "错误：两次输入的密码不一致！脚本已终止。"
    exit 1
  else
    echo "root:$new_pass" | chpasswd
    if [ $? -eq 0 ]; then
      echo "root 密码修改成功！"
    else
      echo "错误：root 密码修改失败！"
      exit 1
    fi
  fi
fi

echo ""
echo "=== 1. 正在删除旧的 SSH 配置文件 ==="
rm -rf /etc/ssh/sshd_config.d/*

echo "=== 2. 正在写入新的 SSH 配置文件 (/etc/ssh/sshd_config.d/aa.conf) ==="
cat <<EOF > /etc/ssh/sshd_config.d/aa.conf
PubkeyAuthentication yes
PasswordAuthentication yes
PermitRootLogin yes
Port 63366
EOF

echo "=== 3. 正在检查 SSH 配置语法 ==="
if sshd -t; then
  echo "配置语法检查通过！"
else
  echo "错误：SSH 配置语法有误，已取消重启服务以防失联！"
  exit 1
fi

echo "=== 4. 正在重启 SSH 服务 ==="
# 兼容不同发行版的服务名（Debian/Ubuntu 通常为 ssh，CentOS/RHEL/Arch 等通常为 sshd）
if systemctl list-unit-files | grep -q "^sshd.service"; then
  systemctl restart sshd
elif systemctl list-unit-files | grep -q "^ssh.service"; then
  systemctl restart ssh
else
  echo "未找到 ssh/sshd 服务，请手动重启。"
  exit 1
fi

echo ""
echo "SSH 配置更新并重启完成！"
echo "重要提示：请保持当前终端窗口不要关闭，另开一个窗口测试新端口 63366 是否能正常连接！"
