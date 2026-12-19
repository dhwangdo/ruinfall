# RUINFALL 배경 음악과 효과음

[효과음 검수표](SFX_CHECKLIST.html)를 로컬 브라우저에서 열면 음원을 듣고 판정과 메모를 CSV로 저장할 수 있다.

카드 발동음은 공격, 방어, 적에게 해로운 효과, 자신에게 이로운 효과 순으로 하나를 고른다. 연격은 타격마다 공격음만 내며 재생 배율이 1.00, 0.95, 1.03, 0.98 순으로 바뀐다. 강철의 폭풍 등 간접 피해에는 `enemy_hit.ogg`(-10dB)를 쓴다. 적의 공격은 완전히 막으면 방어 성공음, 체력이 깎이면 피격음만 난다. 예전 룰 카드음과 적의 공격 준비음은 비교용으로 남겨 둔다.

| 용도 | 파일 | 원음과 편집 | 게인 |
|---|---|---|---|
| 참격 S8 · 베기, 기초 연격 | `card_attack.ogg` | StarNinjas의 [Sword Attacks & Clashes](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes) 6번과 합성 마찰음에 B18을 겹침. B18은 Independent.nu의 [37 Hits/Punches](https://opengameart.org/content/37-hitspunches) 15번과 qubodup의 [Impact](https://opengameart.org/content/impact) 혼합 | −11~−4dB |
| 타격 T3 · 청동 철퇴, 무릎차기 | `card_impact.ogg` | 37 Hits/Punches 17번과 Impact를 섞은 B24에 합성 저음과 타격 질감 추가 | −11~−4dB |
| 마법 M8 · 광채, 유성우, 태양의 파편(파편마다) | `card_magic.ogg` | 직접 합성한 백색 광선에 71ms 뒤 적중음과 잔향을 겹침 | −11~−4dB |
| 방어 획득 C37 | `card_defense.ogg` | bart의 [Pings and Metal Filing Sounds](https://opengameart.org/content/31-pings-and-metal-filing-sounds) 26·12번과 합성 마찰음, 금속 잔향 | -8dB |
| 드로우·강화·룰 등과 적의 강화 시작 F52b | `card_buff.ogg` | F52b 중간 구간을 음높이 변화 없이 연장, 약 104ms부터 재생, -0.8반음 | -5dB |
| 적 약화 등 F52b | `card_skill.ogg` | 직접 합성한 원본, 재생 시 -2.3반음 | -6.5dB |
| 플레이어 피격 D12 | `player_hit.ogg` | Independent.nu의 [37 Hits/Punches](https://opengameart.org/content/37-hitspunches) 23번 편집 | -5dB |

참격·타격·마법은 한 타마다 실제로 줄어든 적 체력에 따라 게인을 조절한다. 피해 0은 −11dB, 6은 −6dB, 42 이상은 −4dB다. 연타나 광역 공격은 피해량을 합산하지 않는다. 110ms 안에 여러 타가 겹치면 새 타격의 진폭을 해당 구간 타수의 제곱근으로 나눈다. 설정의 효과음 음량은 별도로 적용한다.

게이트 개방 GT1(`gate_unlock.ogg`, 0.785초)은 [80 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx)의 lock_03과 [Metal and Wood](https://opengameart.org/content/100-cc0-metal-and-wood-sfx)의 metal_open_01을 편집했다. 잠금 해제음이 시작되고 139ms 뒤에 낮게 조정한 금속 빗장 소리를 겹쳤다. 두 음원은 CC0이다.

지도에서 줍기 U1(`pickup.ogg`, 0.271초)은 [Kenney의 Casino Audio](https://kenney.nl/assets/casino-audio)의 card-slide-7을 빠르게 재생하고 저음을 줄였다. 내려놓기 L3(`drop.ogg`, 0.184초)는 같은 묶음의 P1을 낮게 조정한 소리다. 두 원본은 CC0이다.

관문행 포탈 이동과 신뢰의 도약은 같은 `leap.ogg`로 착지한다. 충전은 기존 `portal_charge.ogg`를 쓰며 다음 지역으로 넘어갈 때는 착지음이 없다.

충전 중 입력을 놓으면 충전음을 끊고 C1(`portal_cancel.ogg`, 0.250초)을 한 번 재생한다. 충전음의 326~576ms 구간을 거꾸로 재생하면서 감쇠시켰다. 다시 충전하면 남은 취소음은 멈춘다. 충전 완료와 화면 전환에는 취소음을 붙이지 않는다.

여신상에 1~32번째로 부딪히면 벽 충돌음에 `statue_chip.ogg`를 겹친다. 최종 파괴음 앞부분 0.108초에서 저음을 줄이고 끝을 부드럽게 감쇠한 뒤 앞에 0.013초의 무음을 넣었다. 충돌할 때마다 여섯 가지 음높이를 순환하고, 파편음의 게인은 첫 충돌의 −20dB에서 32번째의 −15dB까지 올라간다. 33번째에는 파편음을 생략하고 돌이 갈라지는 충격음과 파편 소리, 짧은 종소리를 합성한 1.1초짜리 `statue_break.ogg`를 한 번 재생한다. 모두 효과음 음량 설정을 따른다.

제목 화면에서 탐험을 시작하거나 지역·안전구역 사이를 이동하면 1.5초 동안 두 곡을 크로스페이드한다. 전투에서 탐험으로 돌아올 때는 2초 동안 크로스페이드한다. 곡별 음량 보정에 이퀄 파워 곡선을 적용한다. 전환 중 이전 곡으로 돌아가면 재생 중인 곡을 그대로 살리고, 완전히 사라진 곡은 멈춘 위치에서 다음에 이어 듣는다. 패배와 제목 화면 복귀 시에는 화면이 어두워지는 속도에 맞춰 음악도 줄인다.

현재 사용하지 않는 `region_gong.ogg`는 cdiupe가 녹음한 [Gong.wav](https://freesound.org/people/cdiupe/sounds/112507/) ([CC0](https://creativecommons.org/publicdomain/zero/1.0/))의 고음질 MP3 미리듣기에서 한 타를 사용한다. 앞부분의 무음을 줄이고 음량과 끝부분의 페이드아웃을 조정해 6.8초 Ogg Vorbis로 변환했다.

적과 조우하는 순간 배경 음악을 멈추고 H13(`encounter.ogg`, 0.4초)을 한 번 재생한다. [VSCO 2 Community Edition](https://github.com/sgossner/VSCO-2-CE)의 독주·합주 바이올린과 비올라, 첼로(CC0)로 118ms 간격의 두 음을 반음 올라가게 배치했다. 두 음의 시작과 음높이를 유지하고 마지막 80ms 동안 잔향을 줄였다. 재생이 끝나고 [고정 대기 시간](GAME_DESIGN.md)이 지나면 전투 음악을 시작한다.

아래 효과음은 Freesound의 [CC0](https://creativecommons.org/publicdomain/zero/1.0/) 고음질 MP3 미리듣기에서 필요한 구간을 골라 음량을 조절하고 모노 Ogg Vorbis로 변환했다.

| 사용 장면 | 파일 | 원본과 제작자 | 길이 |
|---|---|---|---|
| 완전 방어 | `player_block.ogg` | [Sword Clash](https://freesound.org/people/loudernoises/sounds/334169/) · loudernoises | 0.517초 |
| 재련 | `forge.ogg` | [Forging very hot steel](https://freesound.org/people/ldezem/sounds/386120/) · ldezem | 0.75초 |
| 적 처치 | `enemy_death.ogg` | [monster_sound_medium_death.wav](https://freesound.org/people/Leadstarson/sounds/559621/) · Leadstarson | 0.845초 |
| 파일 재배치 CLEAR! | `pile_clear.ogg` | [Game Sound - Chime](https://freesound.org/people/gh0stfounder/sounds/853090/) · gh0stfounder | 0.52초 |
| 전투 주사위 굴림 | `dice_roll_1.ogg` ~ `dice_roll_3.ogg` | [20-Sided Die Rolled on Wood Table](https://freesound.org/people/aunrea/sounds/485944/) · aunrea | 각 0.32초 |
| 적의 디버프 부여 | `debuff.ogg` | [Power down - Rpg](https://freesound.org/people/colorsCrimsonTears/sounds/577960/) · colorsCrimsonTears | 0.412초 |

마법 저항으로 적의 디버프를 전부 막으면 R23(`magic_resist.ogg`, 0.400초)을 재생한다. 위의 완전 방어음 첫 부분에 Kenney의 [Impact Sounds](https://kenney.nl/assets/impact-sounds)와 [Interface Sounds](https://kenney.nl/assets/interface-sounds)의 유리음, [VCSL](https://github.com/sgossner/VCSL)의 유리잔 녹음을 겹쳤다. 각 CC0 원본의 음높이와 길이, 음량을 조정했다.

제목 화면에서 마우스나 방향키로 선택지를 옮기면 직접 합성한 T8(`title_move.ogg`, 587Hz, 0.103초)을 한 번 재생한다. 이어하기는 착지음만 생략한다. 탐험 시작·새 탐험·이어하기를 확정할 때는 원래 확인음(`title_enter.ogg`, 1.34초)이 끝나면 곧바로 E28(`title_fall.ogg`, 2초)이 이어진다. 하강은 확인음과 함께 시작한다. 이어하기는 [하강 마지막 감속](GAME_DESIGN.md)이 길어져도 낙하음 재생 속도를 유지한다. ZIP.Creates의 [wind 8](https://freesound.org/people/ZIP.Creates/sounds/726319/)(CC0) 두 구간과 합성 바람을 겹쳤다. 기존 E28보다 1.5반음 낮춰 다시 합성하되 하강 중 음높이가 내려가는 흐름과 착지 후 0.5초 동안 잦아드는 길이는 유지했다.

착지음 J44(`title_land.ogg`, 2.8초)는 지면에 닿는 순간 한 번 재생한다. 기본 시점은 E28 시작 1.5초 뒤이며 지도 준비가 늦으면 실제 착지에 맞춘다. [vestibule-door의 돌 충격음](https://freesound.org/people/vestibule-door/sounds/669719/)과 [pcmac의 점프 착지음](https://freesound.org/people/pcmac/sounds/464527/), [80 RPG SFX](https://opengameart.org/content/80-cc0-rpg-sfx)의 돌 녹음(CC0)에 합성 저음과 잔향을 추가하고 잔돌 소리를 좌우에 배치했다. 첫 충격에는 104Hz에서 57Hz로 낮아지는 저음과 배음을 더하고 고역을 눌렀다. 이 J19 음원에 [VCSL](https://github.com/sgossner/VCSL)의 큰북과 [rubberduck의 천둥](https://github.com/BrenoBertucci/Terrarium/blob/main/assets/audio/CREDITS.md)(CC0), 돌 충격음과 51Hz 저음, 긴 잔향을 더했다. 재생 게인은 −5.5dB다.

설정에서 효과음 음량을 확정할 때는 V2(`volume_commit`)를 재생한다. T8과 같은 음원을 메뉴 이동보다 5dB 높인 −2dB로 재생하며 사용자가 정한 효과음 음량을 적용한다.

변환에 성공하면 항상 변환기가 파괴되며 파괴소와 같은 `lightning.ogg`를 재생한다. 기존 `transmute.ogg`는 검수표에서만 비교한다.

주사위 효과음은 나무 탁자에서 20면체를 굴린 세 구간의 타격 간격을 줄여 기본 회전 시간에 맞췄다. 주사위 하나가 굴러가기 시작할 때마다 세 소리를 순서대로 번갈아 재생한다.

손패에 카드가 들어올 때와 카드 놓기, 덱 넣기·빼기에는 [Kenney의 Casino Audio](https://kenney.nl/assets/casino-audio) 중 card-place-1을 편집한 P1(`place.ogg`, 0.179초, CC0)을 같은 음량과 음높이로 재생한다. 여러 장을 뽑을 때는 드로우 연출 시작과 함께 P1을 재생하고, 마지막 타격음이 연출 안에 들어오도록 최대 75ms 간격으로 나눈다. 기본 속도에서 5장은 약 69ms, 6장은 약 62ms 간격이다.

전투 시작과 CLEAR 후에는 파일에 깔리는 카드마다 P1을 평소보다 4dB 낮게 재생한다. 카드가 닿을 때 타격음이 나도록 최대 59ms 먼저 시작한다. 배분 애니메이션을 생략할 때는 연속음도 생략한다.

내 턴과 적 턴이 시작될 때 모두 `turn_player.ogg`를 같은 음량과 음높이로 재생한다. 현재 쓰지 않는 기존 적 턴 시작음 N27(`turn_enemy.ogg`, 1.289초)은 [Versilian Community Sample Library](https://github.com/sgossner/VCSL)의 CC0 큰북과 팀파니에 합성 저음과 잔향을 더했다. N21의 두 타를 각각 1반음 낮추고 100ms 간격으로 배치했다.

턴 종료 또는 카드 사용 비용으로 손패를 버릴 때는 별도 소리를 내지 않는다. `discard.ogg`는 검수표에서 비교용으로만 재생한다.

정지음과 파일 복귀음은 직접 합성했다. 카드 마찰음 `pile_stop.ogg`(0.19초)는 시작 약 79ms 뒤에 ‘탁’ 소리가 가장 크다. 이 소리가 [마지막 카드의 제동 시점](GAME_DESIGN.md#전투와-카드)에 맞도록 재생을 미리 시작한다. 시간이 부족할 때는 앞부분만 건너뛰고 음높이와 재생 속도를 유지한다. 반동이 끝난 뒤 잠시 기다렸다가 CLEAR! 차임을 낸다. 멈출 카드가 없거나 동작 줄이기를 켜면 정지음과 대기를 생략한다. 카드가 날아갈 때 `pile_sweep.ogg`(0.17초), 첫 카드가 닿을 때 `pile_snap.ogg`(0.14초)를 한 번씩 재생한다. 동작 줄이기에서는 착지음만 재생한다.

지도 발소리 `footstep_1.ogg`부터 `footstep_4.ogg`까지는 HaelDB의 [Footsteps Leather, Cloth, Armor](https://opengameart.org/content/footsteps-leather-cloth-armor) (CC0) 중 천 신발 소리 네 가지를 편집해 음색과 음량을 조절했다. 한 걸음마다 순서대로 재생한다.

웹판의 제목 화면과 탐험, 전투 음악은 맵을 그리는 동안에도 브라우저가 직접 재생하도록 Web Audio 샘플을 사용한다. 이어 듣는 곡이 끝나면 다음 반복은 곡의 처음부터 시작한다. 약 18분 6초인 안전구역 곡은 메모리 사용량을 줄이기 위해 스트리밍한다. Windows와 Android는 모든 곡을 스트리밍한다.

파일은 `godot/assets/audio/`에 둔다. 배경 음악 13곡은 파일 처음부터 반복한다. Night Cave는 앞뒤 여백을 유지한 원본 MP3를 사용하고 나머지 12곡은 Ogg Vorbis를 사용한다. 제목 화면과 1·5지역은 기존 파일을 유지했다. 2·3·4·6·7지역과 안전구역, Decisions, Drums of the Deep, Magistar는 끝부분의 긴 무음과 잔향을 정리하고 박자와 음량에 맞춰 반복 경계를 편집했다. 2지역은 307.2초, 3지역은 93.6초, 4지역은 48초, 6지역은 약 205.71초, 7지역은 276초, 안전구역은 1085.5초마다 반복한다.

일반전은 첫 곡을 무작위로 정하고 Night Cave → Decisions → Drums of the Deep(B5) 순으로 순환한다. Decisions는 84초, Drums of the Deep은 약 163.14초마다 반복한다. 관문 보스전은 일반전 순서를 유지하고 Magistar(B6)를 매번 처음부터 재생한다. 전용 파일은 앞 구절의 합창을 잘라내고 첫 드럼 직전인 원곡 24.900초부터 52마디(약 157.975초)를 반복한다. 시작 5ms와 끝 85ms에 페이드를 적용했다.

## 저작자 표시가 필요한 곡

Music by Kevin MacLeod ([incompetech.com](https://incompetech.com/music/royalty-free/music.html)). Licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). 게임 설정의 크레딧 탭에도 저작자를 표시한다.

| 재생 위치 | 원곡 | ISRC | 파일 |
|---|---|---|---|
| 2지역 | [Dama-May](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Dama-May.mp3) | USUAN1200086 | region_2.ogg |
| 전투 | [Night Cave](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Night%20Cave.mp3) | USUAN1100446 | battle_night_cave.mp3 |
| 전투 | [Decisions](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Decisions.mp3) | USUAN1100756 | battle_decisions.ogg |
| 일반전 B5 | [Drums of the Deep](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1400021) | USUAN1400021 | battle_drums_of_the_deep.ogg |
| 관문 보스전 B6 | [Magistar](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1900003) | USUAN1900003 | battle_magistar.ogg |
| 안전구역 | [Tranquility Base](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100614) | USUAN1100614 | sanctuary.ogg |

## [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 곡

| 재생 위치 | 원문 | 등록자 | 파일 |
|---|---|---|---|
| 제목 화면 | [Exploration Theme](https://opengameart.org/content/exploration-theme) | Cleyton Kauffman | title.ogg |
| 1지역 | [Underwater Theme II](https://opengameart.org/content/underwater-theme-ii) | Cleyton Kauffman | region_1.ogg |
| 3지역 | [Desert theme](https://opengameart.org/content/desert-theme) | yd | region_3.ogg |
| 4지역 | [Crystal Cave (song18)](https://opengameart.org/content/crystal-cave-song18) | cynicmusic | region_4.ogg |
| 5지역 | [Rune Halls · 04 Goblin Tunnels](https://sheetwise.itch.io/rune-halls-bgm-loops) | Sheetwise Studio | region_5.ogg |
| 6지역 | [I swear I saw it - background track](https://opengameart.org/content/i-swear-i-saw-it-background-track) | yd | region_6.ogg |
| 7지역 | [Cave Theme](https://opengameart.org/content/cave-theme) | HaelDB | region_7.ogg |

제목 화면에서 재생하는 곡은 원본 배포 파일의 `Exploration Theme.ogg`이다. 1지역은 원본 WAV에서 반복되는 배경음과 튀는 고음을 줄인 B 믹스를 바탕으로, 도드라지는 음을 부드럽게 하고 잔향을 더했다. 음량은 B 믹스보다 약 1.6dB 낮춰 Ogg Vorbis로 변환했다. 5지역 곡은 Rune Halls WAV 팩의 `04 Goblin Tunnels - 96bpm - G minor.wav`를 Ogg Vorbis로 변환했다. 3·4·6·7지역은 반복 경계를 편집했다. Godot 가져오기 설정에서 반복 재생을 켜고 `game_audio.gd`에서 곡별 음량을 보정한다.
