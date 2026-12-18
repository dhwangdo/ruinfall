# 저장소 작업 지침

현재 게임의 구현은 `godot/`의 Godot 4 프로젝트다. 공개 웹판, Android APK, Windows EXE는 모두 이 프로젝트에서 내보낸다. 이전 React/Electron 구현과 포팅 기록은 `legacy-web-archive` Git 태그에 보존되어 있다.

## 읽을 문서

작업을 시작할 때 다음을 순서대로 확인한다.

1. `docs/HANDOFF.md`
2. `docs/GAME_DESIGN.md`
3. `docs/CODE_GUIDE.md`
4. `godot/README.md` (실행·내보내기 작업일 때)
5. `work/LOCAL.md`가 있으면 해당 작업에 필요한 로컬 자료를 확인한다. 비공개 자료는 Git이나 배포물에 포함하지 않는다.

## 작업 원칙

- 런타임 코드·규칙·화면은 `godot/scripts/`, `godot/scenes/`, `godot/assets/`에서 수정한다.
- 문서와 현재 Godot 동작이 다르면 Godot 코드를 기준으로 문서를 갱신한다. 구현되지 않은 기능을 완료된 것처럼 쓰지 않는다.
- 사용자가 요청한 범위만 바꾸고 기존 작업 트리의 변경을 보존한다.
- 사용자가 명시적으로 요청한 툴팁만 추가한다. 특수지형의 사용법이나 실패 이유를 알려주는 문구, 가격 배지, 확인창도 사용자 요청에 따라 추가한다. 지형의 작동 방식은 플레이어가 직접 발견하는 것을 기본으로 한다.
- 카드 설명에는 기본 효과만 적는다. 중첩 여부와 세부 판정은 사용자가 명시적으로 요청할 때만 표기한다.
- 이벤트 카드 추가 시 [이벤트 카드 그림과 배색](docs/CODE_GUIDE.md#이벤트-카드-그림과-배색)의 신의 심장 예시를 따른다. 큰 카드에는 단색 정물 소묘를 쓰고 간소화 카드에는 별도 그림이나 아이콘을 넣지 않는다.
- 카드나 둥근 UI를 추가·수정할 때는 [둥근 모서리 그리기와 검사](docs/CODE_GUIDE.md#둥근-모서리-그리기와-검사)를 따른다. 배경·그림·강조선이 테두리의 곡선을 따르도록 하고, 그래픽 모드에서 `rounded_ui_probe.gd`를 실행한 뒤 변경한 화면의 네 모서리를 확인한다.
- 전투·지도·저장 규칙 변경은 영향에 맞춰 Godot 스크립트 검사와 관련 probe를 수행한다. 작은 UI 조정은 변경 부위와 diff를 확인한다.
- 저장 진행은 Godot `user://`에 보관한다. 저장 형식을 바꾸면 `godot/scripts/`의 저장·복원 코드를 함께 살펴본다.
- 밸런스 변경으로 기존 세이브의 값을 변환하는 코드는 사용자가 요청하거나 저장 호환성에 필요한 경우에만 추가한다.

## 실행 및 배포

- Godot 프로젝트 경로: `godot/`
- 실행: 저장소 루트에서 `godot/Run RUINFALL.cmd` 실행 또는 Godot 4.7.2 편집기에서 `godot/project.godot` 열기
- Windows 내보내기: `godot/Export Windows.cmd`
- 공개 주소: https://dhwangdo.github.io/ruinfall/
- `main` push는 `.github/workflows/deploy-pages.yml`을 실행한다. 웹판은 GitHub Pages에 배포하고 Android APK와 Windows EXE는 GitHub Releases에 올린다. [Godot 실행·내보내기 안내](godot/README.md)
- 커밋과 push는 사용자가 명시적으로 요청했을 때만 한다.
