# RUINFALL 개발 인수인계

2026-12-17에 Godot 코드와 배포 설정을 대조했다.

## 현재 기준

- 2026-12-18에 [카드 36종](../godot/scripts/card_catalog.gd)의 이름을 변경했다. 싹쓸이는 원래 이름인 뽑아내기로 되돌렸다. [저장 복원](../godot/scripts/run_save.gd)은 이전 이름과 효과를 함께 확인해 유리 방패와 철벽처럼 같은 효과를 쓰는 카드도 구분한다. 쌍성계와 점성술까지 반영한 뒤 Godot 4.7.2에서 `main.gd` 검사와 `card_rebalance`, `card_consistency`, `dice_cards`, `map_deck_preview`, `deck_startup` probe가 통과했다. 앞선 변경에서 `battle_status_rework`, `defense_cards`, `multi_cast`, `battle_file_choice_input`, `legacy_cleanup_generation`, `deck_card_variety`, `gate_region_proof`, `map_gate`, `rare_legendary`, `true_discard`, `battle_editions_rework`, `battle_player_effect_tooltips`, `blessing`, `battle_indicator_badge`, `special_card_deck_weights`, `permanent_cards`도 통과했다.
- 1~6지역 관문에 [축복 73종](GAME_DESIGN.md#관문-축복)을 추가했다. 제단에 인접하면 후보를 동시에 비교하고 1초간 눌러 선택한다. [축복 검사](../godot/tests/blessing_probe.gd)에서 시드별 추첨과 선택 전후 이어하기, 전투·덱·지도 효과를 확인한다.
- 2026-12-18에 [전설 카드 6종](GAME_DESIGN.md#희귀-카드와-전설-카드)을 개편했다. 레오는 다음 카드 1회 추가 발동과 드로우 1장을 제공하고, 피닉스는 발동한 횟수만큼 부활 기회를 준다. 기존 저장에서 레오·크럭스·비르고·피닉스의 옛 효과 구조만 갱신한다. 이미 보유한 벨라·에리다누스의 비용은 유지한다. Godot 4.7.2에서 `main.gd` 검사와 `rare_legendary`, `multi_cast`, `egg`, `card_consistency`, `card_rebalance`, `card_use`, `card_feedback`, `permanent_cards`, `dice_cards`, `battle_editions_rework`, `battle_indicator_badge`, `battle_status_rework`, `battle_status_queue`, `battle_play_queue`, `battle_play_queue_pointer` probe가 통과했다.
- 2026-12-18에 포탈과 신뢰의 도약에서 충전 입자를 없애고 포탈 주변만 은은하게 밝아지도록 바꿨다. 두 지형 모두 진행 바가 보이고 마지막 0.4초에만 지도가 좌우로 1픽셀씩 흔들린다. Godot 4.7.2에서 `main.gd` 검사와 `region_exit`, `terrain_collision`, `location_title` probe가 통과했다.
- 2026-12-18에 사냥 일지·대본·천재의 발명품·밀수·만화경을 디버그 특별 카드 목록과 ALL 덱에 추가했다. 만화경은 임시로 파일 사이를 이동할 때 효과 5개를 다시 뽑는다. 밀수는 손패 자리에서 인벤토리 카드 한 장을 고른다. Godot 4.7.2에서 `main.gd` 검사와 `event_cards`, `smuggle_input`, `event_card_art`, `card_consistency`, `card_feedback`, `egg`, `true_discard`, `permanent_cards`, `battle_editions_rework`, `battle_file_choice_input`, `battle_keyboard_grace`, `battle_play_queue`, `enemy_pattern_latest`, `touch_tooltip`, `battle_player_effect_tooltips` probe가 통과했다. [카드 효과와 저장 검사](../godot/tests/event_cards_probe.gd) · [밀수 입력 검사](../godot/tests/smuggle_input_probe.gd)
- 2026-12-18에 디버그용 이벤트 카드 알을 추가했다. 앞면으로 덮인 채 누적 10턴을 마치면 임시로 전설 8종 중 한 장이 된다. Godot 4.7.2에서 `main.gd` 검사와 `egg`, `event_card_art`, `rare_legendary`, `battle_editions_rework`, `card_consistency`, `true_discard` probe가 통과했다. [알 부화와 피닉스 소모 검사](../godot/tests/egg_probe.gd)
- 2026-12-18에 이벤트 카드 진짜 버리기를 추가했다. 일반 탐험 획득처는 미정이며 디버그 특별 카드 목록과 ALL 덱에서 시험한다. Godot 4.7.2에서 `main.gd` 검사와 `true_discard`, `event_card_art`, `card_feedback`, `card_consistency`, `battle_file_choice_input`, `battle_editions_rework`, `permanent_cards` probe가 통과했다. [추출·승리 저장·다시 줍기 검사](../godot/tests/true_discard_probe.gd)
- 1~3지역은 각각 고정 편성 6종과 조합용 6종을 사용한다. 자체 편성에는 지역 배율을 적용하지 않는다. 4~7지역은 1지역 편성을 재사용하고 지역 배율을 적용한다. [지역별 적 구성](GAME_DESIGN.md#진행과-지도)
- `godot/`의 Godot 4 프로젝트에서 웹판, Android APK, Windows EXE를 내보낸다. 이전 React/Electron 구현과 포팅 기록은 `legacy-web-archive` Git 태그에 보존되어 있다.
- 새 탐험은 무작위 외형으로 1지역에서 바로 시작한다. 시작점 오른쪽 바닥에 놓인 전신거울에 부딪히면 외형이 바뀐다. 일반 벽과 거울에 부딪혀도 턴은 지나가지 않는다. 시작 덱은 용량 20에 12장이다. 시작 전용 기초 카드인 수비와 기초 연격은 각 3장, 베기와 회피는 각 2장이다. 베기는 피해 6과 카드 1장 뽑기를 제공한다. 태양의 파편 2장도 함께 받는다. 시작 최대 체력은 70이다. 모든 지역에서 진입 시 비탄을 지급하지 않는다. 0지역 구현은 보존돼 있다.
- 일반 이벤트는 지역마다 변환기·수은의 호수·양자택일의 방 중 두 종류다. 시간의 방·25택 1의 방·거울 방은 탐험당 하나씩 배정한다. 거울 방에서 반사상을 주워 물건 하나 또는 덱 한 개를 복제할 수 있다.
- 2026-12-18에 금실의 방을 제거했다. 기존 저장에서 방은 일반 바닥으로 남고 이미 획득한 보상은 유지한다. 게이트는 문틀을 남기고 두 문짝이 안으로 열리며 [CC0 자물쇠 효과음](MUSIC.md)이 난다. Godot 4.7.2에서 스크립트 검사와 `legacy_cleanup_generation`, `side_rooms`, `gate_region_proof`, `gate_key`, `game_audio`, `map_render_performance`, `touch_tooltip` 검사를 통과했다.
- 일반 지역의 바닥 덱 배치 목표는 지역당 15~20개다. 파괴소는 지역당 6개를 배치한다. 골드는 일시 중지했고 특수 지형과 시간의 방은 무료로 이용한다. 바닥 덱은 목표의 약 70%를 전투 깊이 1~4의 갈림길 위주로 분산한다. 발견 덱에서는 기초 카드를 빼고 영구 소멸 등급을 생성하지 않는다. 희귀 슬롯을 제외한 자리를 특별 카드로 평균 40% 채운다. 단일 카드 덱을 제외하면 특별 카드의 목표 평균 종류 수는 에디션 적용 후 덱 용량의 ⅕이다. 소수 부분만 확률적으로 반올림한다. 특별 카드 장수와 후보 수가 상한이며, 1.33배 가방에서 사본을 뽑는다. 유리 기사는 1지역 조우 풀에 남고 유리 벌떼는 신규 생성에서 제외했다. 최대 엔트로피 모델에서 에디션 예산 평균은 `0.3 × 지역`이다. 전체 희귀 슬롯 평균은 1지역 1.25칸에서 지역당 0.5칸씩, 표준편차는 0.55칸에서 지역당 0.05칸씩 증가한다. 스티커와 전용 지형·카드·에디션을 제거했다. 구버전 저장은 불러올 때 정리한다. [게임 규칙](GAME_DESIGN.md)
- 일반 모드의 덱 소지 한도는 3개이고 인벤토리는 카드와 소모품을 합쳐 12칸이다. 지도 덱 미리보기는 실제 시야 기록 `directly_seen`으로 내용을 공개한다. 미리보기는 일반 빈 슬롯을 숨기고 빈 희귀 슬롯을 보여준다. 카드 설명의 별도 키워드 툴팁은 지도 덱 미리보기에서 비활성화한다.
- 일반 에디션은 1티어 8종, 2티어 7종, 3티어 8종이다. 추가 솔리테어 행동·자동망치·날카로운 빛·갬빗·순환의 두 티어는 한 덱에 겹치지 않는다. 매복·별의 결계·역행·일식·윤회를 추가했다. 일식은 턴마다 원하는 파일에서 총 4장을 뽑는다. [전투와 카드](GAME_DESIGN.md#전투와-카드)
- 리사이클은 전투에서 처음 쓰는 영구 소멸 카드의 덱 원본을 보존한다. 철의 노래의 기본 방어는 발동당 5다. 안전책은 기본 방어 5를 얻고 5+ 주사위를 소모하면 5를 더 얻는다. 주사위는 기본 6개, 큰 주머니 적용 시 10개까지 보유한다. 첫 손패를 뽑을 때 오프닝 롤 처리 후 큰 주머니는 주사위 3개, 아르카나는 5개를 굴려 얻는다. 과감한 회피는 0코스트다. 주사위와 에디션의 상세 규칙은 카드 카탈로그와 전투 규칙에서 관리한다. [Godot 코드 안내](CODE_GUIDE.md)
- 1~7지역에는 좌우 외곽과 하단에 관문행 포탈을 하나씩 두며 포탈 중심끼리 가로로 최소 40칸을 띄운다. 방 입구는 한 칸이며 포탈 바로 아래 가로 세 칸의 어두운 바닥에 승리 문양을 표시한다. 0승부터 3승마다 포탈 세 개와 파괴소가 함께 열린다. 포탈 카드 보상은 없다. 관문행·다음 지역행·시간의 방 귀환 포탈과 신뢰의 도약은 인접한 칸에서 그쪽 방향키나 대상을 1초간 눌러 사용한다. 길잡이·파괴소·변환기·우물·시간의 방 입구는 충돌 즉시 작동한다. 번개가 떨어지는 칸에 서 있으면 체력을 5 잃으며 사망할 수 있다. 포탈이 열린 뒤 전투를 실제로 시작하면 닫히고, 마지막 조우를 이기면 승수에 관계없이 승리 문양이 모두 켜져 포탈과 파괴소가 열린다. 길잡이는 세 방의 내부와 둘레 벽, 입구 한 칸을 밝힌다.
- 관문은 폭 5칸인 마름모 섬 둘을 가로 3칸 다리로 잇는다. 다리 중앙에는 2지역에서 사형집행인·사슬에 묶인 용·폭군 중 하나가, 3지역에서 쌍왕·황금 갑주·좌초한 레비아탄 중 하나가 등장한다. 포탈을 타고 관문에 도착하면 보스의 정체와 편성을 확인할 수 있다. 승리하면 오른쪽 섬에서 최대 체력 증가 없이 한 번 완전히 회복할 수 있다. 왼쪽 섬 가운데 3×3에서 덱을 자유롭게 편집한다. 왼쪽 섬 위쪽 끝의 우물은 완전 회복 후 초과분의 20%를 버림해 최대 체력에 더하고 늘어난 만큼 채운다. 양자택일의 방 작은 우물은 최대 체력의 20%만 버림해 회복한다. 관문 안팎은 서로 가린다.
- 1~7지역마다 빈 바닥 두 곳에 이벤트 카드 열쇠를 1장씩 놓는다. 1~3지역의 새 게이트는 열쇠 한 장으로 연다. 선택한 게이트의 나무문은 열쇠가 있을 때만 밝아진다. 열쇠 없이 바로 옆에서 문을 누르거나 문 쪽 방향키를 새로 누르면 벽에 부딪힐 때처럼 튕기고 턴은 지나가지 않는다. `gate_region_proof`에서 인접 충돌과 원거리 입력을 확인했다. 아이콘은 따로 띄우지 않는다. 문 앞에서 개방할 때 인벤토리, 소지 덱 순으로 한 장만 소모한다. 이전 저장의 기존 게이트는 원래 조건을 유지한다. 2026-12-18에 열쇠의 전투 효과를 비용 0으로 체력 50 이하인 적 하나를 즉시 처치하는 것으로 바꿨다. 영구 소멸은 유지한다. `main.gd` 검사와 `gate_key`, `map_gate`, `permanent_cards`, `event_cards`, `event_card_art`, `battle_play_queue`, `battle_keyboard_grace`, `card_consistency` probe가 통과했다.
- 웹에서는 1지역을 먼저 생성하고 2~7지역 생성을 프레임에 나누어 처리한다. 완성된 지역만 지도에 합친다. 적 배치의 연결 구역 재계산 범위와 지도 안개 마스크 범위를 줄였고, 핑은 오버레이만 갱신한다. [지도 성능·타일 점검](MAP_RENDERING_AUDIT.md)
- 게임은 검은 바탕에 희미한 별 네 개가 깜빡이는 제목 화면에서 시작한다. 이어하기는 저장을 복원하고 플레이 중 F5로 다시 불러올 때만 제목을 건너뛴다. 런 중 `포기하기`(지도·전투 HUD 또는 R 길게 누르기)를 완료하면 저장을 지우고 페이드 전환과 함께 제목 화면으로 돌아간다. 제목과 지도는 설정과 단축키 탭이 있는 같은 창을 쓴다. 전투에는 보유 덱 중 첫 번째 덱을 사용한다. 전투 연출 속도, 효과음과 배경 음악 음량을 설정할 수 있다. 제목 화면과 1~7지역 탐험, 관문(안전구역 포함), 전투에 [배경 음악](MUSIC.md)을 쓴다. 전투 시작 시 기본 별은 없고, 매 턴 임시 별 2개를 받는다. 애니메이션 툴팁 기능은 일시적으로 비활성화했다. 속도는 보통 1배, 빠르게 1.5배, 매우 빠르게 2배다. 숫자키 입력 유예는 300ms다. 설정은 `user://settings.cfg`, 진행은 `user://run_state.save`에 저장한다.
- 지도 검색·미니맵·옛 덱 금고와 세트피스·중단된 상점 배치·클래식 외 HUD 테마와 미사용 모달 서비스 스크립트(`sticker_service_controller.gd` 등 4개)·파괴소 모달을 정리했다. 기능별 복원 기준은 정리 기록에 있다. [레거시 정리 기록](LEGACY_REMOVAL.md)

## 실행·배포

- 배포에 쓰는 Godot 버전은 4.7.2다. Windows에서 `godot/Run RUINFALL.cmd`로 실행하고 `godot/Export Windows.cmd`로 EXE를 내보낸다. [Godot 실행·내보내기 안내](../godot/README.md)
- `main`의 배포 워크플로는 같은 커밋에서 세 플랫폼을 빌드한다. 웹판을 GitHub Pages에 배포하고, 웹 배포 및 두 설치 빌드가 성공하면 Android APK와 Windows EXE를 GitHub Releases에 올린다. [배포 설정](../.github/workflows/deploy-pages.yml) · [공개 웹판](https://dhwangdo.github.io/ruinfall/) · [최신 릴리스](https://github.com/dhwangdo/ruinfall/releases/latest)

## 작업 원칙

- 규칙·입력·화면 코드는 `godot/scripts/`, 장면은 `godot/scenes/`, 자산은 `godot/assets/`에서 확인한다. 문서와 구현이 다르면 Godot 코드를 기준으로 문서를 고친다.
- `godot/tests/*_probe.gd`는 독립 검사다. 작업 범위에 해당하는 probe를 실행하고 그 실행 결과를 기록한다.
- 기존 작업 트리 변경을 보존하고, 사용자가 명시적으로 요청했을 때 커밋하거나 push한다. [저장소 작업 지침](../AGENTS.md)
