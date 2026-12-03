# Godot 프로젝트 사용

RUINFALL의 현행 게임 프로젝트다. 웹·Android·Windows 빌드를 이 프로젝트에서 만든다. 게임 규칙은 저장소 루트의 [현행 게임 규칙](../docs/GAME_DESIGN.md), 개발 상태는 [인수인계](../docs/HANDOFF.md)를 따른다.

## 실행

- Godot 4.7.2 이상에서 `project.godot`을 연다.
- 저장소 루트에서 `godot/Run RUINFALL.cmd`를 실행해도 된다. Godot 편집기가 실행 중인 코드를 자동 갱신하지 않으므로, 소스 변경 뒤에는 게임을 다시 시작한다.

## Windows 내보내기

1. Godot 4.7.2와 같은 버전의 Windows export templates를 설치한다.
2. 저장소 루트에서 `godot/Export Windows.cmd`를 실행한다.
3. 실행 파일은 `godot/build/RUINFALL.exe`에 생성된다.

설정은 [`export_presets.cfg`](export_presets.cfg)의 `Windows Desktop` 프리셋에 있다.

## Android 내보내기

- [Godot Android 내보내기 문서](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_android.html)에 따라 Godot 4.7.2 템플릿과 Android SDK를 설치하고, 편집기 설정에서 SDK와 JDK 경로를 지정한다.
- `Android` 프리셋에서 디버그 내보내기를 사용하면 `godot/build/android/RUINFALL.apk`에 ARM64용 설치 APK를 만들 수 있다.

## 웹 내보내기 및 자동 배포

- Godot 4.7.2 export templates와 Compatibility 렌더러를 사용한다. Web은 단일 스레드로 설정되어 있다.
- Web 프리셋의 기본 산출물은 `godot/build/web/index.html`이다. Pages 자동화는 빌드 결과를 저장소 루트의 `out/`에 만든다.
- `main`에 push하면 [배포 작업 흐름](../.github/workflows/deploy-pages.yml)이 같은 커밋에서 웹판, Windows x64 EXE, Android ARM64 APK를 빌드한다. 웹판은 [GitHub Pages](https://dhwangdo.github.io/ruinfall/)에 배포하고 설치 파일은 [GitHub Releases](https://github.com/dhwangdo/ruinfall/releases/latest)에 올린다.
- APK 자동 배포는 `io.github.dhwangdo.ruinfall`과 기존 설치의 서명을 유지하고 Android 버전 코드를 올린다. 서명키와 암호는 저장소의 GitHub Actions 비밀값 `RUINFALL_ANDROID_KEYSTORE_BASE64`, `RUINFALL_ANDROID_KEYSTORE_PASSWORD`로 관리한다.

## 자주 쓰는 위치

- 시작 장면: `scenes/main.tscn`
- 런타임 코드: `scripts/`
- 포함 자산과 폰트: `assets/`
- 셰이더: `shaders/`
- Godot 검사 probe: `tests/`
- `export_presets.cfg`에서 `Web`·`Windows Desktop`·`Android` 프리셋을 관리한다.

모바일 웹 텍스트 입력은 Web preset의 `html/experimental_virtual_keyboard=true`를 사용한다. 디버그 지역·생성 개수 입력은 숫자 키패드를 요청하며, 입력 도중 값을 강제로 정수화하지 않고 생성 시 검증한다.
