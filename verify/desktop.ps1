$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:RUNNER_ENVIRONMENT -ne 'github-hosted') { throw 'Requires an isolated GitHub-hosted Windows VM.' }
Add-Type -AssemblyName System.Windows.Forms,System.Drawing
Add-Type -Path (Join-Path $PSScriptRoot 'Window.cs')
$app = Join-Path $env:RUNNER_TEMP 'SunnyReef-5.0-Test.exe'
$save = Join-Path $env:LOCALAPPDATA 'SunnyReef\aquarium.sav'
if (Test-Path (Split-Path $save)) { throw 'The test requires a clean profile.' }
$screen = [Windows.Forms.Screen]::PrimaryScreen
$width = $screen.Bounds.Width
$height = $screen.Bounds.Height
$bottom = $screen.WorkingArea.Bottom
$session = (Get-Process -Id $PID).SessionId
$initialWallpaper = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper
$explorers = @(Get-Process explorer | Where-Object SessionId -EQ $session | ForEach-Object Id)
if (!$explorers -or ![Environment]::UserInteractive -or $session -eq 0) { throw 'No Explorer desktop' }
$os = Get-CimInstance Win32_OperatingSystem
$res = [ordered]@{
    os = $os.Caption
    build = $os.BuildNumber
    startedUTC = [DateTime]::UtcNow.ToString('o')
    run = $env:GITHUB_RUN_ID
    revision = $env:GITHUB_SHA
    signedSHA256 = (Get-FileHash $app).Hash
    interactiveSession = $session
    resolution = @($width,$height)
    workAreaBottom = $bottom
    dpi = [WindowTest]::GetDpiForSystem()
    input = 'SetCursorPos + user32 mouse down/up on the visible desktop'
    results = [ordered]@{}
    saves = [ordered]@{}
}
function Test-Step([string]$name,[bool]$success) {
    $res.results[$name]=$success
    Write-Host "$name = $success"
}
function Read-Tank([string]$name) {
    $b = [IO.File]::ReadAllBytes($save)
    if ($b.Length -ne 5224) { throw 'Unexpected 5.0 save size' }
    $data = [ordered]@{
        coins = [BitConverter]::ToInt64($b,16) / 86400
        food = [BitConverter]::ToInt32($b,28)
        pets = [BitConverter]::ToInt32($b,32)
        dailyClaimed = [bool]([BitConverter]::ToUInt32($b,4996) -band 134217728)
    }
    $res.saves[$name]=$data
    Write-Host "$name $($data | ConvertTo-Json -Compress)"
    return $data
}
function Get-Scale([double]$x,[double]$y) {
    [Math]::Min([Math]::Min($x/1010,$y/663),[Math]::Max([double]$res.dpi/96,[Math]::Min($x/1380,$y/810)))
}
function Save-Frame([string]$name,[int[]]$box) {
    $img = [Drawing.Bitmap]::new($box[2],$box[3])
    $g = [Drawing.Graphics]::FromImage($img)
    try {
        $g.CopyFromScreen($box[0],$box[1],0,0,$img.Size)
        $img.Save((Join-Path $pwd "evidence\$name.png"),[Drawing.Imaging.ImageFormat]::Png)
    } finally { $g.Dispose(); $img.Dispose() }
}
function Get-BackgroundFingerprint([string]$stage) {
    # Record only an RGB hash and a few colour samples from the icon-free work area.
    $pixels=[Drawing.Bitmap]::new(360,240,[Drawing.Imaging.PixelFormat]::Format24bppRgb)
    $paint=[Drawing.Graphics]::FromImage($pixels)
    try {
        $paint.CopyFromScreen(312,172,0,0,$pixels.Size)
        $bytes=[IO.MemoryStream]::new()
        try {
            $pixels.Save($bytes,[Drawing.Imaging.ImageFormat]::Bmp)
            $hash=[Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes.ToArray()))
            if ($stage -eq 'baseline') { $script:referenceImage=$bytes.ToArray() }
            if ($stage -eq 'during') { $res.wallpaperDifference=[WindowTest]::Difference($referenceImage,$bytes.ToArray()) }
            if ($stage -like 'after*') { $res.restorationDifference=[WindowTest]::Difference($referenceImage,$bytes.ToArray()) }
            $class=[WindowTest]::Obstruction(512,384,$false)
            $colours=@(10,70,110,160,210 | ForEach-Object { $pixels.GetPixel($_,$_).Name })
            $res.fingerprints[$stage] = [ordered]@{ sha256=$hash; samples=$colours; top=$class }
            Write-Host "$stage  $class $colours $hash"
            return $hash
        } finally { $bytes.Dispose() }
    } finally { $paint.Dispose(); $pixels.Dispose() }
}
function Start-Reef {
    $script:proc = Start-Process -FilePath $app -PassThru
    for ($i = 0; $i -lt 60; ++$i) {
        if ($proc.HasExited) { throw "Early process exit $($proc.ExitCode)" }
        $script:main = [WindowTest]::Find($proc.Id,'SunnyReefWindow.v1.0')
        if ($main -and [WindowTest]::IsWindowVisible($main)) { Start-Sleep -Milliseconds 1700; return }
        $dialog = [WindowTest]::Find($proc.Id,'#32770')
        if ($dialog -and [WindowTest]::IsWindowVisible($dialog)) {
            Save-Frame 'app-dialog' ([WindowTest]::Box($dialog))
            throw 'Startup dialog appeared'
        }
        Start-Sleep -Milliseconds 200
    }
    throw 'No visible main window within 12 s'
}
function Stop-Reef {
    if (![WindowTest]::Quit($main,$proc.Id)) { throw 'Cannot request normal shutdown' }
    if (!$proc.WaitForExit(8000) -or $proc.ExitCode -ne 0) { throw "Unexpected shutdown result $($proc.ExitCode)" }
    Start-Sleep -Milliseconds 800
}
try {
    # The hosted runner starts with its terminal in the foreground.
    $shell=New-Object -ComObject Shell.Application
    $shell.MinimizeAll()
    Start-Sleep -Seconds 2
    $desktopClasses = @('Progman','WorkerW','SysListView32','SHELLDLL_DefView','SunnyReefBackground')
    $emptyClass = [WindowTest]::Hover(($width/2),($height/2))
    for ($j=0; $j -lt 4 -and $desktopClasses -notcontains $emptyClass; $j++) {
        Write-Host "Desktop covered by $([WindowTest]::Obstruction($width/2,$height/2,$true))"
        $shell.MinimizeAll()
        Start-Sleep -Seconds 1
        $emptyClass = [WindowTest]::Hover(($width/2),($height/2))
    }
    if ($desktopClasses -notcontains $emptyClass) { throw "Desktop obscured before launch by $emptyClass" }
    $res.fingerprints = [ordered]@{}
    $before = Get-BackgroundFingerprint 'before'
    Start-Sleep -Milliseconds 1200
    $before = Get-BackgroundFingerprint 'baseline'
    Start-Reef
    $res.title = [WindowTest]::Title($main)
    $box = [WindowTest]::Box($main)
    $res.clientBox = $box
    Test-Step 'launch' ($proc.Responding -and $res.title -eq '晴屿水族馆 5.0')
    Save-Frame '01-window' $box
    $initial = Read-Tank 'initial'
    Test-Step 'freshSave' ($initial.coins -eq 500 -and $initial.food -eq 60 -and $initial.pets -eq 21)
    $scale = Get-Scale $box[2] $box[3]
    [WindowTest]::Click(($box[0]+$box[2]-217*$scale),($box[1]+49*$scale),$false,$false)
    for ($i = 0; $i -lt 40; ++$i) {
        $wall = [WindowTest]::Find($proc.Id,'SunnyReefBackground')
        if ($wall -and ![WindowTest]::IsWindowVisible($main)) { break }
        Start-Sleep -Milliseconds 200
    }
    if (!$wall) {
        if ([WindowTest]::IsWindowVisible($main)) { Save-Frame 'wall-failure' $box }
        throw "Wallpaper child absent. Process exited = $($proc.HasExited)"
    }
    $parent = [WindowTest]::GetParent($wall)
    $res.wallHost = [WindowTest]::Class($parent)
    $res.wallBox = [WindowTest]::Box($wall)
    Test-Step 'explorerChild' (($res.wallHost -in 'WorkerW','Progman') -and ($explorers -contains [WindowTest]::Owner($parent)))
    Test-Step 'wallpaperVisible' ([WindowTest]::IsWindowVisible($wall) -and ![WindowTest]::IsWindowVisible($main) -and $res.wallBox[2] -eq $width -and $res.wallBox[3] -eq $height)
    if (!$res.results.explorerChild -or !$res.results.wallpaperVisible) { throw 'No Explorer wallpaper' }
    $cx = $width / 2
    $cy = $height / 2
    $scale = Get-Scale $width $height
    $dock = $bottom - 32.5 * $scale
    $area = @(96,0,($width-96),$bottom)
    $res.inputTarget = [WindowTest]::Hover($cx,$cy)
    for ($j=0; $j -lt 3 -and $desktopClasses -notcontains $res.inputTarget; $j++) {
        Write-Host "Wallpaper covered by $([WindowTest]::Obstruction($cx,$cy,$true))"
        $shell.MinimizeAll()
        Start-Sleep -Seconds 2
        $res.inputTarget = [WindowTest]::Hover($cx,$cy)
    }
    if ($desktopClasses -notcontains $res.inputTarget) { throw 'Wallpaper is obscured' }
    Start-Sleep -Seconds 6
    $during = Get-BackgroundFingerprint 'during'
    Save-Frame '02-wall' $area
    Start-Sleep -Milliseconds 1200
    Save-Frame '03-wall' $area
    $a = [Drawing.Bitmap]::new((Join-Path $pwd 'evidence\02-wall.png'))
    $b = [Drawing.Bitmap]::new((Join-Path $pwd 'evidence\03-wall.png'))
    $changed=0
    for ($y=6; $y -lt $a.Height-100; $y+=6) {
        for ($x=6; $x -lt $a.Width-6; $x+=6) {
            $u=$a.GetPixel($x,$y)
            $v=$b.GetPixel($x,$y)
            if ([Math]::Abs([int]$u.R-$v.R)+[Math]::Abs([int]$u.G-$v.G)+[Math]::Abs([int]$u.B-$v.B) -gt 25) { ++$changed }
        }
    }
    $a.Dispose(); $b.Dispose()
    $res.changedSamples=$changed
    Test-Step 'animatedScreen' ($changed -gt 25)
    [WindowTest]::Click($cx,$cy,$true,$true)
    $fed = Read-Tank 'doubleClick'
    Test-Step 'doubleClickFeed' ($fed.food -eq 59)
    $null=[WindowTest]::Hover(($cx-203*$scale),$dock)
    Save-Frame '04-dock' $area
    [WindowTest]::Click(($cx-203*$scale),$dock,$false,$true)
    Save-Frame '05-tasks' $area
    [WindowTest]::Click(($cx+251*$scale),($cy-152*$scale),$false,$true)
    $claimed=Read-Tank 'daily'
    Test-Step 'dailyReward' ($claimed.coins -eq 650 -and $claimed.dailyClaimed)
    [WindowTest]::Click(($cx+251*$scale),($cy-152*$scale),$false,$true)
    $repeat=Read-Tank 'dailyAgain'
    Test-Step 'noRepeatReward' ($claimed.dailyClaimed -and $repeat.coins -eq 650)
    [WindowTest]::Click(($cx+326*$scale),($cy-232*$scale),$false,$true)
    [WindowTest]::Click(($cx+12*$scale),$dock,$false,$true)
    $all=Read-Tank 'feedAll'
    Test-Step 'feedAll' ($all.food -eq 39 -and $all.pets -eq 21)
    Save-Frame '06-fed' $area
    [WindowTest]::Click(($cx-138*$scale),$dock,$false,$true)
    Save-Frame '07-market' $area
    [WindowTest]::Click(($cx-186*$scale),($cy-34*$scale),$false,$true)
    $buy=Read-Tank 'buy'
    Test-Step 'purchase' ($buy.pets -eq 22 -and $buy.coins -eq 635)
    Test-Step 'mainRemainedHidden' (![WindowTest]::IsWindowVisible($main) -and [WindowTest]::IsWindowVisible($wall))
    Stop-Reef
    Test-Step 'cleanExit' (![WindowTest]::IsWindow($wall) -and ![WindowTest]::IsWindow($main))
    Start-Sleep -Seconds 2
    $null = [WindowTest]::Hover($cx,$cy)
    if ($desktopClasses -notcontains [WindowTest]::Hover($cx,$cy)) {
        Write-Host "After exit covered by $([WindowTest]::Obstruction($cx,$cy,$true))"
        Start-Sleep -Seconds 2
    }
    $after = Get-BackgroundFingerprint 'after'
    for ($j=1; $j -le 4 -and $after -ne $before; $j++) {
        Start-Sleep -Milliseconds 1300
        $after = Get-BackgroundFingerprint "after$j"
    }
    # Preserve exact hash results separately. Explorer's compositing can round RGB channels.
    $res.exactRgbMatch = $after -eq $before
    Test-Step 'originalPixelsRestored' ($res.wallpaperDifference[0] -gt 10 -and $res.restorationDifference[0] -le 1.5 -and $res.restorationDifference[2] -le 0.005)
    $sameWallpaper = (Get-ItemProperty 'HKCU:\Control Panel\Desktop').WallPaper -eq $initialWallpaper
    Test-Step 'explorerPreserved' ($sameWallpaper -and [WindowTest]::IsWindow($parent) -and ($explorers -contains [WindowTest]::Owner($parent)))
    Start-Reef
    $reopened = Read-Tank 'reopen'
    Save-Frame '08-reopen' ([WindowTest]::Box($main))
    Test-Step 'persisted' ($proc.Responding -and ($reopened | ConvertTo-Json -Compress) -eq ($buy | ConvertTo-Json -Compress))
    Stop-Reef
    Test-Step 'secondExit' $true
    if ($res.results.Values -contains $false) { throw 'One or more observations failed' }
} catch {
    $res.error = $_.Exception.Message
    $res.line = $_.InvocationInfo.ScriptLineNumber
    throw
} finally {
    if ($proc -and !$proc.HasExited -and $main) { $null=[WindowTest]::Quit($main,$proc.Id) }
    [WindowTest]::RestoreDialog()
    $res.finishedUTC = [DateTime]::UtcNow.ToString('o')
    $res | ConvertTo-Json -Depth 6 | Set-Content evidence\desktop.json
}
