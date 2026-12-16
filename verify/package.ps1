param([switch] $Sign)
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') { throw 'Run only in an isolated GitHub-hosted Windows VM.' }
$source = 'https://github.com/outhern-Forest/SunnyReef/releases/download/v5.0/SunnyReef5.0-Direct-x64.zip'
$zipHash = 'ff3e2635253b83cacd196228f40cb3f82b57896f0a4e10c6a741a6c08836dd27'
$originalHash = '54a2d0a5928eacf1bbb067e53071800b42422311a0bad5f90382ee6f5cc65569'
$zip = Join-Path $env:RUNNER_TEMP 'pinned-5.0.zip'
$app = Join-Path $env:RUNNER_TEMP 'SunnyReef-5.0-Test.exe'
$tool = (Get-ChildItem (Join-Path ([Environment]::GetFolderPath('ProgramFilesX86')) 'Windows Kits\10\bin\*\x64\signtool.exe') | Sort-Object FullName -Descending | Select-Object -First 1).FullName
& curl.exe -q -fsSL --proto '=https' --max-time 100 --retry 2 -o $zip $source
if ($LASTEXITCODE -ne 0 -or (Get-FileHash $zip).Hash -ne $zipHash) { throw 'Wrong release archive.' }
$archive = [IO.Compression.ZipFile]::OpenRead($zip)
try { [IO.Compression.ZipFileExtensions]::ExtractToFile($archive.GetEntry('SunnyReef-5.0.exe'),$app,$false) }
finally { $archive.Dispose() }
if ((Get-FileHash $app).Hash -ne $originalHash) { throw 'Unexpected source executable.' }
$orig = [IO.File]::ReadAllBytes($app)
# The compiler input is private. Transfer the rebuilt test EXE as its changed ranges
# relative to the pinned, unsigned 5.0 portable build, without publishing source or keys.
# Confirm the full test build hash before signing or running anything.
$delta = Get-Content -Raw (Join-Path $PSScriptRoot 'desktop-build.json') | ConvertFrom-Json
if ($delta.sourceSHA256 -ne $originalHash) { throw 'Wrong source for desktop test build' }
$originalHash = '21590a7737cfdb40258ac218ee1f1c05d5a0418207f87a401cac07008a487cda'
$out = [byte[]]::new($orig.Length - $delta.reducedTextPadding)
[Array]::Copy($orig,0,$out,0,[int]$delta.dataOffset)
[Array]::Copy($orig,[int]($delta.dataOffset + $delta.reducedTextPadding),$out,[int]$delta.dataOffset,[int]($out.Length-$delta.dataOffset))
foreach ($range in $delta.ranges) {
    [Convert]::FromHexString([string]$range[1]).CopyTo($out,[int]$range[0])
}
if ($delta.builtSHA256 -ne $originalHash -or [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($out)) -ne $originalHash) { throw 'Test build mismatch' }
[IO.File]::WriteAllBytes($app,$out)
$orig = $out
$pe = [BitConverter]::ToInt32($orig,60)
$checksumAt = $pe + 24 + 64
$tableAt = $pe + 24 + 112 + 32
if ([BitConverter]::ToUInt16($orig,$pe+24) -ne 0x20b -or [BitConverter]::ToInt64($orig,$tableAt) -ne 0 -or $orig.Length % 8) { throw 'Unexpected PE32+ layout.' }
if ($Sign) {
    $dir = New-Item -Type Directory signature
    $cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject 'CN=SunnyReef 5.0 TEST ONLY - Self-Signed' -CertStoreLocation 'Cert:\CurrentUser\My' -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 -KeyExportPolicy NonExportable -NotBefore (Get-Date).AddMinutes(-10) -NotAfter (Get-Date).AddYears(1)
    $thumb = $cert.Thumbprint
    try {
        & $tool sign /s My /sha1 $thumb /fd SHA256 /d 'SunnyReef 5.0 TEST ONLY' /tr http://timestamp.digicert.com /td SHA256 $app
        if ($LASTEXITCODE -ne 0) { throw 'Signing or RFC 3161 timestamp failed.' }
    } finally {
        Remove-Item -LiteralPath ("Cert:\CurrentUser\My\" + $thumb) -DeleteKey -Force
    }
    if (Test-Path ("Cert:\CurrentUser\My\" + $thumb)) { throw 'Test key cleanup failed.' }
    $signed = [IO.File]::ReadAllBytes($app)
    if ([BitConverter]::ToInt32($signed,$tableAt) -ne $orig.Length) { throw 'Bad certificate table.' }
    $hash = (Get-FileHash $app).Hash
    # Portable signature evidence only. No executable, private key or trust-store change.
    [ordered]@{
        inputSHA256 = $originalHash
        signedSHA256 = $hash
        originalSize = $orig.Length
        certThumbprint = $thumb
        checksum = [Convert]::ToBase64String($signed,$checksumAt,4)
        directory = [Convert]::ToBase64String($signed,$tableAt,8)
        publicCertificateTable = [Convert]::ToBase64String($signed,$orig.Length,($signed.Length - $orig.Length))
    } | ConvertTo-Json | Set-Content signature\pe.json
    "filehash=$hash" >> $env:GITHUB_OUTPUT
} else {
    $dir = New-Item -Type Directory evidence
    $d = Get-Content -Raw signature\pe.json | ConvertFrom-Json
    $thumb = $d.certThumbprint
    $hash = $env:EXPECTED_SHA256
    if ($d.signedSHA256 -ne $hash -or $d.inputSHA256 -ne $originalHash -or $d.originalSize -ne $orig.Length) { throw 'Signature metadata mismatch.' }
    $check = [Convert]::FromBase64String($d.checksum)
    $entry = [Convert]::FromBase64String($d.directory)
    $table = [Convert]::FromBase64String($d.publicCertificateTable)
    if ($check.Length -ne 4 -or $entry.Length -ne 8 -or [BitConverter]::ToInt32($entry,0) -ne $orig.Length -or [BitConverter]::ToInt32($entry,4) -ne $table.Length) { throw 'Signature sizes mismatch.' }
    $check.CopyTo($orig,$checksumAt)
    $entry.CopyTo($orig,$tableAt)
    $stream = [IO.File]::Open($app,[IO.FileMode]::Create)
    try { $stream.Write($orig); $stream.Write($table) } finally { $stream.Dispose() }
}
if ((Get-FileHash $app).Hash -ne $hash) { throw 'Signed executable differs from SignTool output.' }
$auth = Get-AuthenticodeSignature -FilePath $app
$report = [ordered]@{
    os = (Get-CimInstance Win32_OperatingSystem).Caption
    signedSHA256 = $hash
    type = [string]$auth.SignatureType
    signer = $auth.SignerCertificate.Subject
    signerThumbprint = $auth.SignerCertificate.Thumbprint
    timestampAuthority = $auth.TimeStamperCertificate.Subject
    trust = [string]$auth.Status
    windowsMessage = $auth.StatusMessage
    inUserTrustedRoots = Test-Path ("Cert:\CurrentUser\Root\" + $thumb)
    inMachineTrustedRoots = Test-Path ("Cert:\LocalMachine\Root\" + $thumb)
    privateKeyInPersonalStore = Test-Path ("Cert:\CurrentUser\My\" + $thumb)
}
$report | ConvertTo-Json | Tee-Object -FilePath (Join-Path $dir.FullName 'authenticode.json')
if ($auth.SignerCertificate.Thumbprint -ne $thumb -or $auth.SignatureType -ne 'Authenticode' -or !$auth.TimeStamperCertificate -or $auth.Status -eq 'HashMismatch' -or $report.inUserTrustedRoots -or $report.inMachineTrustedRoots -or $report.privateKeyInPersonalStore) { throw 'Missing or unexpected embedded signing information.' }
$PSNativeCommandUseErrorActionPreference = $false
$verify = & $tool verify /pa /v $app 2>&1 | Out-String
$code = $LASTEXITCODE
$verify | Tee-Object -FilePath (Join-Path $dir.FullName 'signtool.txt')
# Only the untrusted root error is expected for the isolated, self-signed build.
if ($code -eq 0 -or $verify -notmatch 'not trusted|untrusted root|800[Bb]0109|not trusted by the trust provider') { throw 'Unexpected Authenticode verification result.' }
exit 0
