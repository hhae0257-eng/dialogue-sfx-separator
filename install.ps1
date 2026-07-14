# ============================================================
#  대사/효과음/목소리 분리 도구 - 자동 설치기
#  대상: NVIDIA GPU (RTX 30/40/50 시리즈)
#  하는 일: Python venv 생성 -> PyTorch(cu128) -> 의존성 -> 모델 다운로드
# ============================================================
$ErrorActionPreference = "Stop"
chcp 65001 > $null
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8 } catch {}
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

function Say($m,$c="White"){ Write-Host $m -ForegroundColor $c }

Say "============================================================" Cyan
Say "  대사/효과음/목소리 분리 도구 설치" Cyan
Say "  (MSST + Bandit + BS-Roformer / NVIDIA GPU 전용)" Cyan
Say "============================================================" Cyan
Say ""

# ---- 1. Python 3.10 찾기 ----
Say "[1/5] Python 3.10 확인 중..." Yellow
$PyCmd = $null
$cands = @(
    @("py","-3.10"),
    @("python",""),
    @("python3","")
)
foreach ($c in $cands) {
    try {
        $exe = $c[0]; $arg = $c[1]
        $ver = if ($arg) { & $exe $arg --version 2>$null } else { & $exe --version 2>$null }
        if ($ver -match "3\.10\.") { $PyCmd = $c; break }
    } catch {}
}
if (-not $PyCmd) {
    Say "    Python 3.10이 없어 자동으로 설치합니다 (약 30MB)..." Yellow
    $pyInstaller = Join-Path $env:TEMP "python-3.10.11-amd64.exe"
    $pyUrl = "https://www.python.org/ftp/python/3.10.11/python-3.10.11-amd64.exe"
    try { & curl.exe -L -o $pyInstaller $pyUrl } catch {}
    if (Test-Path $pyInstaller) {
        Say "    Python 설치 중... (1~2분, 창이 잠깐 멈춘 듯 보여도 정상)" Gray
        Start-Process $pyInstaller -ArgumentList "/quiet","InstallAllUsers=0","PrependPath=1","Include_pip=1","Include_test=0" -Wait
        $auto = Join-Path $env:LOCALAPPDATA "Programs\Python\Python310\python.exe"
        if (Test-Path $auto) { $PyCmd = @($auto,""); Say "    Python 자동 설치 완료" Green }
    }
    if (-not $PyCmd) {
        Say "[!] Python 자동 설치 실패. 직접 설치해 주세요:" Red
        Say "    https://www.python.org/downloads/release/python-31011/" Red
        Say "    (설치 시 'Add Python to PATH' 체크) 후 다시 실행." Red
        Read-Host "엔터를 누르면 종료"; exit 1
    }
}
$pyExe = $PyCmd[0]; $pyArg = $PyCmd[1]
Say ("    OK: " + $pyExe + " " + $pyArg) Green

# ---- 2. venv ----
Say "[2/5] 가상환경(venv) 준비..." Yellow
if (-not (Test-Path "venv\Scripts\python.exe")) {
    if ($pyArg) { & $pyExe $pyArg -m venv venv } else { & $pyExe -m venv venv }
    Say "    venv 생성 완료" Green
} else { Say "    venv 이미 존재 - 건너뜀" Green }
$VPY = ".\venv\Scripts\python.exe"
& $VPY -m pip install --upgrade pip -q

# ---- 3. PyTorch cu128 (Blackwell/RTX50 포함 NVIDIA) ----
Say "[3/5] PyTorch(cu128) 설치 중... (약 3GB, 수 분 소요)" Yellow
& $VPY -m pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu128
if ($LASTEXITCODE -ne 0) { Say "[!] PyTorch 설치 실패" Red; Read-Host "엔터 종료"; exit 1 }

# ---- 4. 의존성 ----
Say "[4/5] 의존성 설치 중... (수 분 소요)" Yellow
& $VPY -m pip install -r requirements_infer.txt --only-binary=samplerate
if ($LASTEXITCODE -ne 0) { Say "[!] 의존성 설치 실패" Red; Read-Host "엔터 종료"; exit 1 }

# ---- 5. 필수 폴더 + 모델 다운로드 (없을 때만) ----
Say "[5/5] 폴더 준비 및 모델 확인/다운로드..." Yellow
# WebUI가 시작 시 읽는 빈 폴더들이 반드시 존재해야 함 (없으면 GUI 크래시)
foreach ($sub in @("multi_stem_models","single_stem_models","vocal_models","VR_Models")) {
    New-Item -ItemType Directory -Force -Path (Join-Path $Root "pretrain\$sub") | Out-Null
}
New-Item -ItemType Directory -Force -Path (Join-Path $Root "input") | Out-Null
New-Item -ItemType Directory -Force -Path (Join-Path $Root "results") | Out-Null
$models = @(
    @{ path="pretrain\multi_stem_models\model_bandit_plus_dnr_sdr_11.47.chpt";
       url="https://huggingface.co/Sucial/MSST-WebUI/resolve/main/All_Models/multi_stem_models/model_bandit_plus_dnr_sdr_11.47.chpt";
       name="Bandit (대사/음악/효과음, 142MB)" },
    @{ path="pretrain\vocal_models\model_bs_roformer_ep_317_sdr_12.9755.ckpt";
       url="https://huggingface.co/Sucial/MSST-WebUI/resolve/main/All_Models/vocal_models/model_bs_roformer_ep_317_sdr_12.9755.ckpt";
       name="BS-Roformer (목소리 추출, 639MB)" },
    @{ path="pretrain\single_stem_models\dereverb_mel_band_roformer_anvuew_sdr_19.1729.ckpt";
       url="https://huggingface.co/Sucial/MSST-WebUI/resolve/main/All_Models/single_stem_models/dereverb_mel_band_roformer_anvuew_sdr_19.1729.ckpt";
       name="Dereverb (리버브 제거, 913MB)" }
)
foreach ($m in $models) {
    if (Test-Path $m.path) { Say ("    이미 있음: " + $m.name) Green; continue }
    Say ("    다운로드: " + $m.name) Gray
    New-Item -ItemType Directory -Force -Path (Split-Path $m.path) | Out-Null
    & curl.exe -L -o $m.path $m.url
    if (-not (Test-Path $m.path)) { Say ("[!] 다운로드 실패: " + $m.name) Red }
}

# ---- 검증 ----
Say ""
Say "=== 설치 검증 ===" Cyan
& $VPY -c "import torch; print('  torch', torch.__version__, '| GPU:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'CPU만 사용가능(매우 느림)')"
Say ""
Say "설치 완료! 사용법:" Green
Say "  - [대사_효과음_분리.bat] 에 영상/오디오 드래그 & 드롭" Green
Say "  - [목소리추출_보컬.bat]   에 영상/오디오 드래그 & 드롭" Green
Say "  - [WebUI_실행.bat]        그래픽 화면으로 사용" Green
Say ""
Read-Host "엔터를 누르면 종료"
