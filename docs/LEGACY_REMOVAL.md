# 레거시 정리 기록

## 2026-12-19 자산 정리

복원 기준은 정리 전 커밋 `bd10d39`다. [현재 자산 참조 확인 방법](CODE_GUIDE.md#자산-참조-확인)을 먼저 확인한다.

| 제거한 파일 | 확인한 대체 구현 또는 보존 대상 |
| --- | --- |
| 사용하지 않는 글꼴 44개 | Pretendard Variable, 마루 부리 Bold·SemiBold, Source Han Serif KR Heavy와 글꼴 라이선스는 유지했다. |
| 전설 카드 PNG 8개와 기본 카드 뒷면 PNG·SVG | [전설 카드](../godot/scripts/legendary_card_art.gd)는 SVG를 읽는다. 정리 당시 코드로 그리던 [카드 뒷면](../godot/scripts/card_back.gd)은 이후 [새 그림](../godot/assets/cards/frames/README.md)으로 교체했다. |
| 상태 아이콘 6개 | 에이스·아르카나·큰 주머니 에디션과 규제 완화 룰은 이전 저장에서 제거한다. 레오와 크럭스는 룰 카드로 표시하지 않는다. [저장 복원](../godot/scripts/run_save.gd) |
| 적 그림 `spiny_frog.png` | [적 타일 목록](../godot/scripts/enemy_tile_art.gd)과 검사에서 사용하지 않는다. |
| 대체 후보로 보관하던 `runed_clear_door.png`, `misc_deck_legendary.png`, `nemelex1.png` | 현재 사용하는 [게이트 그림](../godot/assets/terrain/dcss/PROVENANCE.md)과 [덱 그림](../godot/assets/ui/dcss/PROVENANCE.md)은 유지했다. |
| 위 자산의 `.import` 64개와 원본이 없는 `.uid` 2개 | `auto_explore_trace.gd.uid`와 `battle_hp_style_probe.gd.uid`를 참조하는 리소스가 없었다. |

Godot 4.7.2의 Web 프리셋으로 내보낸 PCK는 첫 61개 자산을 정리하면서 220.2 MiB에서 61.3 MiB로 줄었다. 이 수치는 대체 후보 그림 3개를 추가로 제거하기 전에 측정했다. 비교용 음원과 저장 호환 코드, 검사 전용 스크립트는 유지했다.

## 2026-12-01 기능 정리

복원 기준은 태그 `before-legacy-cleanup-2026-12-01`이 가리키는 커밋 `0a769ff`다. 이 시점은 당시 카드·덱 개편과 설정 정리를 포함한다.

| 삭제 대상 | 정리 전 구현 위치 | 현재 대체·보존 부분 |
| --- | --- | --- |
| 지도 검색 | map_search_panel.gd, map_search_rules.gd, map_search_tile.gd, map_search_region_minimap.gd | 카드 그룹화는 card_grouping.gd로 분리. 지도 덱 미리보기는 유지 |
| 미니맵 | map_minimap.gd, main.gd의 설정·생성·갱신·이벤트 | 현행 지도와 휠/핀치 확대 유지 |
| 옛 덱 금고·세트피스 | map_rules.gd와 map_generation_rules.gd의 사전 배치, 발견·개방 기록, 금고 아이콘과 future_vault.gdshader | 바닥 덱·미래에서 온 선물 에디션·0지역 덱 보상 유지 |
| 중단된 상점·피 상점 배치 | map_generation_rules.gd의 0개 배치 항목과 지도 명칭 | 시드 결과를 유지하는 예약 난수 소비 9회 유지 |
| 클래식 외 HUD 테마 | map_hud_style.gd의 obsidian_glass / iron_engrave / monolith_flat / dungeon_stone 분기와 전용 생성기 | 클래식 스타일 유지 |
| 당시 게이트 호버 설명 | map_view.gd의 게이트 호버 신호와 main.gd의 툴팁 | 새 게이트는 열쇠 한 장으로 연다. 열쇠가 있으면 선택한 문이 밝아진다. 이전 저장의 처치 조건과 선택식 게이트에는 기존 표시와 상호작용을 유지한다. [게이트 규칙](GAME_DESIGN.md#게이트와-설정) |

정리 당시 일반 바닥 덱의 기존 밀도를 보존하기 위해 `FLOOR_DECK_COUNT_BONUS = 2`를 사용했다. 세트피스의 모양과 배치를 계산해 개수만 가져오던 의존을 제거했다. 현행 생성은 일반 지역당 바닥 덱 목표를 15~20개 중 직접 뽑는다. `legacy_cleanup_generation_probe.gd`는 두 시드의 1·4·7지역 지형·적·게이트·골드·바닥 덱 배치가 현행 기준 해시와 일치하는지 검사한다.

0지역은 현재 건너뛰지만 향후 복귀 여부가 확정되지 않아 삭제하지 않았다. 0지역 보상용 region_zero_vault_presets라는 과거 이름은 일반 지역 금고 기능과 무관하다. 적·플레이어 그림의 DCSS vault_guard / vault_sentinel 등 원본 이름도 게임 자산 이름이므로 유지했다.

복원할 때는 태그에서 필요한 파일과 연결 코드를 함께 확인하고 현재 코드에 맞춰 다시 적용한다. 검색 파일 하나만 되돌리면 현재 분리된 카드 그룹화나 이름과 충돌할 수 있다. main 전체를 덮어쓰면 이후 변경이 사라지므로 기능 단위로 재적용한다. 보관용 코드 사본을 현행 작업 폴더에 추가하지 않는다.
