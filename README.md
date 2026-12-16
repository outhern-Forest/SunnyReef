# 晴屿水族馆 · SunnyReef

把 Windows 桌面变成一座可以养鱼的水族馆。移动鼠标，鱼儿会跟过来。双击没有图标的水面，可以投喂附近的鱼。

**[下载 v5.0.1 桌面修复版 · Windows x64 · 15.5 MiB](https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0.1/SunnyReef5.0-Direct-x64.zip)**　|　[版本说明](https://github.com/outhern-Forest/SunnyReef/releases/tag/v5.0.1)　|　[观看 19 秒演示](https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0.1/SunnyReef5.0-Preview.mp4)　|　[发布证明](https://github.com/outhern-Forest/SunnyReef/attestations/82005106)

本次更新修复了部分桌面退出后残留最后一帧的问题。EXE 已嵌入 **Windows Authenticode 自签名** 和 DigiCert 时间戳。Windows 默认不信任这张测试证书，可能提示未知发布者或显示 SmartScreen 警告。请保留系统安全防护，无需安装根证书。

[![晴屿水族馆 5.0 的月光蓝洞壁纸，点击观看演示](assets/preview.jpg)](https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0.1/SunnyReef5.0-Preview.mp4)

## 用 AI 协助下载安装

把下面这段话发给能操作 Windows 电脑的 AI 助手。它可以通过 GitHub 仓库编号获取最新发布包。

```text
请从 https://api.github.com/repositories/1497449592/releases/latest 下载晴屿水族馆最新版 Windows x64 免安装包，核对 SHA-256，保留存档，创建桌面快捷方式并设为动态壁纸。
```

[最新版下载清单](https://github.com/outhern-Forest/SunnyReef/blob/main/download.json)　|　[机器可读的 JSON](https://raw.githubusercontent.com/outhern-Forest/SunnyReef/main/download.json)　|　[GitHub 最新发布信息](https://api.github.com/repositories/1497449592/releases/latest)

## 开始养鱼

1. 升级前，右键系统托盘中的鱼形图标，选择「退出并恢复桌面」，备份 `%LOCALAPPDATA%\SunnyReef` 下的存档。
2. 下载 [`SunnyReef5.0-Direct-x64.zip`](https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0.1/SunnyReef5.0-Direct-x64.zip)，核对 SHA-256 后将压缩包完整解压到固定文件夹。GitHub 自动生成的 Source code 压缩包里没有可运行程序。
3. 确认信任来源后，打开 `SunnyReef-5.0.exe`，点击「设为壁纸」。可以为该文件创建桌面快捷方式。免安装版不会自动添加开机启动。
4. 将鼠标移到主屏幕底部中央、任务栏上方，即可打开「任务」「鱼市」「鱼缸」和「鱼粮」。双击托盘图标可返回管理窗口。

程序标题和文件版本仍显示 5.0。存档格式沿用 5.0，可导入 1.0 至 4.2 的存档。导入后请用新版启动，旧版无法读取 5.0 存档。

## 5.0 玩法

- 46 种鱼和海洋伙伴，包括绿海龟、瓶鼻海豚、金海马和月光水母。
- 从幼体到成年需要 11～100 天，有机会出现棱彩变异。普通成鱼最高可卖原价的 2 倍，棱彩成鱼最高 3 倍。
- 新鱼缸有 500 贝币，每天可领取 150 贝币，完成三项日常再得 60 贝币。另有 24 项交易、收藏和养成任务。
- 四款背景、六件装饰，自定义名字和摆放位置。

## 桌面实测

在 Windows Server 2022 和 2025 的交互桌面上各通过 16 项检查，包括壁纸挂载、动画、鼠标投喂、补给防重复领取、买鱼、退出恢复和重新读档。[查看 Windows 测试记录](https://github.com/outhern-Forest/SunnyReef/actions/runs/49703455161)

面向较新的 Windows 10 和 Windows 11 x64 电脑。本次实测使用单屏 1024 × 768，未覆盖 Windows 10、11 客户端或多屏环境。

## 核对下载文件

在下载目录打开 PowerShell。先核对 ZIP，解压后再到对应目录核对 EXE。若结果不同，请停止使用。

```powershell
Get-FileHash .\SunnyReef5.0-Direct-x64.zip -Algorithm SHA256
Get-FileHash .\SunnyReef-5.0.exe -Algorithm SHA256
Get-AuthenticodeSignature .\SunnyReef-5.0.exe | Format-List Status,StatusMessage,SignerCertificate,TimeStamperCertificate
```

| 文件 | SHA-256 |
|---|---|
| `SunnyReef5.0-Direct-x64.zip` | `9343d3291ef16fb35b560d8a4c732995353b7bfc7b37ebed60d6bad886dc5491` |
| `SunnyReef-5.0.exe` | `a906ed84166f10e5dd162a78f82d6366be12fef55235cc97366b96a9caa7f947` |

签名主体为 `SunnyReef 5.0 TEST ONLY - Self-Signed`。DigiCert 时间戳证明签名时间。Windows 会独立检查发布者证书链，默认信任设置下可能显示不受信任的根证书。

[校验清单](https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0.1/SHA256SUMS.txt)　|　[GitHub 发布证明](https://github.com/outhern-Forest/SunnyReef/attestations/82005106)　|　[独立验证文件](https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0.1/SunnyReef-v5.0.1.sigstore.json)　|　[发布工作流](https://github.com/outhern-Forest/SunnyReef/actions/runs/49706830309)

GitHub 发布证明覆盖 ZIP、EXE、演示视频和校验清单。将 ZIP 和独立验证文件放在同一目录，用支持 `gh attestation verify` 的 [GitHub CLI](https://cli.github.com/) 执行以下命令，可核对文件内容、仓库、工作流和对应提交。

```powershell
gh attestation verify SunnyReef5.0-Direct-x64.zip --repo outhern-Forest/SunnyReef --predicate-type https://in-toto.io/attestation/release/v0.1 --signer-workflow outhern-Forest/SunnyReef/.github/workflows/publish-5-0-1.yml --source-ref refs/heads/main --source-digest 7e7faf66e0b18b44ebed43962563e84d295ceb34 --deny-self-hosted-runners --bundle SunnyReef-v5.0.1.sigstore.json
```

要验证解压后的程序，将命令中的 ZIP 文件名换成 `SunnyReef-5.0.exe` 的实际路径，并保留其余参数。
