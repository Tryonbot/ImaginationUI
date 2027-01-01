#!/data/data/com.termux/files/usr/bin/bash
# ============================================
#  汰渍M1 云手机 · 一键安装 (Android 手机端)
#  在安卓手机 Termux 里安装 Docker 并运行
#  普通 AOSP Android 16 容器 (无需定制)
#
#  用法 (需要 root):
#    pkg install root-repo -y
#    bash install-cloud-phone.sh
# ============================================

set -e

IMG="${IMG:-redroid/redroid:16.0.0_64only-latest}"
PORT="${PORT:-5555}"
DATA="${HOME}/redroid-data"
W=720; H=1280; DPI=320

banner() {
    echo "  ================================"
    echo "   汰渍M1 云手机 · IMAGINATION"
    echo "   容器版 AOSP Android 16"
    echo "  ================================"
}

banner

# ---- 前置检查 ----
if ! su -c true >/dev/null 2>&1; then
    echo "❌ 需要 root 权限 (Magisk/KernelSU)。未 root 无法挂载 binderfs。"
    exit 1
fi
if [ "$(uname -m)" != "aarch64" ]; then
    echo "❌ 仅支持 aarch64 设备,当前: $(uname -m)"
    exit 1
fi

# ---- 安装 Docker (Termux root-repo) ----
echo "[1/4] 安装 Docker 运行时..."
pkg install root-repo -y
pkg install docker tini root-repo -y

echo "      启动 dockerd..."
if ! docker info >/dev/null 2>&1; then
    sudo dockerd >/dev/null 2>&1 &
    sleep 5
    for i in 1 2 3 4 5 6; do
        docker info >/dev/null 2>&1 && break
        sleep 3
    done
fi
docker info >/dev/null 2>&1 || { echo "❌ dockerd 启动失败,内核可能缺少 cgroup/namespace 支持。先跑 bash check-kernel.sh 看看。"; exit 1; }
echo "      Docker 就绪 ✅"

# ---- 准备数据目录 ----
echo "[2/4] 准备数据目录..."
mkdir -p "$DATA"

# ---- 清理旧实例 ----
echo "[3/4] 清理旧实例..."
sudo docker rm -f taizi-cloud-phone >/dev/null 2>&1 || true

# ---- 启动容器 ----
echo "[4/4] 启动 AOSP Android 16 容器 (首次会拉取镜像,约 1-2GB)..."
sudo docker run -itd --rm --restart=always --privileged \
    --name taizi-cloud-phone \
    -v "$DATA:/data" \
    -p "$PORT:5555" \
    "$IMG" \
    androidboot.redroid_width=$W \
    androidboot.redroid_height=$H \
    androidboot.redroid_dpi=$DPI \
    androidboot.redroid_fps=30 \
    androidboot.redroid_gpu_mode=guest \
    androidboot.use_memfd=1

echo
echo "  等待系统开机 (约 20-60 秒)..."
pkg install android-tools -y
adb start-server >/dev/null 2>&1 || true
adb connect 127.0.0.1:$PORT
sleep 20

if adb -s 127.0.0.1:$PORT shell getprop sys.boot_completed 2>/dev/null | grep -q 1; then
    echo
    echo "  ================================"
    echo "   ✅ 汰渍M1 云手机已开机!"
    echo "   Android $(adb -s 127.0.0.1:$PORT shell getprop ro.build.version.release | tr -d '\r')"
    echo "   adb 地址: 127.0.0.1:$PORT"
    echo "   电脑上用 scrcpy 投屏:"
    echo "     scrcpy -s 127.0.0.1:$PORT"
    echo "   (或装 ws-scrcpy 用浏览器操控)"
    echo "  ================================"
else
    echo "⚠️ 容器已启动但尚未完成开机,过一会执行:"
    echo "   adb connect 127.0.0.1:$PORT && adb shell getprop sys.boot_completed"
    echo "   若一直不开机,先跑 bash check-kernel.sh 排查内核"
fi
