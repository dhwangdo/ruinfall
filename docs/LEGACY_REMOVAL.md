# 2026-12-01 레거시 정리

복원 기준은 태그 `before-legacy-cleanup-2026-12-01`이 가리키는 커밋 `0a769ff`다. 이 시점은 당시 카드·덱 개편과 설정 정리를 포함한다.

| 삭제 대상 | 정리 전 구현 위치 | 현재 대체·보존 부분 |
| --- | --- | --- |
| 지도 검색 | map_search_panel.gd, map_search_rules.gd, map_search_tile.gd, map_search_region_minimap.gd | 카드 그룹화는 card_grouping.gd로 분리. 지도 덱 미리보기는 유지 |
| 미니맵 | map_minimap.gd, main.gd의 설정·생성·갱신·이벤트 | 현행 지도와 휠/핀치 확대 유지 |
| 옛 덱 금고·세트피스 | map_rules.gd와 map_generation_rules.gd의 사전 배치, 발견·개방 기록, 금고 아이콘과 future_vault.gdshader | 바닥 덱·미래에서 온 선물 에디션·0지역 덱 보상 유지 |
| 중단된 상점·피 상점 배치 | map_generation_rules.gd의 0개 배치 항목과 지도 명칭 | 시드 결과를 유지하는 예약 난수 소비 9회 유지 |
| 클래식 외 HUD 테마 | map_hud_style.gd의 obsidian_glass / iron_engrave / monolith_flat / dungeon_stone 분기와 전용 생성기 | 클래식 스타일 유지 |
| 당시 게이트 호버 설명 | map_view.gd의 게이트 호버 신호와 main.gd의 툴팁 | 이후 복원됐다. 적 처치 게이트는 툴팁에 대상 적과 승리 문양을 표시하고 지도에서 바로 열며, 구 카드 제출 선택지에서만 상호작용 창을 사용한다. |

정리 당시 일반 바닥 덱의 기존 밀도를 보존하기 위해 `FLOOR_DECK_COUNT_BONUS = 2`를 사용했다. 세트피스의 모양과 배치를 계산해 개수만 가져오던 의존을 제거했다. 현행 생성은 일반 지역당 바닥 덱 목표를 15~20개 중 직접 뽑는다. `legacy_cleanup_generation_probe.gd`는 두 시드의 1·4·7지역 지형·적·게이트·골드·바닥 덱 배치가 현행 기준 해시와 일치하는지 검사한다.

0지역은 현재 건너뛰지만 향후 복귀 여부가 확정되지 않아 삭제하지 않았다. 0지역 보상용 region_zero_vault_presets라는 과거 이름은 일반 지역 금고 기능과 무관하다. 적·플레이어 그림의 DCSS vault_guard / vault_sentinel 등 원본 이름도 게임 자산 이름이므로 유지했다.

복원할 때는 태그에서 필요한 파일과 연결 코드를 함께 확인하고 현재 코드에 맞춰 다시 적용한다. 검색 파일 하나만 되돌리면 현재 분리된 카드 그룹화나 이름과 충돌할 수 있다. main 전체를 덮어쓰면 이후 변경이 사라지므로 기능 단위로 재적용한다. 보관용 코드 사본을 현행 작업 폴더에 추가하지 않는다.
