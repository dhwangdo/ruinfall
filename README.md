# RUINFALL

RUINFALL은 덱을 구성해 지도를 탐험하고, 적과 솔리테어 방식의 전투를 벌이는 게임입니다. 웹·Android·Windows 버전은 같은 Godot 프로젝트에서 내보냅니다.

## 시작하기

- [웹에서 바로 플레이](https://dhwangdo.github.io/ruinfall/)
- [Android APK 다운로드](https://github.com/dhwangdo/ruinfall/releases/latest/download/RUINFALL.apk) (ARM64)
- [Windows EXE 다운로드](https://github.com/dhwangdo/ruinfall/releases/latest/download/RUINFALL.exe) (x64)

## 개발 환경

- 배포에 쓰는 Godot 4.7.2에서 [프로젝트](godot/project.godot)를 엽니다.
- Windows에서는 `godot/Run RUINFALL.cmd`로 실행하고, `godot/Export Windows.cmd`로 실행 파일을 내보낼 수 있습니다.
- 필요한 도구와 플랫폼별 절차는 [Godot 실행·내보내기 안내](godot/README.md)를 참고하세요.

## 저장소 안내

- `godot/`에는 현행 게임 코드, 장면, 자산, 웹·Android·Windows 내보내기 설정이 있습니다.
- [게임 규칙](docs/GAME_DESIGN.md)
- [Godot 코드 안내](docs/CODE_GUIDE.md)
- [개발 인수인계](docs/HANDOFF.md)

이전 React/Electron 웹 구현과 포팅 문서는 Git 히스토리(`legacy-web-archive` 태그)에 보존되어 있으며 현재 작업 트리에서는 분리했습니다.

## 자동 배포

`main`에 push하면 Godot 4.7.2로 같은 커밋의 세 버전을 빌드합니다. 웹판은 GitHub Pages에 배포합니다. 웹 배포와 두 설치 빌드가 성공하면 APK와 EXE를 출시합니다. [배포 작업 흐름](.github/workflows/deploy-pages.yml) · [GitHub Releases](https://github.com/dhwangdo/ruinfall/releases)
