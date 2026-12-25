# 音樂與音效來源

遊戲裡的音樂與音效都來自 OpenGameArt.org，只用 CC0 或 CC-BY 授權的素材（`UI-18`）。檔案都轉成 Ogg Vorbis。

| 檔案 | 用途 | 作者 | 來源 | 授權 |
| --- | --- | --- | --- | --- |
| `loading_loop.ogg` | 遊戲中的背景音樂 | Brandon Morris | <https://opengameart.org/content/loading-screen-loop> | CC0 |
| `siren.ogg` | 危機警報（取原檔前 3 秒，結尾淡出，音量調小 10 dB） | aquinn | <https://opengameart.org/content/sirens-and-alarm-noise> | CC0 |
| `bookworm.ogg` | 首頁音樂 | Purrple Cat（purrplecat.com） | <https://opengameart.org/content/bookworm>；作者網站的專輯 A Good Book（2019）第 1 首 | CC-BY 4.0（作者網站也標示 CC BY 4.0） |
| `lose.ogg` | 失敗 | AiTechEye | <https://opengameart.org/content/game-states-die-lose-fail-win> | CC-BY 4.0 |
| `victory.ogg` | 勝利 | Viktor Kraus | <https://opengameart.org/content/victory-1> | CC-BY 3.0 |

匯出遊戲時，這個檔案也要一起放進匯出的檔案：Godot 預設不匯出 `.md`，請在匯出設定的「Filters to export non-resource files/folders」加上 `assets/audio/CREDITS.md`。CC-BY 的素材要標示作者，少了這個檔案就不符合授權。
