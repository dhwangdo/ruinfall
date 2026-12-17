# RUINFALL 배경 음악과 효과음

여신상에 33번째로 부딪히면 `statue_break.ogg`가 한 번 재생된다. 돌이 갈라지는 충격음과 파편 소리, 짧은 종소리를 합성한 1.1초 효과음이며 효과음 음량 설정을 따른다.

제목 화면에서 탐험을 시작하거나 지역·안전구역 사이를 이동하면 1.5초 동안 두 곡을 크로스페이드한다. 전투 진입은 0.5초, 전투에서 탐험으로 돌아올 때는 2초다. 곡별 음량 보정에 이퀄 파워 곡선을 적용한다. 전환 중 이전 곡으로 돌아가면 재생 중인 곡을 그대로 살리고, 완전히 사라진 곡은 멈춘 위치에서 다음에 이어 듣는다. 패배와 제목 화면 복귀 시에는 화면이 어두워지는 속도에 맞춰 음악도 줄인다.

새 지역에 처음 진입할 때 쓰는 `region_gong.ogg`는 cdiupe가 녹음한 [Gong.wav](https://freesound.org/people/cdiupe/sounds/112507/) ([CC0](https://creativecommons.org/publicdomain/zero/1.0/))의 고음질 MP3 미리듣기에서 한 타를 사용한다. 앞부분의 무음을 줄이고 음량과 끝부분의 페이드아웃을 조정해 6.8초 Ogg Vorbis로 변환했다. 포탈 충전이 끝나고 다음 지역에 도착할 때 징이 한 번 울린다. 효과음 음량 설정을 따른다.

전투 진입음 `encounter.ogg`는 Robhog의 [Drawing Sword Sound 03](https://freesound.org/people/Robhog/sounds/684749/) ([CC0](https://creativecommons.org/publicdomain/zero/1.0/)) 고음질 MP3 미리듣기에서 앞 0.15초를 잘라냈다. 음량을 조절하고 양끝에 짧은 페이드를 적용해 약 0.44초의 Ogg Vorbis로 변환했다.

아래 효과음은 Freesound의 [CC0](https://creativecommons.org/publicdomain/zero/1.0/) 고음질 MP3 미리듣기에서 필요한 구간을 골라 음량을 조절하고 모노 Ogg Vorbis로 변환했다.

| 사용 장면 | 파일 | 원본과 제작자 | 길이 |
|---|---|---|---|
| 수비 카드 | `card_defense.ogg` | [Equip Item, Weapon or Armor](https://freesound.org/people/harrisonlace/sounds/829499/) · harrisonlace, 첫 번째 소리 | 0.435초 |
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

Music by Kevin MacLeod ([incompetech.com](https://incompetech.com/music/royalty-free/music.html)). Licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). 게임 설정 하단에도 저작자를 표시한다.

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
