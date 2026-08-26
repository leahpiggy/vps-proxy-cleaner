# Changelog

## v0.1.0-beta.2

- 修复扫描遇到第一个非代理正常服务时因 `set -e` 提前退出的问题。
- 增加混合正常/代理 systemd 单元的回归测试。
- 修复备份和恢复循环中同类提前退出风险。

## v0.1.0-beta.1

- 首个独立 Beta。
- 扫描已知代理 systemd 服务、配置路径、节点文件和 Docker 容器。
- root-only 备份、SHA256、隔离区和历史恢复。
- 清理时停止/禁用服务；包管理器 unit 使用 mask；Docker 容器只停止不删除。
- 明确保留 SSH、系统服务、未知服务、无关容器和防火墙规则。
- 可恢复 BBR/fq、16 MiB 网络缓冲和低内存 Swap 优化。
- 备份目录边界、冲突拒绝、单写锁和永久删除二次确认。
- Bash、ShellCheck、契约测试和 GitHub CI。
