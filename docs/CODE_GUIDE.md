# Godot 코드 안내

현행 RUINFALL은 Godot 4와 GDScript로 구현한다. 시작 장면은 godot/scenes/main.tscn이며, main.gd가 런 상태와 지도·전투·서비스 화면을 연결한다. 웹·Android·Windows 빌드는 같은 프로젝트와 게임 코드를 사용한다.

## 주요 위치

- godot/scenes/: 시작 장면과 UI 장면
- godot/scripts/: 규칙, 데이터, 입력, 레이아웃, 애니메이션 및 화면 표현
- godot/assets/: 카드·적·지도 그림, 글꼴, 데이터
- godot/shaders/: 카드·지도 등의 셰이더
- godot/tests/: 규칙과 입력을 확인하는 독립 probe
- godot/tools/: 데이터 및 생성 도구
- godot/export_presets.cfg: Web·Windows·Android 내보내기
- .github/workflows/deploy-pages.yml은 웹판을 Pages에 배포하고 APK·EXE를 GitHub Releases에 첨부한다.

`generate_build_info.gd`는 배포 워크플로와 Windows 내보내기 스크립트에서 `build_info.json`을 만든다. `GameBuildInfo` 오토로드(`game_build_info.gd`)는 이 정보에서 커밋 해시와 커밋 시각을 읽어 화면 왼쪽 아래에 한국 시간으로 표시한다. `main.gd`는 전투와 보상 화면에서 표시를 숨긴다. 편집기 환경에서는 JSON이 없으면 로컬 Git에서 같은 정보를 읽는다.

## 지도 흐름

map_rules.gd는 지도 상태와 생성·이동 규칙의 중심이다. map_generation_rules.gd가 지역 배치를 만들고 run_map_generation_job.gd가 생성 작업을 나누어 처리한다. 새 탐험에서는 `main.gd`가 1지역을 먼저 생성하고 2~7지역을 백그라운드에 넘긴다. map_travel.gd와 자동 탐사 관련 스크립트는 이동을 맡고 map_view.gd와 map_tile_appearance.gd가 지도를 표시한다. 지도 검색·미니맵의 복원 기준은 [레거시 정리 기록](LEGACY_REMOVAL.md)을 따른다.

1~7지역의 포탈 방은 바닥 생성 전에 지역 맨 아래에 벽 테두리까지 예약한다. `map_rules.gd`는 방 위치를 `region_exit_rooms`에 기록한다. 입구는 한 칸이며 포탈은 방 중앙에 놓는다. 길잡이는 실내와 한 칸 두께의 둘레 벽을 `seen`에 추가한다. 저장 복원은 이전 방의 포탈·보상을 옮기고 옛 보스 배치를 정리한다.

`region_exit_rules.gd`는 지역별 진행과 개방 상태를 기록한다. `main.gd`는 전투 시작 체크포인트 직전에 문을 닫고 승리 저장 직전에 진행 타일을 갱신한다. 3승마다 포탈 바로 위 칸에 일반 바닥 아이템으로 희귀 카드 한 장을 추가한다. `map_tile_appearance.gd`는 포탈의 회색 버전과 포탈·게이트·전투 승리 결과창이 공유하는 승리 문양을 그린다. 포탈 바로 아래 가로 세 칸은 자유 편집 구역 바닥 텍스처를 재사용하고 그 위에 승리 문양을 표시한다. 게이트 툴팁은 적 그림 옆에 필요한 수만큼 문양을 배치한다. 네이티브 터치의 길게 누르기는 지도와 카드의 기존 미리보기를 호출하고 드래그·멀티터치가 시작되면 취소된다. 승리 결과창은 검은 배경 위에 금색 문양과 느낌표를 나란히 표시한다. `region_exit_probe.gd`는 전투 시작, 도주, 저장 왕복, 보상 수령과 마지막 조우 뒤 개방을 검사한다.

포탈로 이동하는 마름모 관문은 `gateway_centers`에 중심을 기록한다. 중앙 3×3의 편집 판정과 바닥·자물쇠 표시는 `safe_area_bounds`를 공유한다. 관문과 연결된 8칸 폭의 낭떠러지는 일반 지도 시야와 렌더링을 쓴다. `gateway_tile_regions`는 관문과 연결된 낭떠러지를 찾아 지도 표시 범위를 나눈다.

2×2 지형에서 벽 두 칸과 바닥 두 칸이 각각 대각선으로 맞닿으면 벽 한 칸을 바닥으로 연다. 보정된 바닥을 기준으로 적과 게이트를 배치한다. 낭떠러지를 추가한 뒤 생기는 대각선 벽은 한 칸을 낭떠러지로 바꿔 해소한다.

웹에서는 map_generation_budget.gd가 지역 생성 내부의 탐색·통로·적 분할·장소 배치 반복문에 약 3ms의 작업 예산을 적용하고 다음 프레임에 이어서 실행한다. 덱도 하나씩 예산을 확인하며 생성한다. 완성된 지역만 공유 지도에 합치고, 취소되거나 재시작된 작업의 결과는 버린다. 일반 Windows 생성은 기존 별도 스레드 경로를 사용한다. 생성 함수의 budget 인수가 null이면 기존 동기 호출처럼 끝까지 계산하며 같은 시드 결과를 유지한다. 콘솔의 [Map generation]은 단계별 작업 시간과 최대 연속 구간을, [Map publish]는 합치기·물건 배치·저장 시간을 표시한다. 예산은 체크 지점 사이의 단일 계산이나 운영체제 지연까지 강제로 중단하는 제한은 아니다.

map_cooperative_generation_probe.gd는 동기/분할 생성의 지형·적·물건 일치와 취소/재시작을 검사한다. map_tile_boundary_probe.gd는 여덟 지역의 타일 아틀라스 여백과 여러 배율·카메라 위치에서 인접 타일 경계를 검사한다. 상세한 웹 측정 및 타일 표시 점검 범위는 [지도 성능·타일 점검](MAP_RENDERING_AUDIT.md)에 기록한다.

시간의 방은 special_terrain_controller.gd에서 무료로 입장하고 첫 입장에만 미래 덱을 생성한다. 분리된 지도와 바닥 보상은 왕복 뒤 복원한다. 25택 1의 방은 map_rules.gd에서 단일 입구가 있는 별실로 조각한다. card_catalog.gd는 기초·특별·희귀를 합친 풀에서 균등 추첨하고, deck_storage_service.gd는 기존 선택 그룹 규칙으로 카드 한 장을 줍는 즉시 같은 방의 나머지를 없앤다. rare_setpieces_probe.gd는 두 지형의 배치, 카드 획득, 관문 개방 및 저장 왕복을 검사한다.

map_rules.gd의 reveal_visible은 실제 시야를 directly_seen에 누적하며 원격 공개 seen과 구분한다. map_deck_preview_data.gd는 이 기록으로 덱 내용을 제한한다. 일반 지역의 배치 태그는 floorDeckSpawn, 바닥 덱 생성은 floor_deck_generation.gd, 미리보기 창은 map_deck_preview.gd다. 옛 deckVault 키를 읽거나 금고를 배치하는 경로는 제거했다.

`map_rules.gd`의 적 배치는 배치로 영향을 받은 연결 구역만 다시 분할한다. `map_view.gd`는 지역 지형을 패딩한 텍스처 아틀라스로 묶고, 안개 마스크를 화면 주변 범위에서 계산해 작은 카메라 이동에 재사용한다. 지도 핑은 별도 오버레이를 갱신한다. `map_render_performance_probe.gd`는 안개 캐시, 지도 전환, 핀치 확대와 오버레이 갱신을 검사한다.

`run_economy.gd`에서 골드의 생성, 수집, 표시와 지형 비용을 일시 중지한다. 저장에 있던 보유량과 바닥 금화는 그대로 보관한다. 이전 규칙으로 저장된 닫힌 게이트의 골드 선택지는 다른 종류로 대체한다. `nonmodal_terrain_rules.gd`는 사용 성공 후 변환기나 땜장이가 파괴되면 지형과 재료 칸을 비우고 결과 카드를 바닥에 둔다.

## 전투 흐름

battle_setup.gd가 전투 상태를 만들고, battle_rules.gd가 카드 사용과 적 턴을 처리한다. battle_status_rules.gd는 디버프·마법 저항, battle_dice_rules.gd는 주사위, battle_play_queue.gd와 battle_play_queue_view.gd는 사용 예약과 표시를 관리한다. battle_turn_presentation.gd와 나머지 battle_*_presentation/view/layout 스크립트는 규칙 결과를 화면에 연출한다.

`battle_card_preview.gd`와 `card_description_formatter.gd`는 전투 상태를 읽어 카드 설명과 대상별 공격 미리보기를 만든다. `stale_attack_preview_probe.gd`는 같은 카드의 미리보기가 상태 변경 뒤에도 현재 값을 읽는지 확인한다. 거인 에디션은 `battle_rules.gd`에서 실제 카드 비용을 지불한 뒤 에너지를 반환하고, `battle_status_rules.gd`의 `begin_turn`에서 사용 여부를 초기화한다. `battle_editions_rework_probe.gd`는 비용 할인, 턴당 한 번 발동과 다음 턴 초기화를 검사한다.

카드 정의와 표현은 card_catalog.gd, card_description_formatter.gd, card_keywords.gd, card_preview.gd, compact_card_view.gd 등에 나뉘어 있다. 적 정의는 enemy_catalog.gd, 지도 타일 그림은 enemy_tile_art.gd, 전투 적 표현은 battle_enemy_view.gd 및 battle_enemy_portrait.gd에서 찾는다.

카드 설명에는 `{rule}룰`처럼 키워드 표시를 직접 붙인다. card_keywords.gd가 표시의 ID와 바로 뒤의 글자를 확인하며, 최종 설명의 같은 표시에서 굵은 글씨와 키워드 툴팁이 만들어진다. 표시가 없는 단어는 일반 문장이다. 실제 카드 속성은 별도로 툴팁을 추가할 수 있다. 스티커는 자기 아이콘과 툴팁으로 효과를 설명한다.

## 덱, 저장, 설정

deck_card_sampling.gd의 roll_filler_counts는 일반 자리 N칸에 대해 round(1.33N)개의 5:3:4(기초·특별·빈칸) bag을 준비하고 N번 복원 없이 뽑는다. 공유 오프셋을 이용한 누적 확률 반올림으로 bag 크기와 각 등급의 평균 비율을 보존한다. card_catalog.gd는 그 결과에 기존 최소 기초·스티커 보정을 적용한다. deck_filler_bag_probe.gd는 0칸·작은 덱, 평균, 유한 모집단 분산과 반올림 분산, 시드 재현성을 검사한다.

deck_editions.gd가 에디션 이름·등급·설명을 관리한다. card_catalog.gd가 카드 풀과 덱 생성을 담당하고, deck_generation_model.gd와 assets/data/deck_maxent.json이 지역별 덱 분포를 정의한다. deck_card_sampling.gd는 최종 용량에 따른 기초·특별 종류 수 추첨, 기초 공격/수비 종류 수 균형, 종류별 사본 가방을 맡는다. BAG_MULTIPLIER(1.33)는 일반 자리와 사본 가방에 함께 쓰인다. _append_extra_copies는 종류별 한 장을 확보한 뒤 균등 배분으로 남은 사본을 가방에 넣고, _draw_card_copies는 복원 없이 뽑아 정해진 장수를 채운다. 기초의 basic_role은 카드 사용 방식(use_mode)과 독립된 분류다. 생성 제약을 편집 규칙으로 강제하지 않는다. 덱 편집과 획득·이동은 deck_editor_rules.gd, deck_storage_service.gd, deck_editor_view.gd에서 확인한다.

카드 출현 가중치는 `card_catalog.gd`의 카드별 `spawn_weight`에 둔다. 양수 배율을 사용하며 기본값은 1이다. `deck_card_sampling.gd`의 `weighted_card_index`는 후보의 상대 가중치로 고르고, `special_card_deck_weights_probe.gd`는 발견 덱과 지도 카드 생성에 적용되는지 확인한다. `deck_generation_model.gd`의 `editions_for`는 등급 가중 추첨에서 예산을 전부 쓰고 덱과 호환되는 조합을 선택한다. 반복 추첨이 실패하면 후보를 섞어 호환 조합을 탐색한다.

debug_decks.gd는 디버그 ALL 덱을 구성한다. 영구 소멸 카드는 card_catalog.gd의 _make_permanent_card를 통해 원본 ID와 등급을 갖춘 형태로 넣는다.

deck_card_variety_probe.gd는 용량별 종류 수 분포, 특별 사본 조합, 기초 가방의 공수 평균과 최대 장수, 시작 덱과 카드 풀, 편집 자유를 검사한다. basic_defense_rework_probe.gd는 몸 사리기의 방어 6, 기회 창출의 방어 4와 무작위 드로우, 별의 장막의 비용 2·방어 9·별 1, 맞받아치기의 피해 4·방어 4와 힘/강인함 미리보기를 검사한다. consecutive_slash_probe.gd는 연속 베기와 선제 베기의 피해·힘 미리보기를 검사한다. block_value가 있는 카드는 공격의 value와 별도로 방어를 계산한다. tests/fixtures/plain_battle_cards.gd의 중립 카드는 전투·입력 검사 전용이며 실제 카드 풀이나 보상에 포함되지 않는다.

map_deck_preview.gd는 DeckCardView.create(deck, false)로 일반 빈 슬롯만 숨기고 최대 폭 620으로 배치한다. 기본 create(deck)는 편집기의 빈 슬롯을 계속 표시한다. map_deck_preview_probe.gd는 빈 희귀 슬롯 유지와 여러 화면 폭에서의 배치를 검사한다. debug_deck_limit_probe.gd는 일반 모드 3개·디버그 100개 덱 소지 한도와 선택기, 12칸 인벤토리의 줍기를 검사한다.

생성 스티커는 특별 이상에만 붙이고 목표 평균은 0.25+지역/4다. build_deck_maxent.py는 최소 기초 두 자리와 스티커 부착 대상이 함께 확보되는 영역에서 분포를 다시 보정한다. 모델 데이터와 docs/data/deck-maxent-validation.json은 함께 재생성한다. deck_sticker_generation_probe.gd는 실제 생성 덱의 스티커 평균·등급 제한·예산 소진 및 수동 부착의 기존 허용을 검사하고, deck_maxent_probe.gd는 목표 평균과 총점·용량·전체 희귀 슬롯의 표준편차를 검사한다. 점수 추첨에서는 찬 칸과 빈 칸의 조합을 `8 × 찬 칸 + 5 × 빈 칸` 점수로 묶고, 그 단계에 배정된 점수에 맞춰 두 칸 수를 뽑는다.

`deck_startup_probe.gd`는 실제 새 탐험 시작 함수를 호출해 용량 20의 덱 하나, 기초 12장과 태양의 파편 3장, 공격 2종·수비 2종, 체력 70, 카드 띠 색상, 비탄 미지급과 이전 저장의 비탄 횟수 초기화를 확인한다. 이 검사는 저장 함수와 화면 표시를 대체한다. 해당 테스트는 이전 저장의 카드 수치 갱신과 무쇠 난동 제거도 확인한다.

`main.gd`와 `run_save.gd`가 `user://run_state.save` 자동 저장과 시작 시 복원을 담당한다. 적 타일에 들어가기 전 지도 위치를 저장하고, 전투를 시작할 때 적 좌표와 직전 타일을 저장한다. 시작한 전투의 조우를 불러오면 같은 적의 덱 선택을 열고, 다시 종료해도 전투 시작 시점의 저장을 사용한다. 도주하면 적별 도주 횟수를 지도에 저장해 다음 전투 시드에 반영한다. `run_save.gd`는 불러올 때 저장된 지도의 버전과 `MapRules.MAP_VERSION`을 비교하고, 유효한 저장의 카드와 덱 ID 및 시야 상태를 보정한다. 특수 지형, 바닥 카드·덱, 지도 위치 등 진행 상태를 바꾸는 기능은 저장·복원 경로도 함께 확인한다. 설정은 `user://settings.cfg`에 저장한다. 단축키 표시는 `run_shortcuts.gd`가 제공한다. R을 길게 누르면 새 탐험을 시작한다. 지도에서 E·>·Enter로 상호작용하고 휠·핀치로 확대한다.

## 화면·자산

지도 상단 HUD는 `map_hud_style.gd`의 클래식 스타일을 사용한다. `map_incremental_refresh_probe.gd`는 지도에서 인벤토리·다시하기·설정 버튼이 표시되고 연결되는지 검사한다. 제목과 지도에서 같은 설정 창을 연다. `map_settings_panel.gd`는 먹색 `#18191D`·항목 `#25262C`·상아색 `#EEE8DB`·황동 `#C5A365` 배색을 사용한다. 탐험·전투·진행 섹션 제목은 마루 부리 Bold 20과 밝은 황동색 `#E2C58D`를 사용한다. `settings_layout_probe.gd`는 세 화면 폭에서 설정 항목과 단축키 안내를 확인한다. 기본 글꼴은 MSDF 렌더링이며 글리프를 미리 준비하는 경로가 있다.

지도 벽과 낭떠러지 그림은 절차 생성 자산을 사용한다. 지역 지형 타일은 패딩된 아틀라스로 묶어 렌더링하며 픽셀 기반 적 그림과 절차 타일의 필터링 경로는 구분되어 있다. DCSS 자산의 출처와 라이선스는 각 PROVENANCE.md 및 SOURCE_LICENSE.md에 기록한다.

## 확인 방법과 주의

영구 소멸 카드 정의는 card_catalog.gd의 PERMANENT_CARDS에 있다. build_permanent_deck_counts.py는 덱 점수 상한 안에서 티어별 목표 평균을 맞추고, 1지역은 총 장수의 표준편차와 4장 이상일 확률도 맞춘다. 분포를 permanent_deck_counts.json에 저장한다. deck_generation_model.gd는 점수 추첨에서 희귀 슬롯을 마지막에 처리한다. 영구 소멸 카드 비용과 희귀 슬롯의 최소 비용을 상한 안에서 감당할 수 있으면 희귀 슬롯을 고정한 채 남은 구성만 다시 뽑는다. permanent_cards_probe.gd는 실제 바닥 덱의 희귀 슬롯과 영구 소멸 카드 통계, 소비 점수·상한, 지도 바닥 카드 배치, 전투 효과를 확인한다.

godot/tests/에는 독립 실행 probe가 있다. probe 파일 수나 과거 일괄 실행 결과를 현재 전체 통과 여부로 간주하지 않는다. 관련 코드와 해당 probe의 기대값을 먼저 대조하고 작업별 실행 결과를 기록한다. 이 문서는 전체 probe의 통과를 보증하지 않는다.

코드 심볼이나 동작이 설명과 다르면 GDScript를 기준으로 문서를 수정한다. 정확한 카드·적 효과와 생성 규칙은 각 데이터·규칙 스크립트를 직접 확인한다. 과거 React/Electron 구현은 현재 구조가 아니며 legacy-web-archive Git 태그에 보존되어 있다.

실행과 내보내기 절차는 [Godot 실행 안내](../godot/README.md)를 참고한다. 배포 워크플로는 Godot 4.7.2로 프로젝트를 가져온 뒤 `res://scripts/main.gd`를 `--check-only`로 검사한다. 개별 probe는 `godot --headless --path godot --script res://tests/<이름>_probe.gd`로 실행한다.

새 게이트를 만들 때 `map_rules.gd`는 게이트로 대체되는 칸을 빼고 인카운터를 센다. `map_gate_rules.gd`는 필요 처치 수만큼 등장하는 적을 후보로 삼고, 지도 생성기는 같은 지역에서 각 적을 한 번만 지정한다. 후보가 부족하면 남는 게이트 자리에 인카운터를 유지한다. `main.gd`는 게이트 툴팁이 떠 있을 때 같은 게이트에 대한 클릭이나 이동키를 개방 입력으로 처리한다. `map_travel.gd`는 닫힌 게이트를 통과 경로에서 제외한다. `map_gate_probe.gd`와 `gate_region_proof_probe.gd`는 조건 충족 가능 여부, 대상 중복, 개방과 통과를 각각 검사한다.

card_grouping.gd는 삭제된 지도 검색에서 분리한 현행 카드 묶음 기능이다. deck_card_view.gd는 현재 덱 카드 목록을 표시한다. `legacy_cleanup_generation_probe.gd`는 두 시드×세 지역의 지형·적·게이트·골드·바닥 덱 배치를 현행 기준 해시와 대조한다.

전투 연출 속도는 battle_animation_speed.gd의 공유 설정(normal=1, fast=1.5, very_fast=2)이다. main.gd가 ConfigFile의 game/battle_animation_speed를 로드·저장하고 map_settings_panel.gd가 선택 UI를 제공한다. 카드 이동·드로우·연타 이벤트·턴 대기·적 공격/버프·재련·HP와 피해 팝업·사용 큐 이동의 시간만 조절한다. Engine.time_scale과 숫자키 유예 및 입력 판정에는 적용하지 않는다. battle_animation_speed_probe.gd는 기본값·설정 왕복·세 속도의 동일 비행 경로·FIFO 순서·동일 전투 결과를 검사한다. 전투 시작 시 파일에서 압수관까지의 이동과 봉인 파수꾼의 파일 표시도 검사한다.
