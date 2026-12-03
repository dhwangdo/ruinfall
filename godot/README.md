# Godot 프로젝트 사용

RUINFALL의 현행 게임 프로젝트다. 웹·Android·Windows 빌드를 이 프로젝트에서 만든다. 게임 규칙은 저장소 루트의 [현행 게임 규칙](../docs/GAME_DESIGN.md), 개발 상태는 [인수인계](../docs/HANDOFF.md)를 따른다.

## 실행

- 배포에 쓰는 Godot 4.7.2에서 [프로젝트](project.godot)를 연다.
- Windows에서는 저장소 루트에서 `godot/Run RUINFALL.cmd`를 실행할 수 있다. 이 스크립트는 `work/godot-tools/4.7.2/`의 Godot, `PATH`의 `godot.exe`, 기존 `godot/build/RUINFALL.exe` 순으로 실행 파일을 찾는다. 소스를 바꾼 뒤에는 실행 중인 게임을 다시 시작한다. 기존 EXE에 소스 변경을 반영하려면 다시 내보낸다.
- 실행 스크립트의 로그는 `%TEMP%/RUINFALL-Godot.log`에 기록된다. 탐험 진행은 `user://run_state.save`, 게임 설정은 `user://settings.cfg`에 저장한다.

## Windows 내보내기

1. Godot 4.7.2와 같은 버전의 Windows export templates를 설치한다.
2. 저장소 루트에서 `godot/Export Windows.cmd`를 실행한다.
3. 스크립트가 현재 Git 커밋의 빌드 정보를 생성한 뒤 `godot/build/RUINFALL.exe`를 내보낸다. Windows판은 x64이며 게임 데이터를 EXE에 포함한다.

설정은 [`export_presets.cfg`](export_presets.cfg)의 `Windows Desktop` 프리셋에 있다.

## Android 내보내기

- Godot 4.7.2 내보내기 템플릿, Android SDK와 JDK 17을 준비하고, 편집기 설정에서 SDK와 JDK 경로를 지정한다. [Godot Android 내보내기 문서](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)
- `Android` 프리셋에서 디버그 내보내기를 사용하면 `godot/build/android/RUINFALL.apk`에 ARM64용 설치 APK를 만들 수 있다.

## 웹 내보내기 및 자동 배포

- Godot 4.7.2 export templates와 Compatibility 렌더러를 사용한다. Web은 단일 스레드로 설정되어 있다.
- Web 프리셋의 기본 산출물은 `godot/build/web/index.html`이다. Pages 자동화는 빌드 결과를 저장소 루트의 `out/`에 만든다.
- `main`에 push하거나 `main`을 선택해 수동 실행하면 같은 커밋에서 웹판, Windows x64 EXE, Android ARM64 APK를 빌드한다. 웹 배포와 두 설치 빌드가 성공하고 해당 커밋이 여전히 `main`의 최신 커밋이면 `build-<커밋 SHA 앞 12자리>` 태그의 릴리스에 `RUINFALL.apk`와 `RUINFALL.exe`를 올린다. [배포 작업 흐름](../.github/workflows/deploy-pages.yml) · [GitHub Pages](https://dhwangdo.github.io/ruinfall/) · [최신 GitHub 릴리스](https://github.com/dhwangdo/ruinfall/releases/latest)
- 배포용 APK의 패키지명은 `io.github.dhwangdo.ruinfall`이며, 워크플로에서 서명 인증서를 검사한다. Android 버전 코드는 `1000 + GITHUB_RUN_NUMBER`이므로 같은 실행을 재실행하면 그대로다. 서명키와 암호는 GitHub Actions 비밀값 `RUINFALL_ANDROID_KEYSTORE_BASE64`와 `RUINFALL_ANDROID_KEYSTORE_PASSWORD`로 관리한다.

## 자주 쓰는 위치

- 시작 장면: `scenes/main.tscn`
- 런타임 코드: `scripts/`
- 포함 자산과 폰트: `assets/`
- 셰이더: `shaders/`
- Godot 검사 probe: `tests/`
- `export_presets.cfg`에서 `Web`·`Windows Desktop`·`Android` 프리셋을 관리한다.

모바일 웹 텍스트 입력은 Web preset의 `html/experimental_virtual_keyboard=true`를 사용한다. 디버그 지역·생성 개수 입력은 숫자 키패드를 요청하며, 입력 도중 값을 강제로 정수화하지 않고 생성 시 검증한다.
