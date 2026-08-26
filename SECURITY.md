# Security Policy

## 安全边界

该工具以 root 运行，会停止代理服务并移动敏感配置。请先取得 VPS 控制台或快照恢复能力，并保持一个 SSH 会话打开。

工具明确不执行：

- 修改或停止 SSH；
- UFW reset；
- apt purge/autoremove；
- 删除未知服务；
- 删除 Docker 数据卷；
- 修改 VPS 厂商 NAT 映射或安全组。

## 备份敏感性

`/root/vps-proxy-cleaner-backups/` 可能包含节点密码、SOCKS5 凭据、证书私钥和 Cloudflare Token，权限必须保持 root-only。不要上传到 GitHub Issue、公开网盘或聊天记录。

## 安装安全

- 使用固定 Git Tag；
- `install.sh` 校验固定版本脚本 SHA256；
- 建议先下载并执行 `bash -n`，再以 root 运行；
- 不要运行来源不明的修改版。

## 报告问题

只提交脱敏后的服务名、错误阶段和日志。不要提交完整配置、备份归档、节点 URI、Token、私钥或密码。
