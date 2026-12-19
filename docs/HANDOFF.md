# RUINFALL 개발 인수인계

2026-12-19 작업 트리 기준. 웹·Android·Windows는 같은 [Godot 프로젝트](../godot/README.md)를 사용한다. 규칙은 [게임 설계](GAME_DESIGN.md), 구현과 검사 방법은 [코드 안내](CODE_GUIDE.md)에서 확인한다.

## 최근 변경과 확인 범위

- [2지역 편성](GAME_DESIGN.md#진행과-지도)에서 봉인 파수꾼을 삭제하고 기존 지도 조우를 대체했다. Godot 4.7.2에서 `enemy_pattern_latest`, `enemy_pattern_rework`, `enemy_tile_art`, `battle_enemy_phases`, `map_gate`, `battle_animation_speed`, `battle_editions_rework`가 통과했다.

- [발견 덱](GAME_DESIGN.md#발견-덱의-카드-구성)의 일반 카드 비율을 높이고 룰 카드 중복을 막았다. Godot 4.7.2에서 생성 스크립트 2개 검사와 `deck_filler_bag`, `special_card_deck_weights`, `deck_card_variety`, `deck_generation_shape`, `deck_generation_editions`, `map_floor_deck_generation`, `deck_startup`, `map_deck_preview`가 통과했다.

- [웹 배경 음악](MUSIC.md)의 반복·복귀 시 무음을 수정했다. Godot 4.7.2 웹 디버그 빌드와 Chrome에서 5지역 곡(20초)을 18.8초부터 반복한 뒤 1지역을 거쳐 돌아오면 23.84초부터 재생을 시도해 무음이 되는 현상을 재현했다. 수정 후 반복 시작과 지역 복귀 시 브라우저 오디오 신호를 확인했다. `game_audio_probe.gd`도 통과했다.

- 청동 철퇴의 재련 조건과 [사기 주사위 룰 카드](GAME_DESIGN.md#주사위-카드)의 등급을 조정했다. Godot 4.7.2에서 `card_consistency`, `dice_cards`, `map_deck_preview`, `special_card_deck_weights`와 그래픽 모드 `rounded_ui`가 통과했다.

- **인벤토리·덱·바닥**의 [행 배경](CODE_GUIDE.md#둥근-모서리-그리기와-검사)을 더 어둡고 투명하게 조정했다. 지도 위 배경막은 유지했다. 지도와 덱 편집에서 빈 슬롯과 책갈피에 부드러운 안쪽 그림자를 넣었다. 인벤토리·덱·바닥의 카드 간격을 동일하게 넓히고 1280px 화면에서 인벤토리 12칸이 모두 보이도록 왼쪽 제목 영역을 줄였다. [간소화 카드의 일반 테두리](GAME_DESIGN.md#카드-표시)를 밝게 하고 큰 카드의 색은 유지했다. 간격 통일 전 Godot 4.7.2에서 `deck_startup`, `map_deck_preview`와 그래픽 모드 `rounded_ui`가 통과했다. 인벤토리와 지도 덱 미리보기 캡처에서 카드 묶음과 각 행의 네 모서리를 확인했다. 간격 통일 후 인벤토리와 덱 세 줄, 바닥에서 실제 간격과 인벤토리 12칸 표시를 확인했다. 이전 검사에서 큰 희귀 카드의 금색 픽셀 확인에 실패했던 `rounded_ui`도 이번 재검사에서 통과했다.

- 주사위가 [버프 칸에 착지](GAME_DESIGN.md#주사위-카드)하기 전에 눈이 보이던 문제를 고치고 굴림 연출의 건너뛰기 버튼을 제거했다. Godot 4.7.2에서 `main.gd` 구문 검사와 `battle_dice_presentation`이 통과했다.
- **[주사위 카드](GAME_DESIGN.md#주사위-카드)**에서 주사위 강타를 무작위 생성으로 바꾸고 황금 주사위의 생성 효과와 행운의 숫자 카드를 제거했다. [이전 저장 처리](CODE_GUIDE.md#이전-저장의-카드와-에디션)도 반영했다. Godot 4.7.2에서 `main.gd` 구문 검사, `dice_cards`, `multi_cast`, `card_rebalance`, `battle_dice_presentation`, `card_consistency`, `battle_editions_rework`, `deck_startup`, `battle_hand_input`, `special_card_deck_weights`, `game_audio`와 그래픽 모드 `rounded_ui`가 통과했다. 이후 투척 도끼와 행운의 방패(옛 십이각 방패)를 무작위 생성으로 바꾸고 보물 주머니의 생성 개수를 줄였다. `main.gd` 구문 검사, `dice_cards`, `multi_cast`, `card_rebalance`, `card_consistency`, `deck_startup`, `map_gate`, `gate_region_proof`, `battle_dice_presentation`, 그래픽 모드 `rounded_ui`가 통과했다. 두 차례 모두 변경한 카드의 본문과 선택·겹침·회전·드래그 복사본·축소·묶음의 네 모서리를 기본 배율과 2배에서 확인했다.

- **[태양의 파편](GAME_DESIGN.md#카드-효과)**을 전체 약화·취약 부여에서 무작위 체력 상실로 변경했다. Godot 4.7.2에서 `main.gd` 구문 검사, `permanent_cards`, `deck_startup`, `card_consistency`, `multi_cast`, `battle_status_rework`, `card_rebalance`, `combat_feedback`과 그래픽 모드 `rounded_ui`가 통과했다. 기본 배율과 2배에서 본문 줄바꿈과 선택·회전·드래그 복사본·축소·묶음의 네 모서리를 확인했다. 이후 파편마다 광채와 같은 [마법 공격음](MUSIC.md)을 적용하고 `main.gd` 구문 검사와 `game_audio`, `combat_feedback`, `permanent_cards`를 다시 통과했다.

- **영구 소멸 카드**에 공격 카드와 구별되는 [재와 불씨 배색](GAME_DESIGN.md#카드-표시)을 적용했다. Godot 4.7.2에서 `main.gd` 구문 검사, `deck_startup`, `permanent_cards`, `event_card_art`와 그래픽 모드 `rounded_ui`가 통과했다. 베기와 태양의 파편을 나란히 비교하고 선택·겹침·회전·드래그 복사본·지도 축소 상태의 네 모서리를 기본 배율과 2배에서 확인했다.

- **자동 검사**를 [작업 완료 절차](../AGENTS.md#작업-완료-전-필수-검사)에 추가했다. [검사기 사용법](CODE_GUIDE.md#작업-완료-전-자동-검사)에서 오류와 검토 후보를 구분한다. 임시 프로젝트로 원본 누락, 깨진 링크와 제목 앵커, 누락된 리소스, 수정 후 재검사를 확인했다.

- **자산 정리**에서 사용하지 않는 글꼴과 그림, 원본이 없는 UID를 제거했다. 첫 정리 전후에 Web PCK를 비교했다. 이어서 게이트·덱 대체 그림 3개와 해당 `.import`를 제거한 뒤 `main.gd` 검사와 `map_gate`, `map_deck_preview`가 통과했다. 자동 검사에서 오류와 미사용 자산 후보는 모두 0개였다. [제거 목록과 복원 기준](LEGACY_REMOVAL.md#2026-12-19-자산-정리)
- **전투 연출**에서 첫 셔플과 리셔플의 배분 순서를 맞추고 파일 이동 후 드러나는 카드의 뒤집기를 추가했다. 리셔플 직전 카드가 손패를 향해 가속하다 급정지하도록 바꾼 뒤 `battle_animation_speed`와 `rounded_ui` 검사를 통과했다. [효과음 문서](MUSIC.md)와 [셔플 구현](CODE_GUIDE.md#첫-셔플과-리셔플)을 참고한다.
- **카드와 저장**에서 회피의 비용과 방어를 바꾸고 별 획득을 없앴다. 이전 저장도 갱신한다. 초신성·진압처럼 이름을 재사용한 카드는 효과 ID를 함께 확인한다. [시작 덱](GAME_DESIGN.md#덱-생성-및-편집) · [저장 변환표](CODE_GUIDE.md#이전-저장의-카드와-에디션) · [주사위 규칙](GAME_DESIGN.md#주사위-카드) · [에디션 추첨](GAME_DESIGN.md#덱-용량과-에디션)

### 첫 자산 정리 후 검사

Godot 4.7.2에서 `main.gd` 구문 검사와 아래 헤드리스 probe 14종이 통과했다. 이름은 `godot/tests/<이름>_probe.gd`에 대응한다.

| 범위 | 검사 |
| --- | --- |
| 카드·덱·저장 | `card_consistency`, `rare_legendary`, `deck_startup`, `basic_defense_rework` |
| 그림·전투 표시 | `enemy_tile_art`, `event_card_art`, `battle_indicator_badge`, `battle_player_effect_tooltips` |
| 화면·지도 | `settings_layout`, `title_screen`, `location_title`, `region_exit` |
| 소리·전투 효과 | `game_audio`, `combat_feedback` |

### 정리 전 검사 기록

회피 변경 때 `main.gd`, `basic_defense_rework`, `deck_startup`, `deck_card_variety`, `card_consistency`, `card_rebalance`, `defense_cards`와 그래픽 모드 `rounded_ui`가 통과했다. 앞선 카드·덱·연출 변경 때는 다음 헤드리스 검사 17종이 통과했다.

| 범위 | 검사 |
| --- | --- |
| 시작 덱·생성·지도 미리보기 | `deck_startup`, `deck_card_variety`, `deck_generation_editions`, `map_deck_preview` |
| 카드·저장·주사위 | `card_rebalance`, `card_consistency`, `card_feedback`, `dice_cards`, `battle_editions_rework` |
| 연출·입력·소리 | `battle_animation_speed`, `battle_hand_input`, `battle_play_queue`, `game_audio` |
| 이벤트 카드·열쇠·게이트 | `event_cards`, `smuggle_input`, `gate_key`, `map_gate` |

## 미완료 사항

- 진짜 버리기·알과 그 밖의 디버그 전용 이벤트 카드는 일반 탐험 획득처가 미정이다. 알의 부화 결과와 만화경의 변경 조건도 임시다. [이벤트 카드](GAME_DESIGN.md#이벤트-카드)
- 0지역은 건너뛰며 복귀 여부는 미정이다. [보존한 구현](LEGACY_REMOVAL.md#2026-12-01-기능-정리)
- 애니메이션 툴팁은 비활성화 상태다. 프리뷰 스크립트는 카드 검사에서 사용한다. [카드 미리보기](CODE_GUIDE.md#카드-미리보기와-드로우)

## 이전 변경과 참고 위치

- 2026-12-18에 카드 이름과 전설 카드 효과를 조정했다. [카드 목록](../godot/scripts/card_catalog.gd) · [전설 카드](GAME_DESIGN.md#희귀-카드와-전설-카드) · [관문 축복](GAME_DESIGN.md#관문-축복)
- 금실의 방을 제거하고 포탈 충전과 게이트 개방 연출을 바꿨다. 기존 저장의 금실의 방은 바닥으로 남으며 이미 얻은 보상은 유지한다. [포탈과 관문](GAME_DESIGN.md#포탈과-관문) · [게이트와 설정](GAME_DESIGN.md#게이트와-설정)
- 지역별 적 편성, 지도 생성과 시야 처리는 [진행과 지도](GAME_DESIGN.md#진행과-지도), [지도 구현](CODE_GUIDE.md#지도-흐름), [성능 측정 기록](MAP_RENDERING_AUDIT.md)에서 확인한다.
- 덱 분포와 편집 규칙은 [발견 덱 구성](GAME_DESIGN.md#발견-덱의-카드-구성)과 [소지 한도와 덱 편집](GAME_DESIGN.md#소지-한도와-덱-편집)에 정리했다. 모델을 바꾸면 [생성 표와 검사](CODE_GUIDE.md#덱-생성과-시작-상태)를 함께 확인한다.

## 실행과 작업 절차

[실행과 배포](../godot/README.md) · [배포 워크플로](../.github/workflows/deploy-pages.yml) · [작업 완료 전 필수 검사](../AGENTS.md#작업-완료-전-필수-검사)
