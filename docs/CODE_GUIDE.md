# Godot 코드 안내

현행 RUINFALL은 Godot 4와 GDScript로 구현한다. 시작 장면은 godot/scenes/main.tscn이며, main.gd가 런 상태와 지도·전투·덱 편집 화면을 연결한다. 웹·Android·Windows 빌드는 같은 프로젝트와 게임 코드를 사용한다.

## 주요 위치

`enemy_catalog.gd`의 조합 번호는 저장된 지도에 쓰인다. 각 지역의 조합 번호 목록은 후보 순서별로 자기 자신을 건너뛴 5개 조합을 한 줄에 배치한다. 후보를 바꿀 때는 기존 번호의 편성을 유지하고 신규 번호를 배정한다. `map_rules.gd`는 0부터 시작하는 조우 풀 인덱스를 전달하고, 전투 생성에는 실제 지역 번호를 사용한다. `enemy_pattern_latest_probe.gd`에서 조합 분포, 배율, 첫 행동과 성장 패턴을 검사한다.

3지역 고정 편성은 11·13·138~141, 조합은 142~171이다. `enemy_pattern_latest_probe.gd`는 보물 항아리의 선택 처치, 분신 보충과 소멸, 동료 효과, 1~3지역의 첫 3턴 디버프 부여량과 마법 저항 0~2에서 첫 1~12턴 누적량도 검사한다. 디버프 수치를 조정할 때는 이 검사의 기대값을 함께 검토한다.

- godot/scenes/: 시작 장면과 UI 장면
- godot/scripts/: 규칙, 데이터, 입력, 레이아웃, 애니메이션 및 화면 표현
- godot/assets/: 카드·적·지도 그림, 글꼴, 데이터
- godot/shaders/: 카드·지도 등의 셰이더
- godot/tests/: 규칙과 입력을 확인하는 독립 probe
- godot/tools/: 데이터 생성과 프로젝트 검사 도구
- godot/export_presets.cfg: Web·Windows·Android 내보내기
- .github/workflows/deploy-pages.yml은 웹판을 Pages에 배포하고 APK·EXE를 GitHub Releases에 첨부한다.

`generate_build_info.gd`는 배포 워크플로와 Windows 내보내기 스크립트에서 `build_info.json`을 만든다. `GameBuildInfo` 오토로드(`game_build_info.gd`)는 이 정보에서 커밋 해시와 커밋 시각을 읽어 화면 왼쪽 아래에 한국 시간으로 표시한다. `main.gd`는 전투·보상 화면에서 표시를 숨긴다. 편집기 환경에서는 JSON이 없으면 로컬 Git에서 같은 정보를 읽는다.

## 지도 흐름

`map_rules.gd`의 `_place_heart_statue()`는 1지역 시작점과 같은 연결 구역에서 걸어서 5칸 안팎인 자리를 찾는다. 복도가 좁을 때는 다른 길을 연결하지 않는 벽에 한 칸을 낸다. `main.gd`가 지도에 `heart_statue_hits`를 저장하고 `HEART_STATUE_HITS`에 도달하면 여신상을 신의 심장 바닥 카드로 교체한다. `heart_statue_art.gd`는 `assets/terrain/heart_statue.png`의 파괴 단계별 그림을 캐시한다. `god_heart_probe.gd`는 접근 경로, 충돌·저장·획득, 덱 편집, 첫 손패와 파일 이동 후 다음 턴 사용을 검사한다.

`location_title.gd`의 `REGION_NAMES`에서 지역 이름을 관리한다. `main.gd`의 `_announce_new_region()`은 탐험 중 처음 진입한 지역에만 이름을 표시한다. 이어하기와 특수 공간 진입은 `_show_location_title()`로 이름만 표시한다. 이어하기는 `title_landed` 직후 장소를 표시한다. `location_title.gd`는 새 탐험의 착지 직후(`after_landing`)에만 1지역 페이드인을 늦춘다. 지도만 다시 그릴 때는 같은 장소의 연출을 유지하고 전투 진입 시에는 지운다. `title_screen_probe.gd`와 `location_title_probe.gd`가 전투 복귀를 포함한 표시 시점과 장소 판정을 검사한다.

map_rules.gd는 지도 상태와 생성·이동 규칙의 중심이다. map_generation_rules.gd가 지역 배치를 만들고 run_map_generation_job.gd가 생성 작업을 나누어 처리한다. 새 탐험에서는 `main.gd`가 1지역을 먼저 생성하고 2~7지역을 백그라운드에 넘긴다. map_travel.gd와 main.gd의 자동 탐사 루프가 이동을 맡고 map_view.gd, void_tile_art.gd, map_tile_appearance.gd가 지도를 표시한다. 지도 검색·미니맵의 복원 기준은 [레거시 정리 기록](LEGACY_REMOVAL.md)을 따른다.

1~7지역의 포탈 방 세 개는 바닥 생성 전에 좌우 외곽과 하단에 벽 테두리까지 예약한다. `map_rules.gd`의 `_region_exit_rooms()`는 좌우 방을 관문 예약 영역과 겹치지 않게 배치한다. 하단 포탈과 좌우 포탈의 X좌표 차이가 한쪽이라도 40칸 미만이면 허용 범위에서 하단 포탈의 X좌표를 다시 뽑는다. 하단 방을 `region_exit_rooms`에 기록하고 `portal_positions`에서 `exit_rooms_in_region()`으로 세 방을 구한다. 입구는 한 칸이며 포탈은 방 중앙에 놓는다. 길잡이는 실내와 한 칸 두께의 둘레 벽을 `seen`에 추가한다. 저장 복원은 이전 방의 포탈·보상을 옮기고 옛 보스 배치를 정리한다.

`region_exit_rules.gd`는 지역별 진행과 개방 상태를 기록한다. `main.gd`는 전투 시작 체크포인트 직전에 문을 닫고 승리 저장 직전에 진행 타일을 갱신한다. 지역 포탈 세 개는 같은 개방 상태를 공유하며 카드 보상을 생성하지 않는다. 포탈과 신뢰의 도약은 인접한 칸에서 방향키나 대상을 1초 동안 누르면 작동한다. `map_view.gd`의 `portal_pointer_changed` 신호는 대상 좌표를 전달한다. `main.gd`의 `_tick_portal_hold()`는 출발 칸과 대상 칸을 구분해 유지 시간을 검사한다. `map_view.gd`의 `set_portal_progress()`는 캐릭터 위의 진행 바를 갱신하고, 화면 흔들림이 켜져 있고 동작 줄이기가 꺼져 있으면 마지막 0.4초에만 지도를 좌우로 최대 1픽셀씩 두 번 흔든다. 포탈을 충전할 때만 `map_tile_appearance.gd`의 `draw_portal_glow()`가 포탈 윤곽을 흐리게 만든 텍스처를 캐싱해 원본 그림 뒤에 그린다. 충전음은 `game_audio.gd`에서 재생 ID를 보관해 홀드 종료 시 그 소리만 끈다. 시간의 방 입구는 충돌 즉시 작동하고 귀환 포탈은 한 줄짜리 방의 맨 위에 둔다. 파괴소도 같은 지역 개방 상태를 사용해 미리보기와 실행 여부를 정한다. 파괴소는 사용 준비가 된 동안 승리 문양을 숨긴다. 파괴소 아래 세 칸과 포탈 진행 칸은 자유 편집 구역 바닥 텍스처를 재사용한다. `map_tile_appearance.gd`는 포탈의 회색 버전과 포탈·게이트·전투 승리 결과창이 공유하는 승리 문양을 그린다. 포탈 바로 아래 가로 세 칸에 승리 문양을 표시한다. 게이트 툴팁은 적 그림 옆에 필요한 수만큼 문양을 배치한다. 네이티브 터치의 길게 누르기는 지도와 카드의 기존 미리보기를 호출하고 드래그·멀티터치가 시작되면 취소된다. 승리 결과창은 검은 배경 위에 금색 문양과 느낌표를 나란히 표시한다. `region_exit_probe.gd`는 전투 시작, 저장 왕복, 보상이 생기지 않는지와 마지막 조우 뒤 개방을 검사한다.

두 마름모 섬의 중간을 기준으로 `gateway_floor`에서 관문 모양을 판정한다. `gateway_centers`에는 왼쪽 섬 중심을 기록한다. 입구와 중심의 가로 간격은 새 관문이 2칸, 기존 단일 섬이 3칸이다. 중앙 3×3의 편집 판정과 바닥 표시는 `safe_area_bounds`를 공유한다. 관문과 연결된 8칸 폭의 낭떠러지는 일반 지도 시야와 렌더링을 쓴다. `gateway_tile_regions`는 관문과 연결된 낭떠러지를 찾아 지도 표시 범위를 나눈다.

`EnemyCatalog.GATEWAY_BOSSES`에 등록한 지역만 다리에 `gatewayBoss`, 오른쪽 섬에 `bossWell`을 둔다. 보스는 추적하는 지도 적 목록에 넣지 않는다. `MapRules.visible_gateway_boss`로 관문 안에서만 보스 칸을 공개한다. 지도와 전투 모두 `MapRules.gateway_boss_encounter`에서 지도 시드와 위치로 같은 편성을 결정한다. 승리하면 해당 칸을 비우고 지역 출구 진행은 건드리지 않는다. `gateway_boss_probe.gd`로 패턴, 이동, 전투 복원, 승리 후 통행과 우물을 검사한다.

`enemy_catalog.gd`의 `REGION_TWO_PAIR_IDS`는 현재 조합 순서에 맞춘다. `RETIRED_TWO_PAIRS`는 기존 지도의 파수꾼 자리만 교체하며 `LEGACY_TWO_PAIR_IDS`는 구형 편성 순서를 보존한다. `enemy_pattern_latest_probe.gd`에서 출현 비율과 기존 ID 복원, 지역별 누적 디버프 차이를 확인한다.

3지역 관문 조우는 쌍왕(175), 황금 갑주(176), 좌초한 레비아탄(177)이다. `battle_rules.gd`에서 쌍왕 한쪽이 죽으면 남은 쪽의 `twin_rest`를 제거하고 다음 행동을 유지한다. 밀치기는 턴 종료 피해를 처리한 뒤 사라지기 직전의 적 방어를 `EnemyCatalog.attack_base_damage`에 전달한다. 레비아탄의 체력 손실은 플레이어가 가한 피해에 포함하지 않는다. `region_three_boss_probe.gd`로 교대와 단독 행동, 밀치기 예고와 실제 피해, 추가 턴과 공격 없는 승리를 검사한다.

`map_rules.gd`의 `is_bump_tile()`은 지형 본체의 통행을 막고 바닥 표시와 시야는 유지한다. `can_block_floor()`는 적과 먼저 배치한 시설을 제외한 주변 바닥이 상하좌우로 이어지는지 검사한다. `map_travel.gd`는 멀리서 누른 시설로 가는 경로의 마지막 한 걸음을 제외한다. `run_save.gd`는 예전 지도에서 길이 막히거나 바닥 물건과 겹치는 등의 예외를 `legacy_floor_terrain`에 보관해 해당 칸의 기존 사용법을 유지한다. `terrain_collision_probe.gd`는 도약 홀드와 취소, 연속 입력, 옛 통로, 번개 피해와 패배를 검사한다.

2×2 지형에서 벽 두 칸과 바닥 두 칸이 각각 대각선으로 맞닿으면 벽 한 칸을 바닥으로 연다. 보정된 바닥을 기준으로 적과 게이트를 배치한다. 낭떠러지를 추가한 뒤 생기는 대각선 벽은 한 칸을 낭떠러지로 바꿔 해소한다.

웹에서는 map_generation_budget.gd가 지역 생성 내부의 탐색·통로·적 분할·장소 배치 반복문에 약 3ms의 작업 예산을 적용하고 다음 프레임에 이어서 실행한다. 덱도 하나씩 예산을 확인하며 생성한다. 완성된 지역만 공유 지도에 합치고, 취소되거나 재시작된 작업의 결과는 버린다. 일반 Windows 생성은 기존 별도 스레드 경로를 사용한다. 생성 함수의 budget 인수가 null이면 기존 동기 호출처럼 끝까지 계산하며 같은 시드 결과를 유지한다. 콘솔의 [Map generation]은 단계별 작업 시간과 최대 연속 구간을, [Map publish]는 합치기·물건 배치·저장 시간을 표시한다. 예산은 체크 지점 사이의 단일 계산이나 운영체제 지연까지 강제로 중단하는 제한은 아니다.

map_cooperative_generation_probe.gd는 동기/분할 생성의 지형·적·물건 일치와 취소/재시작을 검사한다. map_tile_boundary_probe.gd는 여덟 지역의 타일 아틀라스 여백과 여러 배율·카메라 위치에서 인접 타일 경계를 검사한다. 상세한 웹 측정 및 타일 표시 점검 범위는 [지도 성능·타일 점검](MAP_RENDERING_AUDIT.md)에 기록한다.

시간의 방은 special_terrain_controller.gd에서 무료로 입장하고 첫 입장에만 미래 덱을 생성한다. 분리된 지도와 바닥 보상은 왕복 뒤 복원한다. 25택 1의 방은 map_rules.gd에서 단일 입구가 있는 별실로 조각한다. card_catalog.gd는 일반·희귀 풀("mixed")에서 균등 추첨하고, deck_storage_service.gd는 기존 선택 그룹 규칙으로 카드 한 장을 줍는 즉시 같은 방의 나머지를 없앤다. rare_setpieces_probe.gd는 두 지형의 배치, 카드 획득, 관문 개방 및 저장 왕복을 검사한다. 양자택일의 방도 같은 선택 그룹을 사용한다. 수은 피해는 main.gd에서 이동 시 적용하고 map_travel.gd에서 자동 경로를 제한한다. side_rooms_probe.gd가 두 방의 보상과 이동을 검사한다.

map_generation_rules.gd가 탐험 시드로 희귀 이벤트별 지역을 지정한다. map_rules.gd는 변환기 자리를 먼저 확보하고 두 별실을 모두 배치하면 변환기를 지운다. nonmodal_terrain_probe.gd가 지역별 두 종류와 탐험별 희귀 지형 수를 검사한다. mirror_room.gd는 실제 바닥 정보에서 반사상을 계산하고 복제에 성공했을 때만 새 ID를 부여하고 map.mirror_rooms의 해당 방을 사용 완료로 표시한다. mirror_room_probe.gd가 겹친 물건, 용량, 복제본의 독립성, 저장 복원을 검사한다.

이전 저장의 금실의 방은 `run_save.gd`에서 불러올 때 전용 지형과 진행 기록만 지운다. 통로와 바닥의 물건, 플레이어 위치는 보존한다.

map_rules.gd의 reveal_visible은 실제 시야를 directly_seen에 누적하며 원격 공개 seen과 구분한다. map_deck_preview_data.gd는 이 기록으로 덱 내용을 제한한다. 일반 지역의 배치 태그는 floorDeckSpawn, 배치 우선순위는 map_rules.gd의 _place_post_enemy_features에서 전투 깊이와 인접 성분 수로 계산한다. 바닥 덱 생성은 floor_deck_generation.gd, 미리보기 창은 map_deck_preview.gd다. 옛 deckVault 키를 읽거나 금고를 배치하는 경로는 제거했다.

`map_rules.gd`의 적 배치는 배치로 영향을 받은 연결 구역만 다시 분할하며, `map_generation_rules.gd`의 통로 탐색과 `map_rules.gd`의 적 분할 계산은 평탄 배열 버퍼를 재사용한다. `void_tile_art.gd`가 절차 바닥·벽·낭떠러지 그림을 생성하고 지역 지형을 1픽셀 패딩한 32×32 텍스처 아틀라스로 묶는다. `map_view.gd`는 이 아틀라스로 지형을 그리고, 안개 마스크를 화면 주변 범위에서 계산해 작은 카메라 이동에 재사용하며, `draw_stars()`는 타일별 별 데이터를 미리 계산해 캐싱한다. 지도 핑은 별도 오버레이를 갱신한다. 지도 연출·아바타·표식은 `player_tile_art.gd`, `map_encounter_transition.gd`, `map_visual_motion.gd`, `safe_area_lock_badge.gd`, `map_wait_notice.gd`, `map_status_badges.gd`, `map_enemies.gd`에 나뉘어 있다. `map_render_performance_probe.gd`는 안개 캐시, 지도 전환, 핀치 확대와 오버레이 갱신을 검사한다.

`run_economy.gd`에서 골드의 생성, 수집, 표시와 지형 비용을 일시 중지한다. 저장에 있던 보유량과 바닥 금화는 그대로 보관한다. 이전 규칙으로 저장된 닫힌 게이트의 골드와 스티커 선택지는 다른 종류로 대체한다. 파괴소·변환기 같은 비모달 지형 서비스는 `nonmodal_terrain_rules.gd`가 처리하며 변환기 후보·결과 계산과 서비스 가격은 `card_transmuter.gd`를 호출한다. 변환에 성공하면 항상 변환기와 재료 칸 지정을 제거한다. 재료 칸에 번개가 떨어지고 변환된 카드는 그 자리에 남는다. 시간의 방·길잡이·신뢰의 도약은 `special_terrain_controller.gd`가 담당한다. 옛 모달 스티커 서비스 UI(`sticker_service_controller.gd` 등)와 파괴소 모달, 미사용 인벤토리 화면은 제거했다.

`run_reset_hold.gd`는 `포기하기`와 제목 화면 `새 탐험`의 길게 누르기 진행도와 완료 판정을 공유한다. 디버그 도구는 `map_debug_controller.gd`, `map_debug_session.gd`, `map_debug_toolbar.gd`, `map_debug_actions.gd`, `map_debug_card_catalog_panel.gd`에 나뉘어 있으며, `map_debug_enemy_codex.gd`는 적 도감 검사 probe에서 사용한다.

## 관문 축복

`blessing_catalog.gd`가 영구 ID와 티어, 추첨 조건, 표시 문구를 관리한다. `blessing_run.gd`는 관문 도착 시 지도 시드와 지역으로 후보를 결정한다. 지도 생성 스레드에서는 추첨하지 않는다. 제단은 `map.blessing_altars`에, 제시·획득 기록은 `blessing_seen`과 `blessings`에 저장한다. `blessing_gateway`는 이어하기로 선택한 제단이 되살아나는 것을 막는다. 최대 체력은 기본값에 우물 보너스와 `blessing_hp`를 더해 복원한다.

`blessing_view.gd`가 제단·비교창·상태 아이콘에 같은 문양을 그린다. 입력과 충전은 `main.gd`의 포탈 길게 누르기를 공유한다. 전투 초기화, 턴 시작, 룰 설치, 체력 손실은 `blessing_battle.gd`에서 처리하고, 파일 선택과 잭팟의 연속 사용은 `battle_rules.gd`에서 처리한다. [축복 검사](../godot/tests/blessing_probe.gd)는 추첨, 전투 조합, 회수 비용, 지도 이동과 제단 선택 전후의 저장을 확인한다.

## 전투 흐름

[전투 배치 시범 전환](GAME_DESIGN.md#전투-준비와-드로우)은 `main.gd`의 `battle_layout_preview`를 화면 재구성 시에도 유지한다. `battle_board_layout.gd`는 기존 컨트롤을 재배치하고 지역 배경을 잘라 그린다. `battle_enemy_layout.gd`는 오른쪽 전투에서 최대 두 줄, 위쪽 전투에서 한 줄로 적을 놓는다. 기본 배치의 간격 검사는 `battle_enemy_spacing_probe.gd`, 시범 전환과 적 대상 판정은 `battle_split_preview_probe.gd`로 확인한다. 후자는 그래픽 실행 시 `work/battle-LEFT-*.png`와 `work/battle-BOTTOM-*.png`에 화면을 남긴다.

`main.gd`의 `_add_battle_choice_focus()`가 [전투 선택 안내](GAME_DESIGN.md#전투와-카드)를 만들고, `battle_choice_focus.gd`는 마루 부리 Bold로 너비를 재고 표시한다. `battle_focus_drop_geometry_probe.gd`에서 글꼴과 카드 겹침을, `battle_file_choice_input_probe.gd`에서 실제 파일 버리기 문구와 입력을 검사한다.

[턴 효과 우선순위](GAME_DESIGN.md#턴-효과-우선순위)는 `battle_rules.gd`에서 일반 턴과 추가 턴이 공유한다. `_begin_turn_draw()`는 `_apply_before_turn_draw()`로 능력치와 자원을 적용하고 기본 드로우를 시작한다. 다시 섞은 파일에서 손패를 뽑을 때는 `draw_refilled_hand()`가 `_complete_turn_draw()`로 합류한다. 반복 방어, 주사위, 카드 생성과 추가 드로우는 `_apply_after_turn_draw()`에 둔다. `rare_legendary_probe.gd`에서 설치 순서, 다시 섞을 때의 중복 발동, 성채·부식·강철의 폭풍 순서를 검사한다.

battle_setup.gd가 전투 상태를 만들고, solitaire_rules.gd가 파일 적재·이동·별 비용·최대 7장 규칙을, battle_rules.gd가 카드 사용과 적 턴을 처리한다. `레오`·`연사`·`메아리`의 다중 발동은 `_resolve_card_play()`의 단일 반복 루프에서 카드 전체 효과를 회차별로 실행하며, 지정 대상이 죽으면 `_retarget_random_living_enemy()`로 살아 있는 무작위 적을 다시 고른다(`multi_cast_probe.gd`). `BattleRules.effective_card_cost()`에서 `odin_spear`(오딘의 창)의 비용 할인은 의도적으로 0 미만까지 내려가 사용 시 에너지를 회복할 수 있으며, `landslide`와 일반 전투 비용 할인(`battle_cost_discount`)은 0으로 하한을 둔다. battle_status_rules.gd는 디버프·마법 저항, battle_dice_rules.gd는 주사위, battle_play_queue.gd와 battle_play_queue_view.gd는 사용 예약과 표시를 관리한다. battle_turn_presentation.gd와 나머지 battle_*_presentation/view/layout 스크립트는 규칙 결과를 화면에 연출한다.

### 첫 셔플과 리셔플

- `_present_clear()`는 `reserve_draw_slots()`로 손패에 임시 자리를 잡고 일반 드로우와 같은 `BattleCardFlights.play()`에 [정지 지점](GAME_DESIGN.md#전투와-카드)을 전달한다. `_advance_flights()`는 드로우 곡선을 역으로 계산해 각 카드의 반동 시작 시각을 정하고 카드 중심을 기준으로 기울인다. `_check_stop_cue()`는 마지막 카드의 반동까지 남은 실제 시간을 기준으로 `stop_cue_due`를 한 번 보낸다. `play_pile_stop()`은 [마찰음](MUSIC.md)의 타격 시점에 맞춰 필요한 만큼 앞부분을 건너뛴다. CLEAR! 표시 대기는 기존처럼 반동이 끝난 뒤 시작한다. `battle_animation_speed_probe.gd`에서 모든 배속의 초기 경로와 반동 거리·기울기, 두 카드의 정지 위치, 정지음과 차임의 순서, 빈 파일 영역의 문구 위치를 검사한다. `_clear_notice_rect()`는 화면에 보이는 빈 파일이 연속된 구간 중 가장 넓은 곳을 고른다. 빈 파일이 없으면 보이는 파일 행을 기준으로 한다. 원래 파일로 복귀하는 경로는 `_return_card()`가 담당한다.
- `main.gd`에서 전투를 시작하면 [배분 연출](../godot/scripts/battle_draw_presentation.gd)의 `begin_opening()`이 첫 셔플을 보여준다. 압수관이 있으면 배분과 뒤집기 이후에 압수 카드를 적에게 보낸다.
- [전투 규칙](../godot/scripts/battle_rules.gd)의 `_reshuffle_discard_into_files()`는 버린 카드에서 토큰과 손패·파일·소멸·복귀 카드에 이미 있는 ID를 제외한다. 왼쪽 파일부터 5장씩(압축은 4장씩) 채우되 복귀할 맨 위 카드와 일식으로 그 아래에 남은 카드의 자리를 확보한다. 모자라면 파일을 추가한다.
- 두 연출 모두 `_deal_files()`를 쓴다. `_deal_order()`는 왼쪽 파일부터 아래에서 위로 순서를 잡고, CLEAR 때는 다시 섞은 카드만 고른다. 파일 간 이동으로 뒷면이 드러나면 `main.gd`에서 `flip_top()`을 호출한다. 동작 줄이기를 켜면 배분과 뒤집기 애니메이션을 생략한다.

### 카드 미리보기와 드로우

`battle_card_preview.gd`와 `card_description_formatter.gd`는 전투 상태를 읽어 카드 설명과 대상별 공격 미리보기를 만든다. `card_use.gd`와 설명 포매터는 `forge_at_least`가 참이면 `forge_cost`를 [재련 최소 비용](GAME_DESIGN.md#카드-사용과-전투-판정)으로 해석한다. 청동 철퇴는 큰 카드에 재련 후 추가 공격을 문장으로 표시한다. 애니메이션 툴팁 기능은 임시로 비활성화했고 설정에서 제거했다(`card_mechanic_preview.gd`는 런타임에서 호출하지 않으며 `card_consistency_probe.gd`에서만 검사한다). `map_deck_preview_probe.gd`는 지도 미리보기의 카드와 화면 폭을 확인한다. `stale_attack_preview_probe.gd`는 같은 카드의 미리보기가 상태 변경 뒤에도 현재 값을 읽는지 확인한다.

`battle_rules.gd`의 `_begin_eclipse_draw`는 파일을 선택할 때 기존 `pending_draws`를 사용한다. 마지막 선택 후 첫 손패는 `_finish_opening_draw`에서, 일반 턴은 `_complete_turn_draw`에서 나머지 효과를 처리한다. `_finish_opening_draw`는 오프닝 롤로 주사위 3개를 얻고 최저 눈 하나를 버린다.

`battle_dice_rules.gd`의 `_roll`은 양극화의 눈 범위를, `roll_die_value`는 사기 주사위 에디션과 룰 카드의 추가 굴림을 처리한다. `gain_die`는 고정 눈을 포함해 6개를 초과할 때 최저 눈을 버린다. `dice_cards_probe.gd`에서 추가 굴림, 재굴림, 고정 눈, 한도 초과, 첫 드로우 기록과 황금 주사위의 사용 조건을 확인한다. [주사위 강타](GAME_DESIGN.md#주사위-카드)는 같은 난수 상태에서 `gain_dice`로 얻은 결과와 대조한다. `multi_cast_probe.gd`는 반복 발동 시의 굴림 순서도 검사한다. `battle_editions_rework_probe.gd`는 전투 시작 기본 별 0개, 턴당 임시 별 2개, 에디션 보너스와 턴 초기화를 확인한다.

카드 정의와 표현은 card_catalog.gd, card_description_formatter.gd, card_description_text.gd, card_keywords.gd, full_card_face.gd, compact_card_view.gd, compact_card_face.gd 등에 나뉘어 있다. 카드·키워드 툴팁과 터치 길게 누르기 미리보기는 `card_tooltip_controller.gd`, `card_info_tooltip.gd`, `tooltip_bindings.gd`, `card_hover_preview.gd`가 담당하며 `touch_tooltip_probe.gd`가 검사한다. 툴팁 제목·본문, 기본 및 파란색 `TooltipLabel`, 지도 적 미리보기의 HP 숫자는 `card_typefaces.gd`의 `TOOLTIP_SIZE`를 공유한다. 적 정의는 enemy_catalog.gd, 지도 타일 그림은 enemy_tile_art.gd, 전투 적 표현은 battle_enemy_view.gd 및 battle_enemy_portrait.gd에서 찾는다.

카드 설명에는 `{rule}룰`처럼 키워드 표시를 직접 붙인다. card_keywords.gd가 표시의 ID와 바로 뒤의 글자를 확인하며, 최종 설명의 같은 표시에서 굵은 글씨와 키워드 툴팁이 만들어진다. 표시가 없는 단어는 일반 문장이다. 실제 카드 속성은 별도로 툴팁을 추가할 수 있다.

큰 카드에서는 같은 문장의 줄은 좁게 붙이고, 별개 효과 사이에는 문단 간격을 둔다. [카드 본문 변환](../godot/scripts/card_description_text.gd)의 `for_card()`는 한글이나 쉼표 바로 뒤의 줄바꿈을 표시할 때만 줄 구분자(U+2028)로 바꾼다. 문장 부호로 끝나는 효과 뒤의 줄바꿈은 문단을 나눈다. 만화경은 각 줄이 독립된 효과이므로 문장 부호가 없어도 문단을 유지한다.

`full_card_description.gd`의 `_fit()`은 `get_line_count()`로 [카드 표시](GAME_DESIGN.md#카드-표시)의 줄 수 기준을 적용한다. 줄 수에 따른 축소 한도에 도달하면 기존 너비·높이 검사로 간격과 글자 크기를 조절한다.

재련 조건은 키워드를 변환한 뒤 대괄호 안의 공백을 줄바꿈 없는 공백으로 바꾼다. 긴 조건은 대괄호 앞에서 줄을 바꿀 수 있고, 남은 재련 횟수가 있으면 횟수와 조건을 한 줄에 둔다. `full_card_description.gd`도 같은 `has_forge_requirement()` 판정으로 좌우 여백을 조절한다.

## 덱, 저장, 설정

deck_card_sampling.gd의 roll_common_count는 일반 자리 N칸에 대해 round(1.33N)개의 가방에 일반 카드를 COMMON_FRACTION 비율만큼 확률 반올림해 넣고 N번 복원 없이 뽑는다. card_catalog.gd는 일반 바닥 덱에 기초 카드를 넣지 않는다. deck_filler_bag_probe.gd는 0칸·작은 덱, 평균, 유한 모집단 분산과 반올림 분산, 시드 재현성을 검사한다.

[덱 에디션](../godot/scripts/deck_editions.gd)의 `IDS`는 일반 추첨 대상, `SCORES`는 티어별 점수, `UPGRADES`는 같은 이름의 두 티어를 정의한다. `giftFromFuture`는 일반 추첨에서 제외한다. 일반 추첨은 이미 뽑은 이름을 제외한다. deck_generation_model.gd와 build_deck_maxent.py는 이름별로 한 티어만 선택해 가능한 예산과 용량 조합을 계산한다. 에디션 목록을 바꾸면 덱 생성 표를 다시 만들고 deck_generation_editions_probe.gd로 확인한다.

card_catalog.gd가 카드 풀과 덱 생성을 담당하고, deck_generation_model.gd와 assets/data/deck_maxent.json이 지역별 덱 분포를 정의한다. deck_card_sampling.gd는 기초·일반 종류 수 추첨, 기초 공격/수비 종류 수 균형, 종류별 사본 가방을 맡는다. roll_kind_count는 일반 카드의 종류 수를 최종 용량의 ⅕로 잡고, 소수 부분만 확률적으로 반올림한 뒤 장수와 후보 수로 제한한다. BAG_MULTIPLIER(1.33)는 일반 자리와 사본 가방에 함께 쓰인다. _append_extra_copies는 [발견 덱 구성](GAME_DESIGN.md#발견-덱의-카드-구성)에 따라 룰을 제외한 종류별 한 장을 확보한 뒤 균등 배분으로 남은 사본을 가방에 넣고, _draw_card_copies는 복원 없이 뽑아 정해진 장수를 채운다. 기초의 basic_role은 카드 사용 방식(use_mode)과 독립된 분류다. 생성 제약을 편집 규칙으로 강제하지 않는다.

덱 편집과 획득·이동은 deck_editor_rules.gd, deck_storage_service.gd, deck_editor_view.gd, deck_case_drop_area.gd, deck_case_heading.gd에서 확인한다. 일반 타일의 제거 예약 시각 효과는 `pending_removal_effect.gd`와 `shaders/pending_removal_filter.gdshader`가, 추출권 시각 표현은 `consumable_ticket_visual.gd`가 맡는다.

같은 후보군 안에서는 카드를 균등하게 뽑는다. `common_card_deck_weights_probe.gd`는 발견 덱의 역할별 추첨 비율과 역할 내 균등 추첨, 지도 카드의 균등 추첨을 검사한다. `deck_generation_model.gd`의 `editions_for`는 등급 가중 추첨에서 예산을 전부 쓰고 덱과 호환되는 조합을 선택한다. 반복 추첨이 실패하면 후보를 섞어 호환 조합을 탐색한다.

debug_decks.gd는 디버그 ALL 덱을 구성한다. 영구 소멸 카드는 card_catalog.gd의 _make_permanent_card를 통해 원본 ID와 등급을 갖춘 형태로 넣는다.

common_card_deck_weights_probe.gd는 역할별 추첨과 룰 중복 제한, 한 종류만 뽑는 경우의 장수 보존을 검사한다. deck_card_variety_probe.gd는 용량별 종류 수 분포, 일반 사본 조합, 기초 가방의 공수 평균과 최대 장수, 시작 덱과 카드 풀, 편집 자유를 검사한다. basic_defense_rework_probe.gd는 삭제된 기초 카드 8종의 제거, 이전 저장의 시작 카드 이름 변경과 수비의 방어 6을 확인한다. consecutive_slash_probe.gd는 기초 연격의 피해와 힘 적용 미리보기를 검사한다. block_value가 있는 카드는 공격의 value와 별도로 방어를 계산한다. tests/fixtures/plain_battle_cards.gd의 중립 카드는 전투·입력 검사 전용이며 실제 카드 풀이나 보상에 포함되지 않는다.

map_deck_preview.gd는 DeckCardView.create(deck, false)로 일반 빈 슬롯만 숨기고 최대 폭 620으로 배치한다. 기본 create(deck)는 일반 빈 슬롯만 하나로 묶고 `count`에 남은 수를 기록한다. 지도와 편집기는 `deck_editor_empty_slot.gd`로 빈 희귀 슬롯을 한 칸씩 그리고 `deck_case_heading.gd`의 에디션 아이콘과 이름을 공유한다. `deck_slot_inset.gdshader`는 슬롯의 둥근 윤곽에서 거리를 계산해 책갈피까지 같은 그림자를 드리운다. 편집기의 인벤토리·덱·바닥은 카드 사이 가로 간격으로 `CARD_GAP`(10px)을 공유한다. map_deck_preview_probe.gd는 빈 희귀 슬롯 유지와 여러 화면 폭에서의 배치를 검사한다. debug_deck_limit_probe.gd는 일반 모드 3개·디버그 100개 덱 소지 한도와 선택기, 12칸 인벤토리의 줍기를 검사한다.

`run_save.gd`는 이전 저장에서 스티커 속성과 DIY 카드, 프리즘 에디션을 제거한다. 땜장이와 스티커 제단을 비워도 바닥 아이템은 보존하며 변환기 이용 횟수는 `terrain_service_uses`로 옮긴다.

### 이전 저장의 카드와 에디션

`run_save.gd`의 `_update_saved_cards`는 이전 저장에서 일반 카드의 `rarity`와 바닥 카드의 `altar_tier`가 `special`이면 `common`으로 바꾼다. `card_rebalance_probe.gd`에서 두 값의 변환과 희귀 등급 보존을 확인한다.

[저장 복원](../godot/scripts/run_save.gd)은 `_remove_retired_cards()`로 삭제 대상을 걸러내고 `_update_saved_cards()`로 남은 카드의 이름·설명과 일부 속성을 갱신한다. 같은 이름을 다른 효과에 다시 쓸 수 있으므로 일반 카드의 이름 변경은 `effect`와 이전 이름을 함께 대조한다.

| 이전 저장 | 불러온 결과 |
| --- | --- |
| 기초 회피(`star_guard`), 자세 정비 | [현재 시작 덱](GAME_DESIGN.md#덱-생성-및-편집)의 회피(`defend`)로 갱신한다. 재주넘기는 같은 옛 효과 ID를 쓰지만 일반 카드이므로 이 변환 대상에서 제외한다. |
| 초신성(`supernova`) | 별 3개를 에너지로 바꾸던 옛 카드는 제거한다. |
| 대전략가(`super_strategist`) | 초신성으로 이름을 바꾼다. 기존 드로우 필드를 지우고 별 4개를 지급하도록 바꾼다. 저장된 비용은 유지한다. |
| 분쇄(`demolish`), 옛 진압(`suppression`) | 분쇄는 진압, 옛 진압은 공방일체로 바뀐다. |
| 과부하에 마비가 남은 경우 | 소멸 속성을 지우고 자기 디버프를 혼란 2로 바꾼다. |
| 행운의 동전 | 무조건 뽑던 `draw`를 지운다. 전투에서 새 눈이 11 이상일 때만 에너지와 드로우를 적용한다. |
| 위압, 유리 방패 | 방어 수치를 각각 5와 10으로 갱신한다. |
| 황동 주사위, 십이각 방패(`dice_brass_die`) | [행운의 방패](GAME_DESIGN.md#주사위-카드)로 이름과 방어 수치, 설명을 갱신하고 저장된 비용을 유지한다. |

옛 초신성과 함께 행운의 숫자(`dice_lucky_seven`)·버림수·낡은 노심·융합·평정·성운·양극화·규제 완화·크리티컬·별의 요새를 덱, 인벤토리, 바닥 카드에서 제거한다. 에디션에서는 에이스·큰 주머니·아르카나를 제거한다. 삭제된 양극화 카드(`dice_polarize`)와 현재 3티어 양극화 에디션(`polarization`)은 ID가 다르다.

[카드 밸런스 검사](../godot/tests/card_rebalance_probe.gd)에서 이전 저장의 변환과 삭제를 확인한다. 기존 사본의 비용과 수치가 모두 새 카드의 기본값으로 바뀌지는 않는다.

### 덱 생성과 시작 상태

덱 생성 모델을 바꾸면 저장소 루트에서 `python godot/tools/build_deck_maxent.py`와 `python godot/tools/build_permanent_deck_counts.py`를 순서대로 실행한다. 덱 모델과 검증 데이터, 점수 상한을 사용하는 영구 소멸 분포를 함께 갱신한다. 기존 표와 호환되도록 마지막 좌표 w와 가중치는 0을 유지한다. `deck_generation_shape_probe.gd`는 스티커·DIY·프리즘 제외를 확인하고, `deck_maxent_probe.gd`는 목표 평균과 총점·용량·전체 희귀 슬롯의 표준편차를 검사한다. 희귀 슬롯은 `8 × 찬 칸 + 5 × 빈 칸`이 같은 조합을 묶어서 추첨한다.

`card_catalog.gd`의 `STARTER_COPIES`가 시작 전용 카드와 장수를 정한다. 현재 기초 카드 풀은 시작 덱 네 종류로 구성되고 `field_basics()`는 비어 있다. `card_use.gd`의 `role()`을 `card_role_mark.gd`의 종류별 프레임, 흑요석 단검 재련, `deck_card_view.gd`의 정렬에서 공유한다. 카드 목록·묶음과 손패 정렬은 `_card_group_less()`에서 표시 등급, 종류, 비용, 이름을 차례로 비교한다. 표시 등급이 `rare`인 카드끼리는 종류 비교를 건너뛴다. `_display_rank()`는 `EventCardArt.applies_to()`로 이벤트를 판별해 희귀 다음, 영구 소멸 앞에 둔다. 슬롯과 소멸 판정에는 기존 등급을 유지한다. `CardUse.matches_forge_target()`으로 실제 전투와 재련 미리보기의 판정을 공유한다. `card_consistency_probe.gd`는 전체 카드의 표기, 재련 조건별 판정과 예시를 검사한다. 전투 중 수동 정렬은 `BattleRules.effective_card_cost`로 비용을 계산한다.

`deck_startup_probe.gd`는 기초 연격·수비·베기·회피의 효과, 빈 파일 이동, 비용 할인 후 정렬을 검사한다. 실제 새 탐험 시작 함수를 호출해 용량 20의 덱 하나, 기초 4종 각 3장과 태양의 파편 2장(총 14장), 공격 2종·수비 2종, 체력 70, 종류별 비용 색상과 프레임, 비탄 미지급과 이전 저장의 비탄 횟수 초기화를 확인한다. 이 검사는 저장 함수와 화면 표시를 대체한다. 해당 테스트는 이전 저장의 카드 수치 갱신과 무쇠 난동 제거도 확인한다.

### 진행 저장과 설정

`main.gd`와 `run_save.gd`가 `user://run_state.save` 자동 저장과 이어하기를 담당한다. `title_screen.gd`는 검은 바탕에 별 네 개를 그린다. 하강 중 잠시 별이 사라진 뒤 `MapView.draw_stars()`로 1지역 밀도의 별빛을 그린다. `attach_map()`은 새 탐험에서만 착지까지 지도를 숨긴다. 이어하기에서 `MapView.set_resume_radius()`는 현재 시야 반경을 기준으로 표시 범위 안의 `seen` 타일만 따로 모은다. `_displayed_tiles()`는 하강 중 이 목록을 쓰고 정지 후 원래 `seen`을 반환한다. `visible_now`는 그대로 두어 시야 밖 지형의 밝기와 적 표시 규칙을 유지한다. 전환 시 지형과 안개를 다시 그리며 저장된 시야는 수정하지 않는다. `_position_resume_map()`은 `MapView` 대신 `clip_contents`가 켜진 부모 `MapViewport`를 옮겨 위쪽 지형이 경계 밖에 그려지는 것을 막는다. `_add_resume_shadow()`는 이어하기에만 별 배경과 같은 색의 그라데이션을 `MapViewport` 상단에 얹는다. 감속 끝에 그림자의 높이와 불투명도를 차례로 줄이고 전환이 끝나면 제거한다. 이어하기는 `impact`를 꺼서 착지음과 흔들림을 생략한다. 별의 하강 거리는 가상 시간의 제곱에 비례한다. 이어하기는 `RESUME_BRAKE_START`부터 `_resume_distance_left()`가 반환하는 남은 시간 비율의 세제곱을 별의 가상 시간과 지도 위치에 함께 적용한다. 정지 시 속도와 가속도가 모두 0이 된다. 새 탐험에서 지도 생성이 늦어지면 그동안 별의 속도를 유지한다. 새 탐험의 착지 프레임에 지도를 표시하고 `landed`를 보내면 `main.gd`가 착지음과 흔들림을 시작한다. `MapView._set_landing_shake()`는 지도 위치와 플레이어 그림의 반동을 따로 계산한다. `_player_landing_offset`은 그림을 그릴 때만 더해 이동과 카메라 좌표를 유지한다. F5로 다시 불러올 때만 제목을 건너뛴다. 적 타일에 들어가기 전 지도 위치를 저장하고, 전투를 시작할 때 적 좌표와 직전 타일을 저장한다. 진행 중이던 조우의 저장을 불러오면 직전 지도 타일에서 탐험을 재개한다. 왼쪽 섬 우물의 누적 증가분은 `well_bonus_hp`에 저장하고 불러올 때 시작 최대 체력에 더한다. `run_save.gd`는 불러올 때 저장된 지도의 버전과 `MapRules.MAP_VERSION`을 비교하고, 유효한 저장의 카드와 덱 ID 및 시야 상태를 보정한다. 특수 지형, 바닥 카드·덱, 지도 위치 등 진행 상태를 바꾸는 기능은 저장·복원 경로도 함께 확인한다. 설정은 `user://settings.cfg`에 저장한다. 탐험 실패 화면은 기존 5지역 밀도의 별 배경을 유지한다. `title_screen_probe.gd`는 별도 저장 파일로 별의 가속과 착지 전후 지도 표시 여부, 시작, 이어하기, 패배 후 저장 삭제와 다시 시작을 검증한다. `settings_layout_probe.gd`가 설정 창 크기와 단축키 탭 전환을 확인한다. 단축키 표시는 `run_shortcuts.gd`가 제공한다. R을 길게 누르거나 `포기하기` 버튼을 길게 누르면 현재 런 저장을 지우고 페이드 전환과 함께 제목 화면으로 돌아가며, F5는 마지막 저장점을 불러온다. 전투 화면 우상단에도 `포기하기` 버튼과 진행도 바가 배치되며, 버튼이 없는 다른 런 화면에서 R을 누를 때도 임시 진행도 바를 표시한다. 지도에서 E·>·Enter로 상호작용하고 휠·핀치로 확대한다.

`game_audio.gd`는 `main.gd`의 내부 자식으로 배경 음악과 효과음 플레이어를 두어 화면을 다시 그릴 때도 재생을 유지한다. `settings.cfg`의 `audio` 섹션에 `music`(기본 70)과 `effects`(기본 80)를 저장한다. 예전 `encounter_gap_ms` 값은 읽지 않고 다음 설정 저장 때 지운다. `SAMPLE_ALIASES`에서 `insert`·`remove`·`pile_deal`을 `place`로 연결한다. 파일 배분은 `pile_deal`의 별도 음량을 사용한다.

`battle_draw_presentation.gd`의 `sync_hand_audio()`는 실제 손패의 카드 ID를 비교해 새로 들어온 카드에 `place`를 재생한다. `battle_card_flights.gd`의 `_schedule_hand_cues()`는 한 장일 때 도착 시점에 타격음을 맞추고, 여러 장일 때는 첫 `hand_cue_due`를 즉시 보낸 뒤 [재생 간격](MUSIC.md)을 남은 연출 시간에 맞춘다. 같은 프레임에 발생한 소리는 한 번만 재생한다. `battle_animation_speed_probe.gd`는 속도별 재생 시점과 CLEAR를, `token_file_draw_speed_probe.gd`는 연속 드로우를, `combat_feedback_probe.gd`는 즉시 들어오는 카드를 검사한다.

`main.gd`의 `_start_battle()`은 배경 음악을 끄고 `encounter`를 재생한다. 지도 전환 연출과 `GameAudio.encounter_playing()`이 끝나면 전투 연출 속도와 관계없이 `GameAudio.ENCOUNTER_GAP_SECONDS`만큼 기다린다. 오디오 장치가 멈춰도 음원 길이에 250ms를 더한 시점에는 대기로 넘어간다. `_finish_map_encounter()`에서 화면과 조우 세대를 다시 확인해 새로고침으로 취소된 조우를 건너뛴다. `game_audio_probe.gd`가 [조우음 길이](MUSIC.md)를 확인한다. `location_title_probe.gd`는 조우음 횟수와 배경 음악 정지, 조우음 종료부터 `battle_music()` 호출까지의 간격을 검사한다. 전투 화면 구성 시간은 이 간격에 포함하지 않는다.

`MusicLayer.resume_loop()`는 재생 위치를 곡 길이로 나눈 나머지부터 재생한다. Godot 4.7.2의 Web Audio 샘플은 반복 시 시작 위치를 재사용하고 재생 시간을 누적하므로 웹 샘플만 음원 복사본의 자동 반복을 끄고 `finished`에서 처음부터 재생한다. `game_audio_probe.gd`의 `_check_web_resume()`은 헤드리스 믹서로 위치 보정과 반복을 검사한다. 웹에서는 [지역 곡](MUSIC.md)을 중간부터 재생해 곡 끝을 지난 후 다른 지역을 거쳐 돌아와 소리가 이어지는지 확인한다.

`game_audio_probe.gd`는 [배경 음악 13곡](MUSIC.md)과 효과음 파일 51개의 로딩과 반복 여부, Night Cave 원본 MP3와 나머지 배경 음악의 Ogg 형식, 제목 메뉴 이동음·확인음·낙하음·착지음과 포탈 충전 취소음, 내 턴과 적 턴의 공통 시작음, 카드 놓기·덱 넣기·빼기·파일 배분의 공통 음원, 포탈과 신뢰의 도약의 공통 착지음, 게이트 개방·줍기·내려놓기의 길이, 여신상 파편음의 음량 증가, 피해량에 따른 공격음 상한, 일반전 세 곡 순환, 보스전 음악 재시작, 안전구역 입장·퇴장 시 곡 전환, 오디오 출력과 음소거를 검사한다. `combat_feedback_probe.gd`는 참격·타격·마법의 분류, 완전 방어와 일부 방어 시의 소리, 디버프 부여와 마법 저항 차단음, 연타 시 붉은 화면 효과가 겹치지 않는지, 강철의 폭풍의 피격음과 색 변화, 돌진 중 체력 수치와 턴 표시, 턴 전환과 사망·승리 효과음을 확인한다. `game_audio.gd`는 `card_skill`에 연장판 `card_buff.ogg`를 연결해 조용한 도입부를 건너뛰고 `card_harm`은 원본 `card_skill.ogg`를 처음부터 재생한다. `game_audio_probe.gd`는 강화음 출력 첫 30ms의 최대 진폭을 검사한다.

`card_feedback_probe.gd`는 캐릭터 다시 뽑기, 전체 카드 목록과 스크롤, 가득 찬 인벤토리, 딱정벌레 부적과 초신성, 사용 거절 후 손패 유지와 재시도를 확인한다.

`deck_hover_transfer_probe.gd`는 실제 덱 편집 화면에서 왼쪽 헤더 드롭으로 위치 교환, 오른쪽 카드 영역(카드 위 포함) 드롭으로 편집 가능 카드 즉시 이동, 용량·희귀 슬롯·귀속 제한, 바닥 드롭을 검사한다.

## 화면·자산

### 자산 참조 확인

글꼴을 바꿀 때는 [기본 글꼴](../godot/scripts/game_fonts.gd), [카드 서체](../godot/scripts/card_typefaces.gd), [CLEAR 문구](../godot/scripts/battle_draw_presentation.gd)와 [Pretendard 굵기 리소스](../godot/assets/fonts/PretendardVariable700.tres)를 함께 확인한다. 세 플랫폼의 [내보내기 설정](../godot/export_presets.cfg)은 `all_resources`다. 사용하지 않는 글꼴도 패키지에 들어갈 수 있으므로 비교용 파일은 프로젝트 밖에 둔다.

자산을 정리할 때는 파일명과 UID 외에 문자열로 조합한 경로도 확인한다. 예를 들어 `card_info_tooltip.gd`는 아이콘 ID로 SVG 경로를 만들고, `game_audio.gd`는 효과음 ID를 `SAMPLE_ALIASES`로 변환한 뒤 음원을 읽는다. 검사 전용 참조와 [효과음 검수표](SFX_CHECKLIST.html)도 확인한다. [자산 정리 기록](LEGACY_REMOVAL.md#2026-12-19-자산-정리)

### 둥근 모서리 그리기와 검사

[카드 뒷면](../godot/scripts/card_back.gd)은 [등급별 배색](GAME_DESIGN.md#카드-표시)에 맞춰 반지름 7px의 바깥 선을 그린다. `RoundedTexture.draw_on()`으로 종이 결과 안쪽 선을 1px 테두리 안에 맞춘다. 파일에서는 해당 위치의 카드를, 배분과 뒤집기의 임시 뒷면에서는 파일 버튼의 `file_drag_cards.back()`을 전달한다.

둥근 테두리를 그려도 자식 노드의 사각형 배경은 자동으로 잘리지 않는다. 모서리에서 그림이 테두리를 덮거나 아래쪽 카드의 밝은 바탕이 점처럼 보일 수 있다.

- **카드 테두리**는 바깥 반지름에서 테두리 두께를 뺀 값을 안쪽 반지름으로 쓴다. 예를 들어 바깥 반지름이 6px이고 테두리가 2px이면 그림은 사방 2px 안쪽에 반지름 4px로 그린다. 선택 강조를 바깥으로 2px 늘릴 때는 바깥 반지름과 테두리 두께도 각각 2px 늘려 안쪽 곡선과 본문 위치를 유지한다.
- **카드 앞면과 소모품**은 [공통 텍스처 그리기](../godot/scripts/rounded_texture.gd)의 `draw_on()`으로 종이 질감·삽화·그라데이션을 안쪽 곡선에 맞춘다. `FullCardFace.paper_grain()`이 고정 시드로 미세한 입자와 짧은 섬유 결을 한 번 생성해 공유한다. 축소 지도의 간략 표시에서는 이 질감을 생략한다. 큰 카드와 간소화 카드는 각 앞면의 `RADIUS`와 공통 `FullCardFace.frame_width()`를 기준으로 삼는다. [원호와 책갈피가 있는 카드](GAME_DESIGN.md#카드-표시)는 그림 안에 테두리가 있다. 전설은 밤하늘 그림을 카드 전체에 맞춘다. 두 경우 모두 기본 패널 테두리 폭은 0이다. `deck_editor_card_stack.gd`는 `compact_card_face.gd`의 `frame_art()`가 반환한 간소화 프레임이나 밤하늘을 뒤쪽 카드에도 그린다. 수량 배지는 테두리 안에 둔다.
- **덱 행과 상태 표시**는 [행 셰이더](../godot/shaders/deck_editor_row.gdshader)에서 인벤토리·덱·바닥의 제목과 본문 배경만 어둡게 하고 불투명도를 72%로 맞춘다. 테두리와 구분선은 불투명하게 유지한다. 잠금·삭제·드래그 표시에는 [덱 행 공통 그리기](../godot/scripts/deck_case_drop_area.gd)의 `draw_row_overlay()`를 쓴다. 교환·이동 영역은 바깥쪽만 둥글게 그리고 분할 위치는 행의 로컬 좌표로 계산한다. 체력바의 채움과 피해 잔상, 길게 누르기 진행 표시도 안쪽 곡선을 따라 그린다.

저장소 루트에서 [모서리 검사](../godot/tests/rounded_ui_probe.gd)를 그래픽 모드로 실행한다. Windows 로컬 도구 기준 명령은 다음과 같다.

```powershell
rtk test .\work\godot-tools\4.7.2\Godot_v4.7.2-stable_win64_console.exe --path godot --script res://tests/rounded_ui_probe.gd
```

`--headless`에서는 치수와 분할 위치만 검사한다. 실제 픽셀 검사는 `PASS: rendered card, deck overlay and HP corners`가 출력되어야 통과다. `rounded_ui_probe.gd`는 회전한 일반 카드의 비용 중심, 두 크기의 희귀 책갈피가 왼쪽 선을 가리는지, 전설 그림의 모서리와 카드 묶음의 원호가 올바른지 검사한다. 변경한 화면도 기본 배율과 2배 확대에서 네 모서리를 확인한다. 카드는 선택·겹침·회전·드래그 복사본·지도 축소 상태를, 진행 표시는 시작·중간·끝 상태를 살펴본다. 테두리가 끊기거나 흰 점, 사각형 돌출, 안쪽 틈이 보이면 해당 레이어의 위치와 반지름을 바로잡는다.

### 이벤트 카드 그림과 배색

기준은 [신의 심장 원화](../godot/assets/cards/event/god_heart.svg)와 [이벤트 카드 표시 코드](../godot/scripts/event_card_art.gd)다. 새 이벤트 카드의 이름·효과·획득 방법이 정해지면 다음 순서로 작업한다.

1. 카드와 획득 경로를 구현하고 고유한 `effect`를 정한다. 표시용 분류는 `EventArt.ILLUSTRATIONS`에서 이 ID를 조회한다. 신의 심장은 내부 등급 `common`을 유지한다. 그림을 넣기 위해 희귀도, 추첨 풀, 저장 형식을 바꿀 필요가 없다. 여러 카드가 같은 효과 ID를 공유할 때는 해당 카드 전체에 이 그림이 적용되는지 확인한다.
2. `godot/assets/cards/event/<effect>.svg`에 카드 소재를 대표하는 현실적인 정물 하나를 그린다. 투명한 바탕에 흰 선과 면만 쓰고 명암, 빗금, 별·광선·후광 같은 장식을 생략한다. 사물을 왼쪽으로 치우치게 크게 배치해 가장자리 일부를 자연스럽게 자른다. 본문이 읽히도록 선 사이에 여백을 둔다. SVG는 `viewBox="0 0 143 164"`, 크기는 286×328이다. 가져오기 설정에서 밉맵을 생성한다. 신의 심장의 최종 크기와 위치는 원본 SVG에 반영돼 있다.
3. `event_card_art.gd`의 `ILLUSTRATIONS`에 `"<effect>": preload("res://assets/cards/event/<effect>.svg"),`를 추가한다. 실제 그림의 색과 불투명도는 공통 코드가 적용한다. 큰 카드는 [이벤트 카드 배색](GAME_DESIGN.md#카드-표시)과 `Arc.EVENT` 프레임을 쓰며 삽화는 제목 구분선 아래, 안쪽 선 안에 놓는다. 82×82 간소화 카드에는 같은 배색을 쓰며 그림을 생략한다. 수량 표시는 유지한다.
4. Godot에서 SVG를 가져오고 `.svg.import`도 함께 관리한다. `godot/tests/event_card_art_probe.gd`는 신의 심장과 열쇠, `DEBUG_EVENT_CARDS`에 등록한 카드의 큰 카드·드래그 복사본·간소화 카드·묶음을 검사한다. 그래픽 모드에서 `--script res://tests/event_card_art_probe.gd -- --capture`로 실행하면 `work/event_cards_preview.png`에 기준 화면을 저장한다. 새 카드도 실제 `main.gd`의 `_card_widget()`과 `CompactCardView.create()`로 확인한다.

알의 `value`는 덮인 채로 마친 누적 턴 수다. `battle_rules.gd`의 `_incubate_eggs()`가 전투 중 카드 ID별로 진행도를 기록한다. 승리할 때 `RunSave.apply_egg_updates()`가 ‘버리기?’의 추출보다 먼저 덱과 인벤토리 원본에 반영한다. 임시 부화 결과는 `CardCatalog.hatch_egg()`에서 전투 시드와 카드 ID로 결정한다.

`event_card_rules.gd`는 사냥 일지의 처치 기록과 만화경의 효과 조합을 관리한다. 만화경은 `roll_facets()`에서 중복을 허용해 다섯 번 뽑는다. 파일 이동 시 `reroll_on_move()`를 호출한다. 승리 시 `commit_victory()`는 원본 ID로 처치 기록과 조합만 반영한다. 밀수는 `smuggle_pool`에 남은 카드가 있어야 쓸 수 있다. 선택 중에는 `pending_smuggle`이 남은 선택 수이며, 손패 자리에 `smuggle_pool`을 보여준다. [카드 효과와 저장 검사](../godot/tests/event_cards_probe.gd) · [밀수 입력 검사](../godot/tests/smuggle_input_probe.gd)

### 공통 화면 요소

전투 배경은 `main.gd`의 `_battle_background()`가 조우 좌표의 지역 번호로 선택한다. 1~7지역은 `godot/assets/battle/region_1.png`부터 `region_7.png`까지의 512×224 픽셀 그림을 사용한다. 화면 비율에 따라 가장자리가 잘리므로 주요 실루엣은 중앙 부근에 두고, 파일 네 개를 채운 상태에서 가려지는 범위를 확인한다. 별과 에너지 수치가 놓이는 왼쪽 위와 오른쪽 아래는 어둡게 유지한다. 0지역과 지역을 알 수 없는 전투는 1지역 배경을 사용한다. `battle_enemy_spacing_probe.gd`에서 각 지역의 배경과 전투 대상 클릭을 확인한다.

`battle_enemy_intent.gd`에서 행동 예고의 아이콘, 효과명, 수치, 부여·감소 문구를 구성한다. `battle_enemy_view.gd`는 공격과 효과가 한 줄에 들어가지 않으면 세로로 배치하고, 적이 행동할 때 처리한 효과만 숨긴다. 검은 별도 `AttackIcon` 노드에 그리고 효과 아이콘과 함께 고정한다. 공격 수치와 효과 문구만 `enemy_intent_wave.tres`를 공유한다. `wave_text()`가 전체 문구의 폭을 유지하고 공백을 제외한 글자마다 `glyph_index`를 지정한다. `enemy_intent_wave.gdshader`는 글자와 외곽선에 같은 세로 변위를 적용한다. [글자 움직임](GAME_DESIGN.md#전투-준비와-드로우)의 강도·주기·위상차는 공유 재질에서 지정한다. `enemy_turn_step_ui_probe.gd`에서 아이콘과 글자의 재질, 글자 순서와 표시 폭을 검사한다. `battle_indicator_badge.gd`의 `create()`는 모든 상태 수치의 색을 부호로 정한다. 주사위 눈은 중앙에 두고 나머지 수치는 36×44 영역의 오른쪽 아래에 고정한다. 적의 체력바 아래에는 한 줄에 상태 네 개까지 배치한다.

`battle_indicator_badge.gd`의 `persistent_effects()`가 [룰과 지속 에디션](GAME_DESIGN.md#전투-준비와-드로우)을 표시용으로만 묶는다. 설치 목록은 개별 발동과 소모를 위해 유지한다. 방어 보존 한도는 전투 판정과 같은 `BattleRules.block_retention_limit()`을 사용하며 적 행동 중에도 축복 목록을 스냅샷에 포함한다. `battle_indicator_badge_probe.gd`에서 합계·색·소진 처리를, `battle_player_effect_tooltips_probe.gd`에서 상태 목록을 검사한다.

적이 셋 이상이면 `battle_enemy_view.gd`에서 행동 예고와 여러 줄로 감긴 상태 아이콘의 높이를 측정한다. `battle_board_layout.gd`와 `battle_enemy_layout.gd`는 포기 버튼과 하단 자원 표시 사이에 적을 배치한다. `battle_enemy_spacing_probe.gd`에서 전투 중 상태 아이콘이 늘어난 뒤에도 다음 적의 행동 예고가 가려지지 않는지 검사한다.

`battle_energy_orb.gd`는 턴 종료 버튼 위 중앙에 현재 에너지와 최대치를 표시한다. `battle_star_counter.gd`는 첫 파일 왼쪽에 임시 별과 영구 별을 색상별로 집계한다. 파일을 배치하기 전에 별 표시 너비를 확보해 파일 수가 늘거나 스크롤해도 별이 왼쪽에 남는다.

지도 상단 HUD는 `map_hud_style.gd`의 클래식 스타일을 사용한다. `map_incremental_refresh_probe.gd`는 지도에서 인벤토리·포기하기·설정 버튼이 표시되고 연결되는지 검사한다. 제목과 지도에서 같은 설정 창을 연다. 큰 카드 본문은 마루 부리 세미볼드 14px 기준이다. 간소화 카드는 `compact_card_face.gd`에서 편집 화면과 지도에 같은 앞면을 그린다. 이벤트·영구 소멸·기본 토큰의 큰 카드와 간소화 카드는 `compact_card_view.gd`의 `paper_color_for()`에서 각각 `EventArt.PAPER`, `#dfb9b2`, `#e0f2e8`을 받는다. [영구 소멸 배색](GAME_DESIGN.md#카드-표시)의 비용 숫자·원호·테두리는 `card_role_mark.gd`의 `PERMANENT`(`#59282b`)를 공유한다. `deck_startup_probe.gd`에서 태양의 파편의 바탕과 강조색을 검사한다.

`map_settings_panel.gd`는 먹빛 배경 `#19191C`과 금색 강조 `#EDCB92`를 사용한다. 너비 720px 미만에서는 왼쪽 메뉴가 상단으로 이동한다. 항목은 위에서부터 배치한다. `motion_settings.gd`는 `settings.cfg`의 `game` 섹션에 `screen_shake`와 `hit_flash`를 각각 저장한다. 두 효과는 기본으로 켜지고 시스템의 동작 줄이기를 우선한다. 좌우 화살표로 전투 속도를 순환하고, 20칸 음량 막대는 1% 단위로 조절한다. 설정·단축키·크레딧은 같은 창 크기와 위치를 유지한다. 기본 크기는 720×532px이며 상단 메뉴에서는 높이를 586px로 늘리고 화면 크기에 맞춰 제한한다. 화면 너비 540px 미만에서는 단축키와 설명을 세로로 배치한다. 크레딧 탭에 배경음악 출처를 표시한다. `settings_layout_probe.gd`는 세 화면 폭에서 탭 전환과 각 조작을 확인한다.

`card_role_mark.gd`의 `arc_for()`가 [프레임 원본](../godot/assets/cards/frames/README.md)과 비용 잉크색을 고른다. 일반 카드는 `CardUse.Role` 순서를 따르고 이벤트·영구 소멸·기본 토큰은 각각 별도 색을 쓴다. 열쇠처럼 두 분류에 속하면 이벤트를 먼저 적용한다. `full_card_face.gd`는 현재 비용을 `printed_cost`로 받아 원호와 같은 좌표계에 그린다. 희귀 카드는 책갈피 위에 비용 라벨을 놓는다. `map_deck_preview_probe.gd`는 비용이 없는 카드와 비용이 0인 카드를 큰 카드와 간소화 카드에서 구별하는지 검사한다. 기본 글꼴은 MSDF 렌더링이며 `game_fonts.gd`와 `card_typefaces.gd`가 굵기별 `FontVariation`을 캐싱한다. 설정 창은 마루 부리 Bold와 SemiBold의 원본 데이터를 공유하는 설정 전용 래스터 글꼴을 사용한다. 버튼과 라벨은 테마가 적용된 `ready` 시점에 문구를 지정해 첫 열기 때 기본 MSDF 글꼴로 글자를 중복 생성하지 않는다.

지도 벽과 낭떠러지 그림은 `void_tile_art.gd`의 절차 생성 자산을 사용한다. 지역 지형 타일은 패딩된 아틀라스로 묶어 렌더링하며 픽셀 기반 적 그림과 절차 타일의 필터링 경로는 구분되어 있다. 새 도트가 필요할 때는 DCSS의 공개 배포 타일에서 먼저 찾는다. DCSS 자산의 출처는 `enemies`·`terrain`·`ui` 폴더의 `PROVENANCE.md`에, 공통 라이선스는 `godot/assets/enemies/dcss/SOURCE_LICENSE.md`에 기록한다(`player/dcss/`에는 50종의 플레이어 아바타 PNG가 있다).

## 확인 방법과 주의

### 작업 완료 전 자동 검사

저장소 루트에서 Python 3.10 이상으로 [프로젝트 검사기](../godot/tools/audit_project.py)를 실행한다. 별도 패키지가 필요 없고 검사 대상 파일을 변경하지 않는다.

```powershell
rtk test python godot/tools/audit_project.py
```

출력이 생략되면 `rtk proxy python godot/tools/audit_project.py`로 전체 경로와 줄 번호를 확인한다. 종료 코드 0은 통과, 1은 오류 발견, 2는 검사 실행 실패다.

| 검사 | 판정 기준 |
| --- | --- |
| 고아 UID·import | Godot 프로젝트에서 `.uid` 또는 `.import`를 뺀 원본 경로가 없으면 오류다. |
| 문서 링크 | 저장소 루트와 `docs/`, `godot/`의 Markdown에서 로컬 링크와 이미지 경로, Markdown 제목 앵커를 검사한다. 외부 URL과 코드 예시는 건너뛴다. |
| 리소스 경로 | 코드·장면·설정에 따옴표로 적은 고정 `res://` 파일 경로를 검사한다. 배포 때 생성하는 `build_info.json`과 검사 출력용 `../work/`는 제외한다. |
| 미사용 자산 후보 | 그림·글꼴·음원·데이터에 대해 파일명과 UID, 음원 키를 찾는다. `REVIEW`는 종료 코드에 영향을 주지 않는다. 삭제 전 [동적 경로와 보존 목적](#자산-참조-확인)을 확인한다. |

새로 만든 파일도 검사한다. 로컬 작업 폴더, 빌드와 엔진 캐시는 제외한다. 문서에 적힌 효과와 수치의 정확성, 동적으로 만든 경로의 유효성은 별도로 대조한다.

### 게임 규칙과 probe

영구 소멸 카드 정의는 `card_catalog.gd`의 `PERMANENT_CARDS`에 있다. 바닥 덱과 시간의 방 미래 덱은 `roll_region_shape`에서 `GenerationModel.roll`을 호출한다. 영구 소멸 카드 배정과 점수 재추첨을 수행하는 `roll_with_permanents` 및 분포표 `permanent_deck_counts.json`은 보존하되 발견 덱 생성에는 사용하지 않는다. `permanent_cards_probe.gd`는 실제 바닥 덱의 영구 소멸 등급 제외, 희귀 슬롯 분포, 소비 점수와 상한, 지도 낱장 배치, 전투 효과를 확인한다.

[태양의 파편](GAME_DESIGN.md#카드-효과)(`solar_fragment`)은 `battle_rules.gd`에서 파편마다 `_random_living_enemy_index()`로 대상을 뽑고 실제로 줄어든 체력을 `_record_enemy_hit()`에 비공격으로 기록한다. 효과음은 `attack_family`로 별도 지정한다. `combat_feedback_probe.gd`에서 파편마다 [마법 공격음](MUSIC.md)만 한 번씩 나는지 확인한다. `permanent_cards_probe.gd`에서 이전 저장 복원, 공격 보정과 방어 무시, 처치 후 대상 변경, 메아리와 복사본의 원본 소모를 검사한다.

godot/tests/에는 독립 실행 probe가 있다. probe 파일 수나 과거 일괄 실행 결과를 현재 전체 통과 여부로 간주하지 않는다. 관련 코드와 해당 probe의 기대값을 먼저 대조하고 작업별 실행 결과를 기록한다. 이 문서는 전체 probe의 통과를 보증하지 않는다.

코드 심볼이나 동작이 설명과 다르면 GDScript를 기준으로 문서를 수정한다. 정확한 카드·적 효과와 생성 규칙은 각 데이터·규칙 스크립트를 직접 확인한다. 과거 React/Electron 구현은 현재 구조가 아니며 legacy-web-archive Git 태그에 보존되어 있다.

실행과 내보내기 절차는 [Godot 실행 안내](../godot/README.md)를 참고한다. 배포 워크플로는 Godot 4.7.2로 프로젝트를 가져온 뒤 `res://scripts/main.gd`를 `--check-only`로 검사한다. 개별 probe는 `godot --headless --path godot --script res://tests/<이름>_probe.gd`로 실행한다.

지역 생성 마지막에 `map_rules.gd`의 `_place_gate_keys()`가 빈 바닥 두 칸에 열쇠를 배정한다. `card_catalog.gd`의 `create_gate_key()`는 일반 추첨 풀과 별도로 영구 소멸 카드를 만든다. `battle_rules.gd`의 `can_execute_enemy()`는 열쇠에 현재 체력 상한 `GATE_KEY_HP_LIMIT`을 적용하고 사형 선고와 기요틴에는 최대 체력의 절반을 적용한다. `gate_key_probe.gd`는 1~7지역 배치와 중복 생성 방지, 거울 복제, 인벤토리와 덱, 처치와 소모 조건, 이전 저장의 대상 지정 방식을 확인한다.

`map_gate_rules.gd`의 `create_gate()`는 새 게이트에 열쇠 한 장을 요구한다. `main.gd`는 선택한 문을 다시 클릭하거나 문 쪽 방향키를 누르면 개방 입력으로 처리한다. 열쇠가 없을 때는 `_interact_with_closed_gate()`가 인접한 문에 대한 직접 입력에만 `_bump_wall()`을 호출한다. `map_view.gd`는 열쇠로 열 수 있는 문을 선택했을 때만 `runed_door.png`를 밝힌다. 예전 게이트만 기존 패널을 띄운다. `map_travel.gd`는 닫힌 게이트를 통과 경로에서 제외한다. 문 앞에서 비용을 다시 확인해 인벤토리나 소지 덱에서 열쇠 한 장을 제거한다. 활성 덱은 저장용 사본도 함께 갱신한다. 이전 저장의 처치 조건과 선택식 게이트도 계속 지원한다. `map_gate_probe.gd`와 `gate_region_proof_probe.gd`는 배치와 연결성, 비용, 충돌, 개방, 통과를 검사한다.

deck_card_view.gd는 현재 덱 카드 목록을 표시한다. `legacy_cleanup_generation_probe.gd`는 두 시드×세 지역의 지형·적·게이트·골드·바닥 덱 배치를 현행 기준 해시와 대조한다.

`battle_animation_speed.gd`의 `multiplier()`는 [설정에 표시하는 배속](GAME_DESIGN.md#게이트와-설정)에 `BASE_SPEED`를 곱한다. 기존 저장 ID `normal`, `fast`, `very_fast`는 표시 배속을 유지한다. main.gd가 ConfigFile의 game/battle_animation_speed를 로드·저장하고 map_settings_panel.gd가 선택 UI를 제공한다. 첫 셔플·리셔플·뒤집기·카드 이동·드로우·연타 이벤트·턴 대기·적 공격/버프·재련·주사위 획득·HP와 피해 팝업·사용 큐 이동의 시간만 조절한다. Engine.time_scale과 숫자키 유예 및 입력 판정에는 적용하지 않는다. battle_animation_speed_probe.gd는 기본값·설정 왕복·모든 배속의 동일 비행 경로·FIFO 순서·동일 전투 결과를 검사한다. 두 셔플의 배분 순서와 소리, 맨 위 카드의 뒤집기, 파일에서 압수관까지의 이동과 파일 상태 표시도 검사한다.

적의 공격·약화·강화는 `battle_enemy_strike.gd`의 `DURATION`을 공유한다. `battle_turn_presentation.gd`는 동작 시간에서 효과 적용 시점을 계산하고 다음 단계가 있을 때만 [행동 간격](GAME_DESIGN.md)을 둔다. 마지막 단계와 모션 감소 시에는 기존의 짧은 대기를 유지한다. `battle_rules.gd`가 힘·화약·가호·방어 증가를 `buff_applied`로 기록하면 강화 동작 첫 프레임에 [강화음](MUSIC.md)을 한 번 재생한다. `enemy_turn_step_ui_probe.gd`는 돌진 도중 연타 잔여 횟수와 강화음의 시작 시점과 재생 횟수를 확인한다. `battle_rules.gd`는 `action_discard_count` 특성으로 바뀐 파일을 첫 동작의 `file_discard`에 담는다. `battle_turn_presentation.gd`는 동작의 효과 적용 시점에 해당 파일만 갱신한다. `enemy_pattern_latest_probe.gd`와 `enemy_turn_step_ui_probe.gd`에서 동작 수와 첫 타격 시 파일 표시를 검사한다.

주사위 획득 시 전투 규칙이 확정한 눈을 카드 사용 또는 첫 드로우의 연출 기록 `dice_rolls`에 순서대로 담는다. `battle_dice_presentation.gd`는 화면 중앙에서 하나씩 굴리고, 보유한 주사위만 버프 칸에 착지시킨다. `bind_slots()`는 착지할 자리를 유지하면서 배지의 불투명도를 0으로 설정하고 마우스 입력을 끈다. 착지하거나 턴을 종료하면 `_reveal()`이 둘 다 복원한다. 주사위가 하나씩 회전하기 시작할 때마다 굴림음 세 가지 중 하나를 순서대로 재생한다. 턴 종료 시 `skip()`으로 남은 연출을 정리한다. `battle_dice_presentation_probe.gd`에서 오프닝 롤, 착지 전 배지와 툴팁 숨김, 같은 눈의 착지 위치, 숫자 정렬, 버튼 없이 진행되는 연출과 속도를 검사한다.
