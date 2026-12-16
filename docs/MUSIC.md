# RUINFALL 배경 음악

파일은 `godot/assets/audio/`에 둔다. 1·2지역은 원본 MP3를 그대로 사용한다. 안전구역은 18분 29초 분량의 원본 MP3 전체를 Ogg Vorbis로 변환했다.

## 저작자 표시가 필요한 곡

Music by Kevin MacLeod ([incompetech.com](https://incompetech.com/music/royalty-free/music.html)). Licensed under [Creative Commons Attribution 4.0 International](https://creativecommons.org/licenses/by/4.0/). 게임 설정 하단에도 저작자를 표시한다.

| 재생 위치 | 원곡 | ISRC | 파일 |
|---|---|---|---|
| 1지역 | [Willow and the Light](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Willow%20and%20the%20Light.mp3) | USUAN1100591 | region_1.mp3 |
| 2지역 | [Dama-May](https://incompetech.com/music/royalty-free/mp3-royaltyfree/Dama-May.mp3) | USUAN1200086 | region_2.mp3 |
| 안전구역 | [Tranquility Base](https://incompetech.com/music/royalty-free/index.html?isrc=USUAN1100614) | USUAN1100614 | sanctuary.ogg |

## [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) 곡

| 재생 위치 | 원문 | 등록자 | 파일 |
|---|---|---|---|
| 제목 화면 | [Loading screen loop](https://opengameart.org/content/loading-screen-loop) | HaelDB | title.ogg |
| 3지역 | [Desert theme](https://opengameart.org/content/desert-theme) | yd | region_3.ogg |
| 4지역 | [Crystal Cave (song18)](https://opengameart.org/content/crystal-cave-song18) | cynicmusic | region_4.mp3 |
| 5지역 | [Rune Halls · 04 Goblin Tunnels](https://sheetwise.itch.io/rune-halls-bgm-loops) | Sheetwise Studio | region_5.ogg |
| 6지역 | [I swear I saw it - background track](https://opengameart.org/content/i-swear-i-saw-it-background-track) | yd | region_6.ogg |
| 7지역 | [Cave Theme](https://opengameart.org/content/cave-theme) | HaelDB | region_7.ogg |

제목 곡은 첫 번째 첨부 파일 `b423b42.wav`, 5지역 곡은 Rune Halls WAV 팩의 `04 Goblin Tunnels - 96bpm - G minor.wav`를 Ogg Vorbis로 변환했다. 나머지는 원본 음원을 사용한다. Godot 가져오기 설정에서 반복 재생을 켜고 `game_audio.gd`에서 곡별 음량을 보정한다.
