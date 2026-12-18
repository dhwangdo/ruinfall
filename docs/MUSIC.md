# RUINFALL 배경 음악과 효과음

[효과음 검수표](SFX_CHECKLIST.html)를 로컬 브라우저에서 열면 음원을 듣고 판정과 메모를 CSV로 저장할 수 있다.

카드 발동음은 공격, 방어, 적에게 해로운 효과, 자신에게 이로운 효과 순으로 하나를 고른다. 연격은 타격마다 공격음만 내며 재생 배율이 1.00, 0.95, 1.03, 0.98 순으로 바뀐다. 강철의 폭풍 등 간접 피해에는 `enemy_hit.ogg`(-10dB)를 쓴다. 적의 공격은 완전히 막으면 방어 성공음, 체력이 깎이면 피격음만 난다. 예전 룰 카드음과 적의 공격 준비음은 비교용으로 남겨 둔다.

| 용도 | 파일 | 원음과 편집 | 게인 |
|---|---|---|---|
| 참격 S8 · 베기, 기초 연격 | `card_attack.ogg` | StarNinjas의 [Sword Attacks & Clashes](https://opengameart.org/content/20-sword-sound-effects-attacks-and-clashes) 6번과 합성 마찰음에 B18을 겹침. B18은 Independent.nu의 [37 Hits/Punches](https://opengameart.org/content/37-hitspunches) 15번과 qubodup의 [Impact](https://opengameart.org/content/impact) 혼합 | −11~−4dB |
| 타격 T3 · 청동 철퇴, 무릎차기 | `card_impact.ogg` | 37 Hits/Punches 17번과 Impact를 섞은 B24에 합성 저음과 타격 질감 추가 | −11~−4dB |
| 마법 M3 · 광채, 유성우 | `card_magic.ogg` | 37 Hits/Punches 8번과 Impact를 섞은 B21에 합성 공명음 추가 | −11~−4dB |
| 방어 획득 C37 | `card_defense.ogg` | bart의 [Pings and Metal Filing Sounds](https://opengameart.org/content/31-pings-and-metal-filing-sounds) 26·12번과 합성 마찰음, 금속 잔향 | -8dB |
| 드로우·강화·룰 등 F52b | `card_skill.ogg` | 직접 합성, 재생 시 -0.8반음 | -6dB |
| 적 약화 등 F52b | `card_skill.ogg` | 같은 음원, 재생 시 -2.3반음 | -6.5dB |
| 플레이어 피격 D12 | `player_hit.ogg` | Independent.nu의 [37 Hits/Punches](https://opengameart.org/content/37-hitspunches) 23번 편집 | -5dB |

참격·타격·마법은 한 타마다 실제로 줄어든 적 체력에 따라 게인을 조절한다. 피해 0은 −11dB, 6은 −6dB, 42 이상은 −4dB다. 연타나 광역 공격은 피해량을 합산하지 않는다. 110ms 안에 여러 타가 겹치면 새 타격의 진폭을 해당 구간 타수의 제곱근으로 나눈다. 설정의 효과음 음량은 별도로 적용한다.

게이트가 열릴 때 `gate_unlock.ogg`가 한 번 재생된다. Rudmer_Rotteveel의 [Small Padlock Opening](https://freesound.org/people/Rudmer_Rotteveel/sounds/536414/) ([CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)) 고음질 Ogg 미리듣기에서 잠금이 풀리는 소리를 잘라 두 번 배치했다. 첫 소리는 낮고 작게, 0.155초 뒤 두 번째 소리는 원래 음높이로 재생되도록 0.35초 길이의 모노 Ogg Vorbis로 저장했다.

여신상에 1~32번째로 부딪히면 벽 충돌음에 `statue_chip.ogg`를 겹친다. 최종 파괴음 앞부분 0.108초에서 저음을 줄이고 끝을 부드럽게 감쇠한 뒤 앞에 0.013초의 무음을 넣었다. 충돌할 때마다 여섯 가지 음높이를 순환하고, 파편음의 게인은 첫 충돌의 −20dB에서 32번째의 −15dB까지 올라간다. 33번째에는 파편음을 생략하고 돌이 갈라지는 충격음과 파편 소리, 짧은 종소리를 합성한 1.1초짜리 `statue_break.ogg`를 한 번 재생한다. 모두 효과음 음량 설정을 따른다.

제목 화면에서 탐험을 시작하거나 지역·안전구역 사이를 이동하면 1.5초 동안 두 곡을 크로스페이드한다. 전투 진입은 0.5초, 전투에서 탐험으로 돌아올 때는 2초다. 곡별 음량 보정에 이퀄 파워 곡선을 적용한다. 전환 중 이전 곡으로 돌아가면 재생 중인 곡을 그대로 살리고, 완전히 사라진 곡은 멈춘 위치에서 다음에 이어 듣는다. 패배와 제목 화면 복귀 시에는 화면이 어두워지는 속도에 맞춰 음악도 줄인다.

현재 사용하지 않는 `region_gong.ogg`는 cdiupe가 녹음한 [Gong.wav](https://freesound.org/people/cdiupe/sounds/112507/) ([CC0](https://creativecommons.org/publicdomain/zero/1.0/))의 고음질 MP3 미리듣기에서 한 타를 사용한다. 앞부분의 무음을 줄이고 음량과 끝부분의 페이드아웃을 조정해 6.8초 Ogg Vorbis로 변환했다.

지도에서 적과 조우하면 별도 효과음 없이 전투 음악으로 전환한다. 비교용으로 남겨 둔 `encounter.ogg`는 낮은 현악기와 대북을 직접 합성한 0.75초 길이의 음원이다.

아래 효과음은 Freesound의 [CC0](https://creativecommons.org/publicdomain/zero/1.0/) 고음질 MP3 미리듣기에서 필요한 구간을 골라 음량을 조절하고 모노 Ogg Vorbis로 변환했다.

| 사용 장면 | 파일 | 원본과 제작자 | 길이 |
|---|---|---|---|
| 완전 방어 | `player_block.ogg` | [Sword Clash](https://freesound.org/people/loudernoises/sounds/334169/) · loudernoises | 0.517초 |
| 재련 | `forge.ogg` | [Forging very hot steel](https://freesound.org/people/ldezem/sounds/386120/) · ldezem | 0.75초 |
| 적 처치 | `enemy_death.ogg` | [monster_sound_medium_death.wav](https://freesound.org/people/Leadstarson/sounds/559621/) · Leadstarson | 0.845초 |
| 파일 재배치 CLEAR! | `pile_clear.ogg` | [Game Sound - Chime](https://freesound.org/people/gh0stfounder/sounds/853090/) · gh0stfounder | 0.52초 |
| 전투 주사위 굴림 | `dice_roll_1.ogg` ~ `dice_roll_3.ogg` | [20-Sided Die Rolled on Wood Table](https://freesound.org/people/aunrea/sounds/485944/) · aunrea | 각 0.32초 |
| 적의 디버프 부여 | `debuff.ogg` | [Power down - Rpg](https://freesound.org/people/colorsCrimsonTears/sounds/577960/) · colorsCrimsonTears | 0.412초 |
| 마법 저항으로 완전 차단 | `magic_resist.ogg` | [Magic Shield.wav](https://freesound.org/people/spookymodem/sounds/249818/) · spookymodem | 0.353초 |

주사위 효과음은 나무 탁자에서 20면체를 굴린 세 구간의 타격 간격을 줄여 기본 회전 시간에 맞췄다. 주사위 하나가 굴러가기 시작할 때마다 세 소리를 순서대로 번갈아 재생한다.

파일 복귀음은 직접 합성했다. 카드가 날아갈 때 `pile_sweep.ogg`(0.17초), 첫 카드가 닿을 때 `pile_snap.ogg`(0.14초)를 한 번씩 재생한다. 동작 줄이기에서는 착지음만 재생한다.

지도 발소리 `footstep_1.ogg`부터 `footstep_4.ogg`까지는 HaelDB의 [Footsteps Leather, Cloth, Armor](https://opengameart.org/content/footsteps-leather-cloth-armor) (CC0) 중 천 신발 소리 네 가지를 편집해 음색과 음량을 조절했다. 한 걸음마다 순서대로 재생한다.

웹판의 제목 화면과 탐험, 전투 음악은 맵을 그리는 동안에도 브라우저가 직접 재생하도록 Web Audio 샘플을 사용한다. 18분 29초인 안전구역 곡은 메모리 사용량을 줄이기 위해 스트리밍한다. Windows와 Android는 모든 곡을 스트리밍한다.

파일은 `godot/assets/audio/`에 둔다. 2·4지역과 전투 음악은 원본 MP3를 그대로 사용한다. 안전구역은 18분 29초 분량의 원본 MP3 전체를 Ogg Vorbis로 변환했다.

## 저작자 표시가 필요한 곡

Music by Kevin MacLeod ([incompetech.com](https://incompetech.com/music/royalty-free/music.html)). Licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). 게임 설정의 크레딧 탭에도 저작자를 표시한다.

| 재생 위치 | 원곡 | ISRC | 파일 |
|---|---|---|---|
| 2지역 | [Dama-May](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Dama-May.mp3) | USUAN1200086 | region_2.mp3 |
| 전투 | [Night Cave](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Night%20Cave.mp3) | USUAN1100446 | battle_night_cave.mp3 |
| 전투 | [Decisions](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Decisions.mp3) | USUAN1100756 | battle_decisions.mp3 |
| 안전구역 | [Tranquility Base](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100614) | USUAN1100614 | sanctuary.ogg |

## [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 곡

| 재생 위치 | 원문 | 등록자 | 파일 |
|---|---|---|---|
| 제목 화면 | [Exploration Theme](https://opengameart.org/content/exploration-theme) | Cleyton Kauffman | title.ogg |
| 1지역 | [Underwater Theme II](https://opengameart.org/content/underwater-theme-ii) | Cleyton Kauffman | region_1.ogg |
| 3지역 | [Desert theme](https://opengameart.org/content/desert-theme) | yd | region_3.ogg |
| 4지역 | [Crystal Cave (song18)](https://opengameart.org/content/crystal-cave-song18) | cynicmusic | region_4.mp3 |
| 5지역 | [Rune Halls · 04 Goblin Tunnels](https://sheetwise.itch.io/rune-halls-bgm-loops) | Sheetwise Studio | region_5.ogg |
| 6지역 | [I swear I saw it - background track](https://opengameart.org/content/i-swear-i-saw-it-background-track) | yd | region_6.ogg |
| 7지역 | [Cave Theme](https://opengameart.org/content/cave-theme) | HaelDB | region_7.ogg |

제목 화면에서 재생하는 곡은 원본 배포 파일의 `Exploration Theme.ogg`이다. 1지역은 원본 WAV에서 반복되는 배경음과 튀는 고음을 줄인 B 믹스를 바탕으로, 도드라지는 음을 부드럽게 하고 잔향을 더했다. 음량은 B 믹스보다 약 1.6dB 낮춰 Ogg Vorbis로 변환했다. 5지역 곡은 Rune Halls WAV 팩의 `04 Goblin Tunnels - 96bpm - G minor.wav`를 Ogg Vorbis로 변환했다. 나머지는 원본 음원을 사용한다. Godot 가져오기 설정에서 반복 재생을 켜고 `game_audio.gd`에서 곡별 음량을 보정한다.
