# ============================================================
#  ★ 시작하기 - 영상 오디오 분리 도구 (안내형 단일 진입점)
#  설치가 안 돼 있으면 자동 설치, 돼 있으면 사용 메뉴를 띄웁니다.
# ============================================================
$ErrorActionPreference = "Stop"
chcp 65001 > $null
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
Add-Type -AssemblyName System.Windows.Forms | Out-Null
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

$VPY  = Join-Path $Root "venv\Scripts\python.exe"
$Cli  = Join-Path $Root "scripts\msst_cli.py"
$Bandit = Join-Path $Root "pretrain\multi_stem_models\model_bandit_plus_dnr_sdr_11.47.chpt"
$BsRofo = Join-Path $Root "pretrain\vocal_models\model_bs_roformer_ep_317_sdr_12.9755.ckpt"
$VideoExt = @(".mp4",".mov",".mkv",".avi",".webm",".m4v",".ts",".mpg",".mpeg",".wmv")

function Installed { (Test-Path $VPY) -and (Test-Path $Bandit) -and (Test-Path $BsRofo) }

function Pick-Files {
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Multiselect = $true
    $dlg.Title = "분리할 영상 또는 오디오 파일 선택 (여러 개 가능)"
    $dlg.Filter = "영상·오디오 파일|*.mp4;*.mov;*.mkv;*.avi;*.webm;*.m4v;*.mp3;*.wav;*.flac;*.aac;*.m4a;*.ogg|모든 파일|*.*"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) { return $dlg.FileNames }
    return @()
}

function Separate($files, $mode) {
    if ($mode -eq "dialogue") {
        $cfg = Join-Path $Root "configs_backup\multi_stem_models\model_bandit_plus_dnr_sdr_11.47.chpt.yaml"
        $ckpt = $Bandit; $mtype = "bandit"
        $map = @{ "_speech"="_대사"; "_music"="_음악"; "_effects"="_효과음" }
    } else {
        $cfg = Join-Path $Root "configs_backup\vocal_models\model_bs_roformer_ep_317_sdr_12.9755.ckpt.yaml"
        $ckpt = $BsRofo; $mtype = "bs_roformer"
        $map = @{ "_vocals"="_목소리"; "_other"="_나머지" }
    }
    $lastDir = $null
    foreach ($f in $files) {
        if (-not (Test-Path $f)) { continue }
        $src = Get-Item $f
        $name = [System.IO.Path]::GetFileNameWithoutExtension($src.Name)
        $dir = $src.DirectoryName; $ext = $src.Extension.ToLower(); $lastDir = $dir

        $work = Join-Path $Root "_work"; if (Test-Path $work){Remove-Item $work -Recurse -Force}
        New-Item -ItemType Directory -Force -Path $work | Out-Null
        Write-Host "`n==== 처리 중: $($src.Name) ====" -ForegroundColor Cyan
        if ($VideoExt -contains $ext) {
            Write-Host "영상에서 소리 추출 중..." -ForegroundColor Gray
            & ffmpeg -y -i "$($src.FullName)" -vn -ac 2 -ar 44100 -c:a pcm_s16le (Join-Path $work "$name.wav") 2>$null
        } else {
            Copy-Item $src.FullName (Join-Path $work "$name$ext") -Force
        }
        $out = Join-Path $Root "_out"; if (Test-Path $out){Remove-Item $out -Recurse -Force}
        New-Item -ItemType Directory -Force -Path $out | Out-Null
        Write-Host "분리 중 (GPU)... 길이에 따라 시간이 걸립니다." -ForegroundColor Gray
        & $VPY $Cli -i $work -o $out --model_type $mtype --config_path $cfg --model_path $ckpt --output_format wav --device cuda --device_ids 0
        foreach ($stem in $map.Keys) {
            $p = Join-Path $out "$name$stem.wav"
            if (Test-Path $p) {
                $dest = Join-Path $dir "$name$($map[$stem]).wav"
                Move-Item $p $dest -Force
                Write-Host "저장: $dest" -ForegroundColor Green
            }
        }
        Remove-Item $work,$out -Recurse -Force -ErrorAction SilentlyContinue
    }
    if ($lastDir) { Start-Process explorer.exe $lastDir }
    Write-Host "`n완료! 결과 파일을 폴더에서 확인하세요." -ForegroundColor Green
}

# ---------- 첫 실행: 설치 분기 ----------
if (-not (Installed)) {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "  처음 오셨네요! 먼저 설치를 진행합니다." -ForegroundColor Cyan
    Write-Host "  (최초 1회만, 약 4GB 다운로드 / 10~20분 소요)" -ForegroundColor Cyan
    Write-Host "  설치가 끝나면 자동으로 사용 메뉴가 나타납니다." -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
    Read-Host "엔터를 누르면 설치를 시작합니다"
    & "$Root\install.ps1"
    if (-not (Installed)) {
        Write-Host "설치가 완료되지 않았습니다. 위 메시지를 확인 후 다시 실행해 주세요." -ForegroundColor Red
        Read-Host "엔터를 누르면 종료"; exit 1
    }
}

# ---------- 사용 메뉴 ----------
:menuloop while ($true) {
    Clear-Host
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "      영상 오디오 분리 도구  -  무엇을 할까요?" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
    Write-Host "   [1] 대사 / 음악 / 효과음  으로 나누기"
    Write-Host "   [2] 사람 목소리만 추출하기  (외침·노래 등 포함)"
    Write-Host "   [3] 화면(브라우저)으로 직접 다루기"
    Write-Host "   [4] 사용 설명 보기"
    Write-Host "   [0] 종료"
    Write-Host ""
    $c = Read-Host "번호를 입력하고 엔터"
    switch ($c) {
        "1" { $fs = Pick-Files; if ($fs.Count -gt 0) { Separate $fs "dialogue" }; Read-Host "`n엔터를 누르면 메뉴로" }
        "2" { $fs = Pick-Files; if ($fs.Count -gt 0) { Separate $fs "vocal" };    Read-Host "`n엔터를 누르면 메뉴로" }
        "3" { Start-Process (Join-Path $Root "WebUI_실행.bat"); Write-Host "`n새 창에서 화면이 켜집니다. 브라우저에서 http://127.0.0.1:7860 접속." -ForegroundColor Green; Read-Host "엔터를 누르면 메뉴로" }
        "4" { Start-Process notepad.exe (Join-Path $Root "README_먼저읽기.txt") }
        "0" { break menuloop }
        default { }
    }
}
