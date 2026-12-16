"""Package the exact Windows-tested SunnyReef executable. No signing key is needed."""
import base64
import hashlib
import io
import json
from pathlib import Path
import struct
import zipfile

APP = 'SunnyReef-5.0.exe'
ARCHIVE = 'SunnyReef5.0-Direct-x64.zip'
VIDEO = 'SunnyReef5.0-Preview.mp4'
ORIGINAL = '54a2d0a5928eacf1bbb067e53071800b42422311a0bad5f90382ee6f5cc65569'
BUILT = '21590a7737cfdb40258ac218ee1f1c05d5a0418207f87a401cac07008a487cda'
TESTED = 'a906ed84166f10e5dd162a78f82d6366be12fef55235cc97366b96a9caa7f947'


def check(data, digest):
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError('SHA-256 mismatch. Expected ' + digest)
    return data


def read(path, digest):
    return check(Path(path).read_bytes(), digest)


# Restore the validated build using the same public input files as Windows run 49703455161.
base = read('base.zip', 'ff3e2635253b83cacd196228f40cb3f82b57896f0a4e10c6a741a6c08836dd27')
preview = read(VIDEO, '8e8dd19a656dc190a6da065bdd7bfd581e5d0267edff19cea3cee8a992d46777')
with zipfile.ZipFile(io.BytesIO(base)) as original:
    exe = check(original.read(APP), ORIGINAL)
    guide = original.read('使用说明.txt').decode('utf-8-sig')
    growth = original.read('生长参考.txt')

delta = json.loads(read('desktop-build.json', '83099b3ef6e69f210a8ad480a2d9274a190d4cf8cdb2fe6006d13f1bfca4bb84'))
cut = delta['dataOffset']
app = bytearray(exe[:cut] + exe[cut + delta['reducedTextPadding']:])
for offset, hex_data in delta['ranges']:
    block = bytes.fromhex(hex_data)
    app[offset:offset + len(block)] = block
check(app, BUILT)

# The public Windows signing artifact holds only the Authenticode table and PE fields.
signature = read('public-signature.zip', '439abfaf1d9af2f41ffc8b40d21cd648d419435cb2c7df4292e8d9adc3f72a08')
with zipfile.ZipFile(io.BytesIO(signature)) as signed:
    record = json.loads(signed.read('pe.json'))
    auth = json.loads(signed.read('authenticode.json'))
if (record['inputSHA256'].lower() != BUILT or record['originalSize'] != len(app)
        or auth['signedSHA256'].lower() != TESTED or auth['type'] != 'Authenticode'
        or auth['signerThumbprint'] != '86E33EAD14AE66E5BCC7B44428B7B7181BD625D9'):
    raise ValueError('Unexpected test signature')
optional = struct.unpack_from('<I', app, 60)[0] + 24
app[optional + 64:optional + 68] = base64.b64decode(record['checksum'], validate=True)
app[optional + 144:optional + 152] = base64.b64decode(record['directory'], validate=True)
table = base64.b64decode(record['publicCertificateTable'], validate=True)
if struct.unpack_from('<II', app, optional + 144) != (len(app), len(table)):
    raise ValueError('Invalid certificate table')
app.extend(table)
check(app, TESTED)
Path(APP).write_bytes(app)

# Retain the portable file names and the 5.0 save format.
guide = guide.replace('晴屿水族馆 5.0　｜　任务中心与每日补给', '晴屿水族馆 5.0　｜　桌面修复版 v5.0.1　·　Windows x64')
guide = guide.replace('适用于 Windows 10 较新版本和 Windows 11 的 x64 电脑。', '面向较新的 Windows 10 和 Windows 11 x64 电脑。')
guide = guide.replace('免安装版　｜　上次替换 SunnyReef.exe 报错时优先选用', '本次修复部分桌面退出后残留最后一帧的问题。程序的窗口标题和文件版本仍显示 5.0。')
guide = guide.replace('程序无代码签名。已进行逻辑、渲染、模拟 Windows 接口与文件结构检查，尚未在真实 Windows 桌面测试。',
    '程序已嵌入 Authenticode 自签名和 DigiCert 时间戳。Windows 默认不信任这张测试证书，可能提示未知发布者。无需安装证书。'
    '已在 Windows Server 2022、2025 的交互桌面验证，尚未在 Windows 10 或 11 客户端实测。')
guide = guide.replace(ORIGINAL, TESTED)
if TESTED not in guide or '程序无代码签名' in guide or '尚未在真实' in guide or 'v5.0.1' not in guide:
    raise ValueError('Outdated instructions')
members = {APP: bytes(app), '使用说明.txt': guide.encode('utf-8-sig'), '生长参考.txt': growth}
with zipfile.ZipFile(ARCHIVE, 'w') as package:
    for filename, data in members.items():
        entry = zipfile.ZipInfo(filename, (2026, 12, 16, 10, 40, 4))
        entry.create_system = 0
        entry.external_attr = 0x20
        package.writestr(entry, data, compress_type=zipfile.ZIP_DEFLATED, compresslevel=7)

with zipfile.ZipFile(ARCHIVE) as package:
    if package.namelist() != list(members) or any(package.read(k) != v for k, v in members.items()):
        raise ValueError('Archive verification failed')
lines = [hashlib.sha256(Path(p).read_bytes()).hexdigest() + '  ' + p for p in (ARCHIVE, APP, VIDEO)]
Path('SHA256SUMS.txt').write_text('\n'.join(lines) + '\n', encoding='ascii')
print('\n'.join(lines))

