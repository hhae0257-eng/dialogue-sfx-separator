# 🎬 dialogue-sfx-separator

영상·오디오에서 **대사 / 효과음 / 음악 / 사람 목소리**를 분리하는 윈도우용 도구입니다.
NVIDIA GPU(RTX 30/40/50)에서 동작하며, **`시작하기.bat` 하나만 더블클릭**하면 설치부터 사용까지 안내됩니다.

> 이 저장소는 [SUC-DriverOld/MSST-WebUI](https://github.com/SUC-DriverOld/MSST-WebUI) (AGPL-3.0)를 기반으로,
> **한국어 사용자를 위한 자동 설치기 + 간편 런처**를 추가한 배포판입니다. (자세한 출처는 아래 [라이선스·출처](#라이선스출처) 참고)

---

## ⚡ 빠른 시작

1. 이 저장소를 내려받기 (초록색 **Code → Download ZIP**, 또는 `git clone`)
2. 압축을 풀고 **`시작하기.bat`** 더블클릭
3. 처음이면 자동 설치가 진행됩니다 (약 4GB 다운로드, 10~20분, 1회만)
4. 설치 후엔 메뉴가 떠서 번호만 고르면 됩니다

```
[1] 대사 / 음악 / 효과음 으로 나누기
[2] 사람 목소리만 추출 (외침·노래 등 포함)
[3] 화면(브라우저)으로 직접 다루기
[4] 사용 설명 보기
```

번호를 고르면 파일 선택창이 뜨고, 결과는 **원본 파일과 같은 폴더**에
`_대사` / `_효과음` / `_음악` / `_목소리` 이름으로 저장됩니다.

---

## 💻 요구 사항

- Windows 10/11 (64bit)
- **NVIDIA 그래픽카드** (RTX 30/40/50 시리즈 권장)
- 인터넷 (설치 시 PyTorch·모델 약 4GB 다운로드)
- Python 3.10 — 없으면 설치 과정에서 **자동으로 깔립니다** (별도 준비 불필요)

---

## 🧩 사용하는 모델

| 작업 | 모델 | 출력 |
|---|---|---|
| 대사/음악/효과음 분리 | **Bandit Plus (DnR)** | speech / music / effects |
| 사람 목소리 추출 | **BS-Roformer (SDR 12.98)** | vocals / other |

모델 가중치는 저장소에 포함하지 않으며, 설치 시 자동으로 내려받습니다.

---

## ❓ 자주 묻는 질문

- **대사 분리했는데 목소리가 안 나와요** → 깨끗한 대사가 아니라 외침/노래/처리된 음성이면 `[2] 목소리 추출`을 쓰세요.
- **배경음악도 분리되나요?** → 네. `[1]`의 `music` 트랙이 배경음악입니다.
- **너무 느려요** → NVIDIA GPU가 인식돼야 빠릅니다. 설치 마지막에 `GPU: (카드이름)`이 떠야 정상입니다.

---

## 📄 라이선스·출처

본 프로젝트는 아래 오픈소스에 기반하며, 해당 라이선스를 준수합니다.

- **[MSST-WebUI](https://github.com/SUC-DriverOld/MSST-WebUI)** — © SUC-DriverOld 외, **AGPL-3.0**
- **[Music-Source-Separation-Training](https://github.com/ZFTurbo/Music-Source-Separation-Training)** — © ZFTurbo
- **Bandit** — Cinematic Audio Source Separation (kwatcharasupat 외)
- **BS-Roformer** — 보컬 분리 모델

본 저장소는 위 코드를 포함하며 **AGPL-3.0**으로 배포됩니다 (`LICENSE` 파일 참고).
**비상업적 용도**로만 사용하세요. 재판매를 금지합니다.

### 변경 사항 (2026-06 추가분)
- 한국어 사용자용 단일 진입점 `시작하기.bat` (자동 설치 분기 + 파일 선택 메뉴)
- `install.ps1` — PyTorch(cu128, RTX 50 시리즈 지원)·의존성·모델 자동 설치 (Python 3.10 자동 설치 포함)
- 드래그&드롭 런처: `대사_효과음_분리.bat`, `목소리추출_보컬.bat`
- 배포 패키지 생성기 `make_package.ps1`
