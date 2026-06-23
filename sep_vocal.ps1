# ============================================================
#  목소리(보컬) 추출  -  BS-Roformer (SDR 12.98)
#  대사/외침/노래 등 "사람 목소리"를 종류 안 가리고 추출합니다.
#  Bandit(대사 전용)이 못 잡는 비대사 음성(괴성·처리음·노래)에 유리.
#  영상/오디오 파일을 이 스크립트(또는 .bat)에 드래그&드롭하세요.
#  결과: 원본 폴더에 _목소리 / _나머지.wav
# ============================================================
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Files
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Py   = Join-Path $Root "venv\Scripts\python.exe"
$Cli  = Join-Path $Root "scripts\msst_cli.py"
$Cfg  = Join-Path $Root "configs\vocal_models\model_bs_roformer_ep_317_sdr_12.9755.ckpt.yaml"
$Ckpt = Join-Path $Root "pretrain\vocal_models\model_bs_roformer_ep_317_sdr_12.9755.ckpt"

$VideoExt = @(".mp4",".mov",".mkv",".avi",".webm",".m4v",".ts",".mpg",".mpeg",".wmv")

if (-not $Files -or $Files.Count -eq 0) {
    Write-Host "사용법: 영상/오디오 파일을 이 스크립트(또는 .bat)에 드래그&드롭하세요." -ForegroundColor Yellow
    Read-Host "엔터를 누르면 종료"; exit
}

foreach ($f in $Files) {
    if (-not (Test-Path $f)) { Write-Host "건너뜀(없음): $f" -ForegroundColor Red; continue }
    $src  = Get-Item $f
    $name = [System.IO.Path]::GetFileNameWithoutExtension($src.Name)
    $dir  = $src.DirectoryName
    $ext  = $src.Extension.ToLower()

    $work = Join-Path $Root "_work"; if (Test-Path $work){Remove-Item $work -Recurse -Force}
    New-Item -ItemType Directory -Force -Path $work | Out-Null

    Write-Host "`n==== 처리 시작: $($src.Name) ====" -ForegroundColor Cyan
    if ($VideoExt -contains $ext) {
        Write-Host "영상에서 오디오 추출 중..." -ForegroundColor Gray
        $wav = Join-Path $work "$name.wav"
        & ffmpeg -y -i "$($src.FullName)" -vn -ac 2 -ar 44100 -c:a pcm_s16le "$wav" 2>$null
        if (-not (Test-Path $wav)) { Write-Host "오디오 추출 실패" -ForegroundColor Red; continue }
    } else {
        Copy-Item $src.FullName (Join-Path $work "$name$ext") -Force
    }

    $out = Join-Path $Root "_out"; if (Test-Path $out){Remove-Item $out -Recurse -Force}
    New-Item -ItemType Directory -Force -Path $out | Out-Null

    Write-Host "목소리 추출 중 (GPU)..." -ForegroundColor Gray
    & $Py $Cli -i $work -o $out --model_type bs_roformer --config_path $Cfg --model_path $Ckpt `
        --output_format wav --device cuda --device_ids 0

    $map = @{ "_vocals" = "_목소리"; "_other" = "_나머지" }
    foreach ($stem in $map.Keys) {
        $produced = Join-Path $out "$name$stem.wav"
        if (Test-Path $produced) {
            $dest = Join-Path $dir "$name$($map[$stem]).wav"
            Move-Item $produced $dest -Force
            Write-Host "저장: $dest" -ForegroundColor Green
        }
    }
    Remove-Item $work,$out -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host "==== 완료: $($src.Name) ====" -ForegroundColor Cyan
}
Write-Host "`n전체 작업 완료." -ForegroundColor Green
Read-Host "엔터를 누르면 종료"
