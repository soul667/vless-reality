# VLESS + REALITY + XTLS Vision（Docker）

面向自建 Linux 服务器和 Windows Clash Verge Rev/Mihomo。服务端使用官方 Xray `26.3.27`，默认公网 TCP `443`，不需要域名证书或管理面板。首次初始化会自动生成 UUID、X25519 密钥、16 位 short-id，以及可直接导入的完整 Mihomo 配置。

## 快速开始

```bash
./reality init 你的服务器公网IP或DDNS域名
./reality up
./reality show
```

第二个参数可指定 Reality 伪装站点，默认是 `www.microsoft.com`：

```bash
./reality init vpn.example.com www.microsoft.com 443
```

必须同时在云安全组、宿主机防火墙和家用路由器端口转发中放行 `443/tcp`。服务器处于 CGNAT 后时，仍需公网 VPS、独立公网 IP 或可入站的公网 IPv6。DDNS 域名只能做 DNS 解析，不能开启 Cloudflare 橙云代理。

Ubuntu 使用 UFW 时：

```bash
sudo ufw allow 443/tcp
```

## Clash Verge Rev / Mihomo

初始化后生成三个客户端文件：

- `data/client/mihomo.yaml`：可作为完整配置直接导入 Clash Verge Rev。
- `data/client/proxy.yaml`：仅包含节点，适合合并到现有配置。
- `data/client/vless-uri.txt`：VLESS 分享链接。

节点关键字段与 Mihomo 当前官方文档一致：

```yaml
type: vless
network: tcp
tls: true
flow: xtls-rprx-vision
reality-opts:
  public-key: ...
  short-id: ...
client-fingerprint: chrome
smux:
  enabled: false
```

`smux` 默认关闭是有意为之：Vision 的直接复制/splice 已针对这类流量优化，额外多路复用可能带来队头阻塞并降低大流量速度。客户端启用了 `tcp-concurrent`、XUDP 和 fake-ip DNS。

把配置传到 Windows 后，在 Clash Verge Rev 的“配置”页面导入 `mihomo.yaml`，选择该配置并开启系统代理；需要代理全部应用时再开启 TUN 模式。

### 方法一：导出文件后导入（推荐）

在服务器执行：

```bash
./reality export
```

文件会复制到权限为 `0700/0600` 的 `export/` 目录：

```text
export/mihomo.yaml
export/proxy.yaml
export/vless-uri.txt
```

使用 SCP、SFTP 或 VS Code Remote SSH 将 `mihomo.yaml` 传到 Windows。在 Clash Verge Rev 中进入“配置/Profiles”，选择“新建/导入本地配置”，导入该文件并设为当前配置。`proxy.yaml` 只是节点片段，适合合并进已有配置，不能代替完整配置直接运行。

### 方法二：通过本机静态 URL 导入

服务器执行：

```bash
./reality serve
```

静态容器只读挂载 `data/client/`，默认仅监听服务器的 `127.0.0.1:8088`。在 Windows PowerShell 保持下面的 SSH 隧道运行：

```powershell
ssh -N -L 8088:127.0.0.1:8088 用户名@服务器公网IP
```

然后在 Clash Verge Rev 中新建 URL 配置，填写：

```text
http://127.0.0.1:8088/mihomo.yaml
```

停止静态服务：

```bash
./reality serve-stop
```

`mihomo.yaml` 包含 UUID 等访问凭据，因此静态服务不会默认监听公网。虽然可以在 `.env` 把 `CONFIG_BIND` 改成 `0.0.0.0`，但这会让任何能访问该端口的人读取配置，强烈不建议这样做。

## 管理命令

```bash
./reality status       # 容器与健康状态
./reality check        # 校验服务端配置和伪装站点 TLS 能力
./reality show         # 输出完整 Mihomo 配置（包含客户端凭据）
./reality proxy        # 输出节点 YAML
./reality uri          # 输出分享链接
./reality export       # 导出 Clash/Mihomo 文件
./reality serve        # 启动回环地址上的静态配置服务
./reality serve-stop   # 停止静态配置服务
./reality logs         # 查看日志
./reality restart      # 重启
./reality down         # 停止
```

## GitHub 自动构建镜像

仓库已经包含 `.github/workflows/docker.yml`。推送到 `main` 后，GitHub Actions 会构建 `linux/amd64`、`linux/arm64` 镜像并发布到：

```text
ghcr.io/你的GitHub用户名/仓库名:latest
```

PR 只验证构建，不会发布镜像；`v1.2.3` 形式的 Git 标签会额外生成 `1.2.3`、`1.2` 标签。首次推送：

```bash
git remote add origin git@github.com:你的GitHub用户名/仓库名.git
git push -u origin main
```

构建成功后，将服务器 `.env` 改成实际地址：

```dotenv
REALITY_IMAGE=ghcr.io/你的GitHub用户名/仓库名:latest
```

此后 `./reality up` 会拉取 GHCR 镜像并以 `--no-build` 启动；保留默认值 `vless-reality:local` 时仍在本机快速构建。公开镜像无需登录，私有镜像需要先执行 `docker login ghcr.io`。如果 Actions 发布时报权限错误，在仓库 Settings → Actions → General → Workflow permissions 中允许 Read and write permissions。

`data/` 和 `.env` 已加入 `.gitignore`，权限为 `0700/0600`。UUID、分享链接和客户端 YAML 都是访问凭据，不要提交 Git、贴到公开聊天或交给不可信设备。

## Reality 伪装站点选择

默认站点只是开箱即用的通用值。更稳妥的 target 应满足：

1. 从 VPS 所在网络可稳定访问 TCP 443。
2. 支持 TLS 1.3，证书中的 SNI 与配置一致。
3. 尽量选择与 VPS 同地区、同 ASN 或网络路径相近的稳定站点。
4. 不要填写自己的代理地址、需要登录的站点或经常跳转/阻断的站点。

执行 `./reality check` 可调用 Xray 官方 `tls ping` 检查。Reality 对未认证连接会回落到 target；错误选择大型免费 CDN 可能使服务器成为该站点的转发器并消耗带宽。

## 速度建议

- 优先选线路质量好的 VPS；地域、带宽、晚高峰丢包通常比 Docker 开销更重要。
- 本方案使用 Xray 官方 distroless 镜像、RAW/TCP、Vision，不经过 Nginx/Caddy/面板，也不叠加 WebSocket。
- 外部 443 直接映射到容器 443，只有一层 Docker NAT，通常不是性能瓶颈。
- 服务端 outbound 已启用 TCP Fast Open；它依赖宿主机 `net.ipv4.tcp_fastopen` 至少包含客户端位 `1`。
- 若宿主机支持 BBR，可将拥塞控制改为 BBR；先执行 `sysctl net.ipv4.tcp_available_congestion_control` 确认，不要在不支持时强行配置。
- 用 `iperf3` 或实际大文件在不同时间段测试；单纯跑网页测速很容易被 CDN 路径误导。

## 当前字段依据

- Mihomo VLESS：<https://wiki.metacubex.one/config/proxies/vless/>
- Xray REALITY：<https://xtls.github.io/config/transports/reality.html>
- Xray VLESS inbound：<https://xtls.github.io/config/inbounds/vless.html>
- Xray RAW transport：<https://xtls.github.io/config/transports/raw.html>
- Xray 官方镜像：<https://ghcr.io/xtls/xray-core>

Xray `26.3.27` 服务端使用当前字段 `settings.users`、`streamSettings.method: raw` 和 `realitySettings.target`；Mihomo 客户端仍使用 `network: tcp` 和 `reality-opts.public-key`。
