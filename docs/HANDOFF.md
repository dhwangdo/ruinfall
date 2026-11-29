# RUINFALL 개발 인수인계

마지막 문서 대조: 2026-11-29
대조 기준: main HEAD 530e448와 현재 작업 트리 변경

## 현재 기준

- 유일한 현행 게임 구현은 godot/의 Godot 4 프로젝트다.
- 웹판과 Windows판은 같은 프로젝트에서 내보낸다.
- 이전 React/Electron 코드와 포팅 기록은 legacy-web-archive Git 태그에 보존되어 있으며 현재 작업 트리에는 없다.
- 현행 규칙과 코드 구조는 [게임 규칙](GAME_DESIGN.md) 및 [코드 안내](CODE_GUIDE.md)에 Godot 코드 기준으로 정리되어 있다.
- godot/tests/*_probe.gd에는 독립 검사용 스크립트가 있다. 예전 일괄 실행 결과나 probe 수를 현재 통과 상태로 간주하지 않는다.

## 최근 코드 영역

- 지도 생성·표시는 병목 가중치, 시간의 방, 절차 타일 아트, 지역 타일 아틀라스 및 이미지 텍스처 미니맵을 포함한다.
- 웹 지도 생성은 반복문 내부에서 약 3ms 예산으로 중단·재개하며, 완성된 지역만 공유 지도에 적용한다. [웹 생성·타일 점검](MAP_RENDERING_AUDIT.md)에 측정과 검사 범위를 기록한다.
- 전투 카드 풀에는 주사위 카드 계열과 관련 에디션이 추가되어 있다.
- 지도 상단 HUD는 클래식 테마로 고정되어 있고 설정에서 선택할 수 없다.
- MSDF 글리프 준비 경로는 게임 시작과 화면 전환에 연결되어 있다.
- 정확한 현재 동작은 docs/GAME_DESIGN.md와 docs/CODE_GUIDE.md가 안내하는 Godot 스크립트에서 확인한다.

## 실행·배포

- 프로젝트: godot/project.godot
- Windows 실행: godot/Run RUINFALL.cmd
- Windows 내보내기: godot/Export Windows.cmd
- 공개 웹판: https://dhwangdo.github.io/ruinfall/
- main에 push하면 .github/workflows/deploy-pages.yml이 Godot Web 빌드와 Pages 배포를 수행한다.

## 작업 원칙

- 규칙·입력·화면 코드는 godot/scripts/, 장면은 godot/scenes/, 자산은 godot/assets/에서 확인한다.
- 설명과 구현이 다르면 Godot 코드를 기준으로 문서를 고친다. 별도 요청이 없다면 코드는 변경하지 않는다.
- 기존 작업 트리의 변경을 보존한다.
- 사용자가 명시적으로 요청하지 않으면 커밋하거나 push하지 않는다.

## 문서

- [게임 규칙](GAME_DESIGN.md)
- [코드 안내](CODE_GUIDE.md)
- [Godot 실행 안내](../godot/README.md)
