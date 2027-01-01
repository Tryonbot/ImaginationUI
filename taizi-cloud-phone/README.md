# 汰渍M1 云手机 · IMAGINATION Cloud Phone

> 在容器里跑一套**普通 AOSP Android**(无定制)的云手机方案,浏览器 / scrcpy 丝滑操控。
> 服务器(Linux x86_64 / arm64)和安卓手机(Termux)两种部署方式都支持。

## 架构

```
┌─────────────────────────────┐
│  Linux 主机 / 安卓 Termux    │
│  ┌───────────────────────┐  │
│  │  Docker 容器           │  │
│  │  redroid AOSP 16       │  │  ← binderfs + memfd
│  └───────────┬───────────┘  │
│              │ adb :5555    │
│  ┌───────────▼───────────┐  │
│  │  ws-scrcpy / scrcpy   │  │
│  │  浏览器 60fps 操控     │  │
│  └───────────────────────┘  │
└─────────────────────────────┘
```

## 方式一:Linux 服务器 / 电脑(推荐,最稳)

```bash
# 1. 内核模块 (Ubuntu/Debian)
apt install linux-modules-extra-$(uname -r)
modprobe binder_linux devices="binder,hwbinder,vndbinder"

# 2. 一键启动
docker compose up -d

# 3. 连接
adb connect 127.0.0.1:5555
scrcpy -s 127.0.0.1:5555        # 桌面端丝滑投屏操控
```

## 方式二:安卓手机 (Termux,需要 root)

> ⚠️ 前提:手机内核未裁剪 namespace/binderfs。先检测再安装。

```bash
# 在手机 Termux 里:
pkg install -y git
git clone https://gh-proxy.com/https://github.com/Tryonbot/ImaginationUI.git
cd ImaginationUI/taizi-cloud-phone

bash check-kernel.sh           # 第一步:内核能力检测
bash install-cloud-phone.sh    # 第二步:一键安装并开机
```

`check-kernel.sh` 会逐项检查:
binderfs / binder IPC / PSI / PID·NET·USER namespace / OverlayFS / cgroup。
**缺 3 项以上 = 量产机内核裁剪太狠,root 也跑不了**,直接放弃这条路线。

## 操控方式

| 方式 | 命令/地址 | 特点 |
|---|---|---|
| scrcpy 桌面端 | `scrcpy -s IP:5555` | 延迟最低,体验最丝滑 |
| ws-scrcpy 浏览器 | `http://IP:8000` | 免装客户端,网页直接点 |
| adb 命令 | `adb -s IP:5555 shell` | 自动化脚本 |

## 镜像版本说明

redroid 支持到 Android 16(容器安卓的天花板),均为普通 AOSP:

- `redroid/redroid:16.0.0-latest` — 最新版,arm64/x86_64 双架构
- `redroid/redroid:16.0.0_64only-latest` — 纯 64 位芯片(手机)必选,**选错会内核崩溃**
- 手机端脚本默认已使用 `_64only` 版本

## 安全提醒

**不要把 5555 端口暴露到公网**(adb 权限极高,容器甚至宿主会被攻破)。
远程访问请走内网、VPN 或 frp 隧道。

## 多开

每实例独立数据目录 + 端口,复制 compose 服务改 `5556:5555`、`./data2:/data` 即可。
