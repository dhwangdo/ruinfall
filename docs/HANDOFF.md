# RUINFALL 개발 인수인계

2026-12-19 작업 트리 기준. 웹·Android·Windows는 같은 [Godot 프로젝트](../godot/README.md)를 사용한다. 규칙은 [게임 설계](GAME_DESIGN.md), 구현과 검사 방법은 [코드 안내](CODE_GUIDE.md)에서 확인한다.

## 최근 변경과 확인 범위

- **자동 검사**를 [작업 완료 절차](../AGENTS.md#작업-완료-전-필수-검사)에 추가했다. [검사기 사용법](CODE_GUIDE.md#작업-완료-전-자동-검사)에서 오류와 검토 후보를 구분한다. 임시 프로젝트로 원본 누락, 깨진 링크와 제목 앵커, 누락된 리소스, 수정 후 재검사를 확인했다.

- **자산 정리**에서 사용하지 않는 글꼴과 그림, 원본이 없는 UID를 제거했다. 첫 정리 전후에 Web PCK를 비교했다. 이어서 게이트·덱 대체 그림 3개와 해당 `.import`를 제거한 뒤 `main.gd` 검사와 `map_gate`, `map_deck_preview`가 통과했다. 자동 검사에서 오류와 미사용 자산 후보는 모두 0개였다. [제거 목록과 복원 기준](LEGACY_REMOVAL.md#2026-12-19-자산-정리)
- **전투 연출**에서 첫 셔플과 리셔플의 배분 순서를 맞추고 파일 이동 후 드러나는 카드의 뒤집기를 추가했다. 턴 시작음과 카드 이동음은 [효과음 문서](MUSIC.md), 배분 순서는 [셔플 구현](CODE_GUIDE.md#첫-셔플과-리셔플)을 따른다.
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
