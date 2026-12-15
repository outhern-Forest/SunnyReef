# 晴屿水族馆 · SunnyReef

把 Windows 桌面变成一座可以养鱼的水族馆。移动鼠标，鱼儿会跟过来。双击没有图标的水面，可以投喂附近的鱼。

**[下载 5.0 免安装版 · Windows x64 · 15.5 MiB](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SunnyReef5.0-Direct-x64.zip)**　|　[版本说明](https://github.com/3198508532-cloud/SunnyReef/releases/tag/v5.0)　|　[观看 19 秒演示](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SunnyReef5.0-Preview.mp4)　|　[签名证明](https://github.com/3198508532-cloud/SunnyReef/attestations/81495608)

[![晴屿水族馆 5.0 的月光蓝洞壁纸，点击观看演示](assets/preview.jpg)](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SunnyReef5.0-Preview.mp4)

## 开始养鱼

1. 下载 [`SunnyReef5.0-Direct-x64.zip`](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SunnyReef5.0-Direct-x64.zip)，将压缩包完整解压到固定文件夹。
2. 打开 `SunnyReef-5.0.exe`，点击「设为壁纸」。
3. 将鼠标移到主屏幕底部中央、任务栏上方，即可打开「任务」「鱼市」「鱼缸」和「鱼粮」。
4. 要退出时，右键系统托盘中的鱼形图标，选择「退出并恢复桌面」。

## 5.0 玩法

- 46 种鱼和海洋伙伴，包括绿海龟、瓶鼻海豚、金海马和月光水母。
- 从幼体到成年需要 11～100 天，有机会出现棱彩变异。普通成鱼最高可卖原价的 2 倍，棱彩成鱼最高 3 倍。
- 新鱼缸有 500 贝币，每天可领取 150 贝币，完成三项日常再得 60 贝币。另有 24 项交易、收藏和养成任务。
- 四款背景、六件装饰，自定义名字和摆放位置。

## 用 AI 协助下载

将下面这段话发给可以联网的 AI 助手。[下载清单](https://raw.githubusercontent.com/3198508532-cloud/SunnyReef/main/download.json) 中包含下载直链、SHA-256、签名证明和使用方法。

```text
请读取下方的下载清单，帮我下载晴屿水族馆 5.0 的 Windows x64 免安装包。
请核对 ZIP 的 SHA-256，条件允许时再验证 GitHub 发布证明。
请告诉我验证结果和设置壁纸的方法，不要自动运行程序。
如果无法下载文件，请给我清单里的下载直链。
https://raw.githubusercontent.com/3198508532-cloud/SunnyReef/main/download.json
```

## 运行与升级

适用于 Windows 10 较新版本和 Windows 11 的 x64 电脑。程序已经过模拟测试，尚未在真实 Windows 桌面验证。请保留系统安全防护。

升级前请从系统托盘退出旧版，并备份 `%LOCALAPPDATA%\SunnyReef` 下的存档。5.0 可导入 1.0 至 4.2 的旧存档。导入后请用新版启动，旧版无法读取 5.0 存档。

## 核对文件与发布者

[查看 GitHub 签名证明](https://github.com/3198508532-cloud/SunnyReef/attestations/81495608)　|　[下载独立签名文件](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SunnyReef-v5.0.sigstore.json)　|　[查看本次验证记录](https://github.com/3198508532-cloud/SunnyReef/actions/runs/49499612432)

晴屿水族馆的 GitHub 仓库已对 5.0 的 ZIP、包内 EXE、演示视频和校验清单签署发布证明。证明用于核对文件来源和完整性，范围仅限已发布的文件。EXE 仍未嵌入 Windows Authenticode 签名。

### 在 Windows 上核对 SHA-256

在下载目录打开 PowerShell，运行下面的命令。将输出与 [GitHub 证明页](https://github.com/3198508532-cloud/SunnyReef/attestations/81495608) 上同名文件的 SHA-256 对照。如有差异，请停止使用。

```powershell
Get-FileHash .\SunnyReef5.0-Direct-x64.zip -Algorithm SHA256
```

| 文件 | SHA-256 |
|---|---|
| `SunnyReef5.0-Direct-x64.zip` | `ff3e2635253b83cacd196228f40cb3f82b57896f0a4e10c6a741a6c08836dd27` |
| `SunnyReef-5.0.exe` | `54a2d0a5928eacf1bbb067e53071800b42422311a0bad5f90382ee6f5cc65569` |

### 用 GitHub CLI 验证签名

将 [独立签名文件](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SunnyReef-v5.0.sigstore.json) 和待验证的 ZIP 放入同一目录。使用支持 `gh attestation verify` 的 [GitHub CLI](https://cli.github.com/) 运行以下命令。它会检查文件内容、签名仓库、工作流和对应提交，不会启动水族馆。

```powershell
gh attestation verify SunnyReef5.0-Direct-x64.zip --repo 3198508532-cloud/SunnyReef --predicate-type https://in-toto.io/attestation/release/v0.1 --signer-workflow 3198508532-cloud/SunnyReef/.github/workflows/attest-v5.yml --source-ref refs/heads/main --source-digest 8faf6d6124d8714559e78e819b69a937ae2e0159 --deny-self-hosted-runners --bundle SunnyReef-v5.0.sigstore.json
```

要验证解压后的程序，把命令中的 `SunnyReef5.0-Direct-x64.zip` 换成 `SunnyReef-5.0.exe` 的实际路径，保留其余参数。

[下载原始 SHA-256 校验清单](https://github.com/3198508532-cloud/SunnyReef/releases/download/v5.0/SHA256SUMS.txt)
