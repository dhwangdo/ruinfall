# Godot 코드 안내

현행 RUINFALL은 Godot 4와 GDScript로 구현한다. 시작 장면은 godot/scenes/main.tscn이며, main.gd가 런 상태와 지도·전투·서비스 화면을 연결한다. 웹과 Windows 빌드는 같은 프로젝트와 게임 코드를 사용한다.

## 주요 위치

- godot/scenes/: 시작 장면과 UI 장면
- godot/scripts/: 규칙, 데이터, 입력, 레이아웃, 애니메이션 및 화면 표현
- godot/assets/: 카드·적·지도 그림, 글꼴, 데이터
- godot/shaders/: 카드·지도 등의 셰이더
- godot/tests/: 규칙과 입력을 확인하는 독립 probe
- godot/tools/: 데이터 및 생성 도구
- godot/export_presets.cfg: Web·Windows 내보내기
- .github/workflows/deploy-pages.yml: Web 빌드와 Pages 배포

게임 화면의 빌드 정보는 game_build_info.gd와 generate_build_info.gd에서 다룬다. 내보내기 직전에는 빌드 커밋과 시각 정보를 생성하고, 화면 왼쪽 위에 표시한다.

## 지도 흐름

map_rules.gd는 지도 상태와 생성·이동 규칙의 중심이다. map_generation_rules.gd가 지역 배치의 입력을 만들고, run_map_generation_job.gd가 생성 작업을 나누어 처리한다. map_travel.gd와 자동 탐사 관련 스크립트는 이동을 맡는다. map_view.gd, map_tile_appearance.gd, map_minimap.gd가 지도와 미니맵을 표시한다. 검색은 map_search_rules.gd, map_search_panel.gd와 검색 타일 스크립트가 담당한다.

웹에서는 map_generation_budget.gd가 지역 생성 내부의 탐색·통로·적 분할·장소 배치 반복문에 약 3ms의 작업 예산을 적용하고 다음 프레임에 이어서 실행한다. 덱도 하나씩 예산을 확인하며 생성한다. 완성된 지역만 공유 지도에 합치고, 취소되거나 재시작된 작업의 결과는 버린다. 일반 Windows 생성은 기존 별도 스레드 경로를 사용한다. 생성 함수의 budget 인수가 null이면 기존 동기 호출처럼 끝까지 계산하며 같은 시드 결과를 유지한다. 콘솔의 [Map generation]은 단계별 작업 시간과 최대 연속 구간을, [Map publish]는 합치기·물건 배치·저장 시간을 표시한다. 예산은 체크 지점 사이의 단일 계산이나 운영체제 지연까지 강제로 중단하는 제한은 아니다.

map_cooperative_generation_probe.gd는 동기/분할 생성의 지형·적·물건 일치와 취소/재시작을 검사한다. map_tile_boundary_probe.gd는 여덟 지역의 타일 아틀라스 여백과 여러 배율·카메라 위치에서 인접 타일 경계를 검사한다. 상세한 웹 측정 및 타일 표시 점검 범위는 [지도 성능·타일 점검](MAP_RENDERING_AUDIT.md)에 기록한다.

특수 지형 상호작용은 special_terrain_controller.gd를 거친다. 시간의 방은 분리된 지도와 바닥 보상 상태를 저장해 오버월드 왕복 뒤 복원한다. 디버그 시야·금고 발견 기록·미리보기 데이터는 map_rules.gd 및 map_vault_preview_data.gd에서 확인한다.

최근 지도 표시 경로는 타일을 매 프레임 전부 다시 만드는 방식에 의존하지 않는다. 지역 지형을 텍스처로 묶고 미니맵도 이미지 텍스처를 사용해 확대·축소와 이동 표시를 줄인다. 렌더링 변경은 map_view.gd, map_minimap.gd 및 관련 타일 그림 스크립트를 따라간다.

## 전투 흐름

battle_setup.gd가 전투 상태를 만들고, battle_rules.gd가 카드 사용과 적 턴을 처리한다. battle_status_rules.gd는 디버프·마법 저항, battle_dice_rules.gd는 주사위, battle_play_queue.gd와 battle_play_queue_view.gd는 사용 예약과 표시를 관리한다. battle_turn_presentation.gd와 나머지 battle_*_presentation/view/layout 스크립트는 규칙 결과를 화면에 연출한다.

카드 정의와 표현은 card_catalog.gd, card_description_formatter.gd, card_keywords.gd, card_preview.gd, compact_card_view.gd 등에 나뉘어 있다. 적 정의는 enemy_catalog.gd, 지도 타일 그림은 enemy_tile_art.gd, 전투 적 표현은 battle_enemy_view.gd 및 battle_enemy_portrait.gd에서 찾는다.

## 덱, 저장, 설정

deck_editions.gd가 에디션 이름·등급·설명을 관리한다. card_catalog.gd가 카드 풀과 덱 생성을 담당하고, deck_generation_model.gd와 assets/data/deck_maxent.json이 지역별 덱 분포를 정의한다. 덱 편집과 획득·이동은 deck_editor_rules.gd, deck_storage_service.gd, deck_editor_view.gd에서 확인한다.

진행 저장과 복원은 run_save.gd 및 main.gd가 연결한다. 특수 지형, 바닥 카드·덱, 지도 위치 등 진행 상태를 바꾸는 기능은 저장·복원 경로도 함께 확인한다. 설정과 화면 테마는 main.gd 및 관련 설정·테마 스크립트를 기준으로 한다.

## 화면·자산

지도 상단 HUD는 클래식 테마로 고정되어 있으며 MapHudStyle.DEFAULT_THEME이 기준이다. 설정 화면에서는 테마를 바꿀 수 없다. 게임의 카드와 툴팁 글꼴 설정은 카드·툴팁 타입페이스 스크립트에서, 키워드 색상은 keyword_colors.gd에서 관리한다. 프로젝트의 기본 글꼴은 MSDF 렌더링을 사용하며 시작·화면 전환 시 글리프를 미리 준비하는 경로가 있다.

지도 벽과 낭떠러지 그림은 절차 생성 자산을 사용한다. 지역 지형 타일은 패딩된 아틀라스로 묶어 렌더링하며 픽셀 기반 적 그림과 절차 타일의 필터링 경로는 구분되어 있다. DCSS 자산의 출처와 라이선스는 각 PROVENANCE.md 및 SOURCE_LICENSE.md에 기록한다.

## 확인 방법과 주의

godot/tests/에는 독립 실행 probe가 있다. probe 파일 수나 과거 일괄 실행 결과를 현재 전체 통과 여부로 간주하지 않는다. 관련 코드와 해당 probe의 기대값을 먼저 대조하고 작업별 실행 결과를 기록한다. 이 문서는 전체 probe의 통과를 보증하지 않는다.

코드 심볼이나 동작이 설명과 다르면 GDScript를 기준으로 문서를 수정한다. 정확한 카드·적 효과와 생성 규칙은 각 데이터·규칙 스크립트를 직접 확인한다. 과거 React/Electron 구현은 현재 구조가 아니며 legacy-web-archive Git 태그에 보존되어 있다.

실행과 내보내기는 godot/README.md를 따른다. Godot 4.7.2 이상에서 godot/project.godot을 열거나 저장소 루트의 godot/Run RUINFALL.cmd를 실행한다.
