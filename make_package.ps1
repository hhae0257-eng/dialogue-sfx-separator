# ============================================================
#  배포본(zip) 만들기  -  공유용 깔끔한 패키지 생성
#  무거운 venv / 모델 / 임시파일을 제외하고 zip을 만듭니다.
#  받는 사람은 압축 풀고 install.bat 한 번 실행하면 됩니다.
# ============================================================
$ErrorActionPreference = "Stop"
chcp 65001 > $null
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

$StageName = "영상오디오분리도구"
$Stage = Join-Path $env:TEMP $StageName
$ZipOut = "D:\$StageName.zip"

Write-Host "배포 폴더 구성 중 (venv/모델/임시파일 제외)..." -ForegroundColor Yellow
if (Test-Path $Stage) { Remove-Item $Stage -Recurse -Force }

# robocopy 로 복사하면서 무거운/불필요 폴더 제외
$exDirs = @("venv",".git","_diag","_work","_out","__pycache__","pretrain",
            "results","input","node_modules","logs","cache",".github")
$exFiles = @("*.pyc","*.log","S33_*.wav")
# robocopy 종료코드 0~7 은 정상
& robocopy $Root $Stage /E /XD $exDirs /XF $exFiles /NFL /NDL /NJH /NJS /NP | Out-Null
if ($LASTEXITCODE -ge 8) { Write-Host "[!] 복사 중 오류" -ForegroundColor Red; exit 1 }

# 빈 폴더 구조 남겨두기 (install이 모델로 채움). WebUI가 시작 시 이 폴더들을 읽으므로 필수.
# Compress-Archive는 빈 폴더를 누락하므로 .gitkeep placeholder를 넣어 포함시킴.
$keepDirs = @("pretrain\multi_stem_models","pretrain\single_stem_models","pretrain\vocal_models","pretrain\VR_Models","input","results")
foreach ($kd in $keepDirs) {
    $full = Join-Path $Stage $kd
    New-Item -ItemType Directory -Force -Path $full | Out-Null
    Set-Content -Path (Join-Path $full ".gitkeep") -Value "" -NoNewline
}

Write-Host "압축 중 -> $ZipOut" -ForegroundColor Yellow
if (Test-Path $ZipOut) { Remove-Item $ZipOut -Force }
Compress-Archive -Path (Join-Path $Stage "*") -DestinationPath $ZipOut -CompressionLevel Optimal

Remove-Item $Stage -Recurse -Force
$sizeMB = [math]::Round((Get-Item $ZipOut).Length/1MB,1)
Write-Host ""
Write-Host "완료!  $ZipOut  ($sizeMB MB)" -ForegroundColor Green
Write-Host "이 zip 을 공유하세요. 받는 사람: 압축 해제 -> install.bat 실행." -ForegroundColor Green
Read-Host "엔터를 누르면 종료"
