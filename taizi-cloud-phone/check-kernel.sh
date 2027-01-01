#!/data/data/com.termux/files/usr/bin/bash
# ============================================
#  汰渍M1 云手机 · 内核能力检测
#  用途:判断你的安卓手机内核能否跑 redroid 容器
#  用法:Termux 里执行  bash check-kernel.sh
# ============================================

PASS=0; FAIL=0
ok()   { echo "  [✅] $1"; PASS=$((PASS+1)); }
bad()  { echo "  [❌] $1"; FAIL=$((FAIL+1)); }

echo "=============================="
echo " 汰渍M1 云手机 · 内核检测"
echo "=============================="
echo

# 1. 架构
ARCH=$(uname -m)
if [ "$ARCH" = "aarch64" ]; then ok "CPU 架构 aarch64"; else bad "CPU 架构 $ARCH(需要 aarch64)"; fi

# 2. root
if su -c true >/dev/null 2>&1; then ok "已 root (su 可用)"; else bad "未 root —— redroid 需要 root 才能挂载 binderfs"; fi

# 3. 内核配置 (/proc/config.gz)
KCFG=""
if [ -f /proc/config.gz ]; then
    KCFG=$(zcat /proc/config.gz)
else
    echo "  [⚠️] /proc/config.gz 不存在,部分内核项无法检测"
fi

grep_item() {
    if [ -n "$KCFG" ]; then
        if echo "$KCFG" | grep -qE "$1(=y|=m)"; then ok "$2"; else bad "$2"; fi
    fi
}

grep_item "CONFIG_ANDROID_BINDERFS" "binderfs (容器安卓的 IPC 基础)"
grep_item "CONFIG_ANDROID_BINDER_IPC" "binder IPC"
grep_item "CONFIG_PSI" "PSI 内存压力信息 (Android 12+ lmkd 必需)"
grep_item "CONFIG_PID_NS" "PID namespace"
grep_item "CONFIG_NET_NS" "NET namespace"
grep_item "CONFIG_USER_NS" "USER namespace"
grep_item "CONFIG_MEMCG" "cgroup memory"
grep_item "CONFIG_OVERLAY_FS" "OverlayFS (Docker 存储驱动)"

# 4. overlay 运行时检测
if grep -qw overlay /proc/filesystems 2>/dev/null; then ok "overlay 文件系统可用"; else bad "overlay 文件系统不可用"; fi

# 5. cgroup 目录
if ls /sys/fs/cgroup >/dev/null 2>&1; then ok "cgroup 可访问"; else bad "cgroup 不可访问"; fi

# 6. PSI 运行时检测
if [ -e /proc/pressure/memory ]; then ok "PSI 运行时可用 (/proc/pressure/memory)"; else bad "PSI 运行时不可用 (可在内核 cmdline 加 psi=1 试试)"; fi

echo
echo "=============================="
if [ $FAIL -eq 0 ]; then
    echo " 结果: 全部通过 ✅ 你的手机可以跑云手机!"
    echo " 下一步: bash install-cloud-phone.sh"
elif [ $FAIL -le 2 ] && [ $PASS -ge 5 ]; then
    echo " 结果: 缺 $FAIL 项 ⚠️ 可尝试,但可能启动失败"
    echo " 建议先 bash install-cloud-phone.sh 试跑"
else
    echo " 结果: 缺 $FAIL 项 ❌ 内核裁剪太狠,root 也跑不了容器"
    echo " 替代方案: 光速虚拟机 / VMOS 等应用级虚拟化"
fi
echo "=============================="
