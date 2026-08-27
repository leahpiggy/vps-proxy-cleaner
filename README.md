# VPS Proxy Cleaner

一个独立、保守、可恢复的 VPS 清理与网络优化工具。它只负责两件事：

1. 扫描、备份、停止并隔离旧代理节点和服务；
2. 应用可以恢复的保守网络优化。

它**不部署新节点**。清理完成后可再运行独立的 [hy2-isp-manager](https://github.com/l62626266-maker/hy2-isp-manager)。

> 当前稳定版本：`v0.1.1`。已在 LXD 与 KVM VPS 验证扫描、备份、隔离、恢复、网络优化恢复及重启持久化；生产环境仍建议保留服务商快照或控制台。

## 核心原则

- 默认先扫描，不直接删除。
- 清理前生成 root-only 备份和 SHA256。
- 旧配置先进入隔离区，不立即永久删除。
- 可恢复原配置、systemd 启用/运行状态、Docker 运行状态和网络参数。
- 不修改 SSH，不重置防火墙，不清理未知服务，不执行 apt purge/autoremove。
- 不处理 VPS 服务商控制台里的 NAT 映射和安全组。

## 支持环境

- Debian 12 / 13
- Ubuntu 22.04 / 24.04
- systemd
- root 权限

## 安装

固定 Beta 版本：

```bash
curl -fsSL https://raw.githubusercontent.com/l62626266-maker/vps-proxy-cleaner/v0.1.1/install.sh -o /tmp/vpc-install.sh
bash -n /tmp/vpc-install.sh
sudo bash /tmp/vpc-install.sh
```

也可以先克隆并审查：

```bash
git clone https://github.com/l62626266-maker/vps-proxy-cleaner.git
cd vps-proxy-cleaner
bash -n install.sh vps-proxy-cleaner
sudo bash install.sh
```

安装后：

```bash
sudo vps-proxy-cleaner
```

## 一键检查网络优化

独立检查器只读取状态，不修改 sysctl、Swap、SSH、UFW、服务或配置：

```bash
curl -fsSL https://raw.githubusercontent.com/l62626266-maker/vps-proxy-cleaner/v0.1.1/install-check.sh -o /tmp/install-check.sh
bash -n /tmp/install-check.sh
sudo bash /tmp/install-check.sh
```

以后直接运行：

```bash
sudo vps-network-check
```

检查内容包括 BBR、fq、实际网卡队列、16 MiB 缓冲、Swap 与 fstab、持久化 sysctl 来源、HY2 服务和 UDP 443/8443、Hysteria QUIC 窗口。输出使用 `PASS/WARN/FAIL`；存在 `FAIL` 时退出码为 1。

## 菜单

```text
1. 只扫描，不修改
2. 备份并清理/隔离旧代理
3. 只做可恢复网络优化
4. 清理旧代理 + 网络优化
5. 查看状态
6. 查看历史备份
7. 选择备份恢复
8. 永久删除指定备份
0. 退出
```

命令行：

```bash
sudo vps-proxy-cleaner scan
sudo vps-proxy-cleaner cleanup
sudo vps-proxy-cleaner optimize
sudo vps-proxy-cleaner all
sudo vps-proxy-cleaner backups
sudo vps-proxy-cleaner restore
sudo vps-proxy-cleaner status
```

## 能识别的代理服务

- sing-box
- Xray / V2Ray
- Hysteria / Hysteria2
- HY2 ISP Manager 创建的 `hy2m-*`
- Trojan / Trojan-Go
- TUIC
- KitTUI Mobile
- x-ui / 3x-ui
- Marzban
- 名称或镜像明确匹配上述代理的 Docker 容器

Docker 容器默认只停止，不删除容器或数据卷。通过 systemd 安装的软件包默认只停止、禁用或屏蔽，不执行包管理器卸载。

## 明确保留

- `ssh.service` / `sshd.service`
- SSH 密钥和 `/root/.ssh`
- cron、dbus、systemd、网络服务
- QEMU/VMware/VPS 厂商 Agent
- Docker 服务本身及无关容器
- Nginx、数据库和其他未知业务
- UFW/nftables/iptables 原有规则
- 未明确识别的路径和进程

扫描报告会显示可能相关但未自动处理的进程，供人工判断。

## 清理流程

```text
扫描
→ 展示服务、路径、容器、监听端口和防火墙状态
→ 用户确认
→ 创建备份和 SHA256
→ 停止/禁用旧代理服务
→ 对包管理器服务增加 mask，防止意外自动启动
→ 停止匹配的代理 Docker 容器
→ 将配置、节点文件及 /etc 下的自定义 unit 移入隔离区
→ 检查服务是否仍运行
```

清理不会自动删除防火墙规则，因为端口规则可能被多个业务共用。服务停止后旧端口监听会消失；开放但无人监听的规则会保留在报告中供人工处理。

## 备份和恢复

备份位置：

```text
/root/vps-proxy-cleaner-backups/YYYYMMDD-HHMMSS/
```

包括：

- `files.tar.gz` 与 `SHA256SUMS`
- 原配置、节点文件和自定义 systemd unit
- 服务 enabled/active 状态
- Docker 代理容器运行状态
- 清理前监听端口
- UFW、nftables、iptables 只读快照
- root crontab 只读备份
- sysctl、Swap 和 fstab 状态
- 可直接移回的 `quarantine/` 隔离目录

备份和隔离区权限为 `700/600 root:root`，其中可能包含旧节点密码和证书私钥，禁止上传公开仓库或网盘。

恢复时：

1. 校验 SHA256 和归档路径；
2. 检测新部署是否占用了旧配置路径；
3. 有冲突时拒绝覆盖；
4. 恢复配置和自定义 unit；
5. 恢复原 systemd 启用和运行状态；
6. 恢复清理前正在运行的代理容器；
7. 恢复网络参数和由工具创建的 Swap。

旧证书过期、旧 ISP/SOCKS5 凭据失效或 VPS 厂商映射变化，不能仅靠文件恢复解决。

## 网络优化

优化内容：

```text
BBR（仅内核已经支持时启用）
fq 队列
TCP/UDP/QUIC 最大收发缓冲 16 MiB
内存低于约 1.5 GiB、没有 Swap 且磁盘足够时创建 512 MiB 独立 Swap
```

配置文件：

```text
/etc/sysctl.d/99-vps-proxy-cleaner.conf
/swapfile-vpc
```

不安装魔改内核，不修改 SSH 端口，不写入激进 TCP 参数。每次优化前都会创建备份；恢复对应备份可恢复原运行参数和原优化文件。

LXC、LXD、OpenVZ 等受限容器通常不能修改宿主机的 BBR、`net.core` 缓冲区或真实 Swap。脚本会自动识别并安全跳过，不再执行全局 `sysctl --system`，也不会把宿主机限制误报为 root 权限问题。

## 永久删除备份

只有确认新节点稳定后，才使用菜单 `8` 删除历史备份。删除备份会同时删除隔离的旧配置、节点凭据和恢复能力，无法撤销。

## 测试

```bash
bash tests/run.sh
shellcheck -x vps-proxy-cleaner install.sh tests/*.sh
```

CI 验证：

- Bash 语法和 ShellCheck；
- 已知服务识别与 SSH/系统服务保留；
- 备份目录逃逸和符号链接检查；
- 禁止 UFW reset、SSH 修改和包清理；
- 备份、SHA256、隔离、恢复、网络优化和单写锁契约；
- 敏感信息扫描。

真实 systemd、Docker、清理、重启和恢复必须在一次性测试 VPS 上完成后，才能从 Beta 升级为稳定版。

## License

MIT
