# ============================================================
#  대사 / 효과음 / 음악 분리  (Bandit Plus - DnR, 3-stem)
#  영상(mp4, mov, mkv...) 또는 오디오(wav, mp3, flac...) 파일을
#  이 스크립트(또는 .bat)에 드래그&드롭하면 자동 분리됩니다.
#  결과는 원본 파일과 같은 폴더에 _대사 / _효과음 / _음악 으로 저장됩니다.
# ============================================================
param(
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Files
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$Py   = Join-Path $Root "venv\Scripts\python.exe"
$Cli  = Join-Path $Root "scripts\msst_cli.py"
$Cfg  = Join-Path $Root "configs_backup\multi_stem_models\model_bandit_plus_dnr_sdr_11.47.chpt.yaml"
$Ckpt = Join-Path $Root "pretrain\multi_stem_models\model_bandit_plus_dnr_sdr_11.47.chpt"

$VideoExt = @(".mp4",".mov",".mkv",".avi",".webm",".m4v",".ts",".mpg",".mpeg",".wmv")

if (-not $Files -or $Files.Count -eq 0) {
    Write-Host "사용법: 영상/오디오 파일을 이 스크립트(또는 .bat)에 드래그&드롭하세요." -ForegroundColor Yellow
    Read-Host "엔터를 누르면 종료"
    exit
}

foreach ($f in $Files) {
    if (-not (Test-Path $f)) { Write-Host "건너뜀(파일 없음): $f" -ForegroundColor Red; continue }
    $src  = Get-Item $f
    $name = [System.IO.Path]::GetFileNameWithoutExtension($src.Name)
    $dir  = $src.DirectoryName
    $ext  = $src.Extension.ToLower()

    # 작업용 임시 입력 폴더 (깨끗하게)
    $work = Join-Path $Root "_work"
    if (Test-Path $work) { Remove-Item $work -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $work | Out-Null

    Write-Host "`n==== 처리 시작: $($src.Name) ====" -ForegroundColor Cyan

    if ($VideoExt -contains $ext) {
        Write-Host "영상에서 오디오 추출 중 (44.1kHz 스테레오)..." -ForegroundColor Gray
        $wav = Join-Path $work "$name.wav"
        & ffmpeg -y -i "$($src.FullName)" -vn -ac 2 -ar 44100 -c:a pcm_s16le "$wav" 2>$null
        if (-not (Test-Path $wav)) { Write-Host "오디오 추출 실패: $($src.Name)" -ForegroundColor Red; continue }
    } else {
        Copy-Item $src.FullName (Join-Path $work "$name$ext") -Force
    }

    # 결과 임시 폴더
    $out = Join-Path $Root "_out"
    if (Test-Path $out) { Remove-Item $out -Recurse -Force }
    New-Item -ItemType Directory -Force -Path $out | Out-Null

    Write-Host "분리 중 (GPU)... 길이에 따라 수 분 소요됩니다." -ForegroundColor Gray
    & $Py $Cli -i $work -o $out --model_type bandit --config_path $Cfg --model_path $Ckpt `
        --output_format wav --device cuda --device_ids 0

    # 결과 이름 정리해서 원본 폴더로 이동
    $map = @{ "_speech" = "_대사"; "_effects" = "_효과음"; "_music" = "_음악" }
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
