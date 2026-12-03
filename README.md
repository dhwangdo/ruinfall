# RUINFALL

RUINFALL은 덱을 구성해 지도를 탐험하고, 적과 솔리테어 방식의 전투를 벌이는 게임입니다. 웹·Android·Windows 버전은 같은 Godot 프로젝트에서 내보냅니다.

## 시작하기

- [웹에서 바로 플레이](https://dhwangdo.github.io/ruinfall/)
- [Android APK 다운로드](https://github.com/dhwangdo/ruinfall/releases/latest/download/RUINFALL.apk) (ARM64)
- [Windows EXE 다운로드](https://github.com/dhwangdo/ruinfall/releases/latest/download/RUINFALL.exe) (x64)

## 개발 환경

- Godot 4.7.2 이상에서 `godot/project.godot`을 엽니다.
- Windows에서는 저장소 루트의 `godot/Run RUINFALL.cmd`로 실행할 수 있습니다.
- Windows 실행 파일은 `godot/Export Windows.cmd`로 내보냅니다. Godot와 같은 버전의 Windows 내보내기 템플릿이 필요합니다.

## 저장소 안내

- `godot/`에는 현행 게임 코드, 장면, 자산, 웹·Android·Windows 내보내기 설정이 있습니다.
- `docs/GAME_DESIGN.md`: 현행 게임 규칙
- `docs/CODE_GUIDE.md`: Godot 코드 구조 안내
- `docs/HANDOFF.md`: 현재 개발 상태와 작업 시 참고사항

이전 React/Electron 웹 구현과 포팅 문서는 Git 히스토리(`legacy-web-archive` 태그)에 보존되어 있으며 현재 작업 트리에서는 분리했습니다.

## 자동 배포

`main`에 push하면 [배포 작업 흐름](.github/workflows/deploy-pages.yml)이 Godot 4.7.2로 같은 커밋의 세 버전을 빌드합니다. 웹판은 GitHub Pages에 배포하고, APK와 EXE는 [GitHub Releases](https://github.com/dhwangdo/ruinfall/releases)에 첨부합니다. 커밋과 push는 별도 요청이 있을 때만 합니다.
