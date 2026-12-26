# Vultr VPS新服务器初始化脚本：更新系统、北京时间、Swap、BBR、防火墙

**这份Vultr教程按顺序讲 6 步：注册、加付款方式、开服务器、SSH 连上、跑初始化脚本、不用了删掉；新手照着做；第一台服务器推荐普通型 1 核 2 GB，每月 $10，按小时计费。** 还没有账号的先 [注册 Vultr](https://www.vultr.com/?ref=8985760)。开好服务器以后要做的几件设置写成了这个仓库里的 `vps-init.sh`，用法见[初始化脚本](#初始化脚本-vps-initsh-怎么用)。

**目录**：[**新手先开哪一款**](#vultr教程推荐新手先开哪一款) · [注册](#vultr注册邮箱注册和付款方式) · [登录](#vultr登录后台地址和两步验证) · [购买](#vultr-vps购买选类型机房和配置) · [创建服务器](#创建服务器系统ssh-密钥和自动备份) · [连上服务器](#连上服务器windowsmac-都用-ssh) · [初始化脚本](#初始化脚本-vps-initsh-怎么用) · [常见问题](#常见问题)

<p align="center"><img src="images/steps.svg" width="100%" alt="Vultr 从注册到服务器能用的 6 步"></p>
<p align="center">图 1：从注册到服务器能用的 6 步</p>

## Vultr教程推荐：新手先开哪一款

**第一台服务器选普通型（Regular）就够：拿不准选 1 核 2 GB 每月 $10，只是学命令、练手选 1 核 1 GB 每月 $5。** 三款都按小时计费，开错了删掉重开，只付用掉的几个小时：

> [!TIP]
> **拿不准就选性价比优先的 1 核 2 GB：每月 $10，装宝塔面板、搭一个 WordPress 博客内存够用。** 只想学 Linux 命令选 1 核 1 GB；要放几个网站选 2 核 4 GB，[领 $300 试用赠金注册](https://www.vultr.com/?ref=9644905-9J)，新账号 30 天内有效，先用赠金练手。

<!-- 推荐方案三款表：由 businesses/vultr/github/cards.py 生成，改内容改 cards.json -->
<table>
<thead>
<tr><th width="400" align="center">价格优先</th><th width="400" align="center">⭐ 性价比优先 · 推荐</th><th width="400" align="center">配置优先</th></tr>
</thead>
<tbody>
<tr><td align="center">普通型 1 核 1 GB</td><td align="center"><b>普通型 1 核 2 GB</b></td><td align="center">普通型 2 核 4 GB</td></tr>
<tr><td align="center">$5&nbsp;/&nbsp;月</td><td align="center"><b>$10&nbsp;/&nbsp;月</b></td><td align="center">$20&nbsp;/&nbsp;月</td></tr>
<tr><td align="center">1 GB 内存 · 25 GB SSD</td><td align="center"><b>2 GB 内存 · 55 GB SSD</b></td><td align="center">4 GB 内存 · 80 GB SSD</td></tr>
<tr><td align="center">每月 1 TB 流量</td><td align="center"><b>每月 2 TB 流量</b></td><td align="center">每月 3 TB 流量</td></tr>
<tr><td align="center">学 Linux 命令够用</td><td align="center"><b>装宝塔、搭博客够用</b></td><td align="center">几个网站放一台</td></tr>
<tr><td align="center"><a href="https://www.vultr.com/?ref=8985760">注册开通</a></td><td align="center"><b><a href="https://www.vultr.com/?ref=8985760">👉 注册开通</a></b></td><td align="center"><a href="https://www.vultr.com/?ref=9644905-9J">领 $300 赠金开通</a></td></tr>
</tbody>
</table>

价格以 Vultr 购买页为准。新账号能开的台数和单台价格有上限，后面“购买”一节讲怎么看、怎么提。

## Vultr注册：邮箱注册和付款方式

**Vultr注册只要邮箱和密码，点一下验证邮件就能登录；要开服务器，还得在 Billing（账单）页加一种付款方式。** 步骤：

1. 打开注册页，填邮箱、设密码，提交。
2. 去邮箱点 Vultr 发来的验证链接。
3. 登录后台，进左下角账户菜单里的 Billing 页，选付款方式：信用卡（Credit Card）、PayPal、支付宝（Alipay）、加密货币、电汇都有。
4. 绑信用卡可以勾“I just want to link my credit card - $0.00 deposit”，只绑卡、不充值；PayPal 和支付宝要先充一笔钱进余额。

支付宝的具体做法见 [Vultr 怎么用支付宝付款](https://www.vultr-cn.com/zhifubao/?f=gh-tut)。注意 Vultr 充进去的钱不退，按要用的金额充。

## Vultr登录：后台地址和两步验证

**Vultr登录的后台是 console.vultr.com，旧地址 my.vultr.com 会自动跳过去；建议登录后马上开两步验证。** 两步验证的入口：右上角点用户名 → Manage User → Authentication，支持手机上的验证器 App（比如 Google Authenticator），也支持 YubiKey 这类硬件密钥；开的时候顺手生成几个备用码存好，手机丢了靠它登录。

- 换了电脑或浏览器登录要输邮箱验证码：这是“受信任设备”（Trusted Device Security）功能，只在没登录过的设备上要。
- 用 Google 或 GitHub 账号登录的，两步验证在 Google、GitHub 那边设。

## Vultr VPS购买：选类型、机房和配置

**Vultr VPS购买在后台点 Deploy（部署）：先选类型 Shared CPU（共享 CPU），再在列表里选配置，最后选机房；右边的 Summary 随时显示每月多少钱。**

<p align="center"><img src="images/deploy-step1.png" width="100%" alt="Vultr 部署页：选 Shared CPU 和 vc2-1c-1gb"></p>
<p align="center">图 2：部署第一步，红框是要点的地方：Shared CPU 和 vc2-1c-1gb（每月 $5、每小时 $0.007）；机房在这个列表下面选</p>

- **类型**：新手选 Shared CPU。Dedicated CPU 是独享 CPU，贵很多；Cloud GPU、Bare Metal 用不上。
- **配置**：列表里 vc2 开头的是普通型，vc2-1c-1gb 就是 1 核 1 GB；vhf、vhp 是高频、高性能型，同样 1 核 1 GB 每月 $6。
- **机房**：离大陆近的是东京、大阪、首尔、新加坡，同一款配置价格一样；没有香港机房。
- **台数上限**：Billing 页的 Account Limits 写着这个账号最多能开几台、单台每月最多多少钱。我们这个老账号写的是 1 台、单台 $5，开更多要点那里的 Request Limit Increase 申请。

## 创建服务器：系统、SSH 密钥和自动备份

**点 Configure 进第二步：选系统、选 SSH 密钥、填主机名，最下面的自动备份默认是开的，不需要就关掉，能省掉每月 $1。**

<p align="center"><img src="images/deploy-step2.png" width="100%" alt="Vultr 部署第二步：Ubuntu 26.04 LTS、SSH 密钥、关掉自动备份"></p>
<p align="center">图 3：部署第二步要看的三处：系统版本、SSH 密钥、自动备份（开着每月多 $1）</p>

1. **系统**：选 Ubuntu，版本下拉里默认是最新的 26.10，新手选带 LTS 的 26.04（长期支持版，更新维护时间长）。
2. **SSH 密钥**：之前在 Orchestration → SSH Keys 里加过公钥的，这里选上，以后用密钥登录；没有就留空，用后台给的 root 密码登录。
3. **主机名**：随便起，比如 my-first-vps。
4. **自动备份（Automatic Backups）**：1 核 1 GB 这款要每月 $1。关的时候会弹一个确认框，勾上“Yes, I understand the risks”再点关闭。
5. 点右边的 Deploy，等服务器状态变成 Running 就好了。

点 Deploy 报错的两种情况，我们这次都遇到了：

- 提示“Request failed with status code 403”，没别的说明：我们这次是账号还没加付款方式，去 Billing 页绑卡以后这个提示就没了。
- 提示“Due to account inactivity, please verify your payment details”：账号很久没用，Vultr 要求先用付款方式付一笔钱验证，才让开服务器。

## 连上服务器：Windows、Mac 都用 SSH

**连服务器是 Vultr使用教程里新手最常卡住的一步：服务器 Running 以后，在后台点进这台服务器的 Overview（概览）页，能看到 IP 地址、用户名 root 和密码；Windows 10/11 的 PowerShell 和 Mac 的终端都自带 ssh 命令。**

```bash
ssh root@你的服务器IP
```

- 第一次连会问要不要信任这台服务器，输 yes。
- 用密码登录的：密码在 Overview 页点小眼睛就能看到，复制粘贴过来（输入时屏幕上不显示）。
- 用 SSH 密钥登录的：`ssh -i 私钥文件路径 root@你的服务器IP`。
- 连不上先在后台点 View Console，用网页上的控制台登录，看服务器本身是不是正常。

连上以后找密码、改 root 密码这些，见 [Vultr 买了怎么用](https://www.vultr-cn.com/zenmeyong/?f=gh-tut)。

## 初始化脚本 vps-init.sh 怎么用

**这是这份 Vultr VPS教程的最后一步：`vps-init.sh` 给刚开好的 Ubuntu、Debian 服务器用，root 登录后先 `--check` 看一遍，再执行。**

```bash
git clone https://github.com/vultr-tutorials/vultr-vps-setup.git
cd vultr-vps-setup
bash vps-init.sh --check   # 只检查：列出现状和会做的事，不改任何东西
bash vps-init.sh           # 列出会做的事，输入 y 才执行
bash vps-init.sh -y        # 不问，直接执行
```

服务器上没装 git 的，用 `curl -fsSL -o vps-init.sh https://raw.githubusercontent.com/vultr-tutorials/vultr-vps-setup/main/vps-init.sh` 只下这一个文件。

<table>
<thead>
<tr><th width="200" align="left">步骤</th><th width="460" align="left">做什么</th><th width="356" align="left">想撤回怎么办</th></tr>
</thead>
<tbody>
<tr><td align="left">更新软件包</td><td align="left">apt-get update、upgrade，配置文件有冲突时保留原来的</td><td align="left">不用撤回</td></tr>
<tr><td align="left">时区</td><td align="left">改成 Asia/Shanghai（北京时间）</td><td align="left">timedatectl set-timezone UTC</td></tr>
<tr><td align="left">Swap</td><td align="left">内存 1 GB 及以下加 1 GB，2 GB 及以下加 2 GB，写进 /etc/fstab；已有 Swap 就跳过</td><td align="left">swapoff /swapfile，删 /etc/fstab 里那一行</td></tr>
<tr><td align="left">BBR</td><td align="left">写 /etc/sysctl.d/99-bbr.conf，拥塞控制改成 bbr</td><td align="left">删这个文件后重启</td></tr>
<tr><td align="left">防火墙</td><td align="left">ufw 放行当前 SSH 端口和 80、443，再启用</td><td align="left">ufw disable</td></tr>
</tbody>
</table>

- 不建用户、不改 SSH 配置、不装面板，跑完还是原来的登录方式。
- 只支持 Ubuntu 和 Debian；别的系统会直接提示不支持、什么都不改。
- 内核有更新时，最后会提示重启，方便时运行 `reboot`。
- 测试：脚本过了 shellcheck 检查；在新开的 Vultr 服务器上完整跑一遍的输出，下次开服务器时补上。

## 常见问题

**Vultr注册要绑卡吗？**
注册不用，开服务器要先有付款方式：绑卡（可以不充钱），或者用 PayPal、支付宝充一笔。

**关机能省钱吗？**
不能。关机（Stop）照样按小时扣费，删除（Destroy）才停止计费。不用的服务器直接删掉。

**新账号能开几台？**
看 Billing 页的 Account Limits。上限不够，点 Request Limit Increase 申请提高。

**为什么第一台推荐 Ubuntu LTS？**
LTS 是长期支持版，更新维护的时间长，网上的教程也大多按它写。

**初始化脚本能在已经用了一段时间的服务器上跑吗？**
可以先跑 `--check` 看会改什么。已经在用的服务器有自己的防火墙规则时，先确认 80、443 以外的端口规则，再决定执行不执行。

[↑ 回到新手先开哪一款](#vultr教程推荐新手先开哪一款)
