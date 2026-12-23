# 文言 WenInk v0.3.5｜台灣繁體中文搭配選詞

- 智慧注音使用台灣繁體中文搭配統計，於斷詞時比較前後詞。保留聲調限制、既有操作與精確模式。未加入輸入紀錄或網路查詢。
- Mac 與 iPhone 共用約 6.50 MB 的唯讀索引。更新資料時，先依 [授權及來源](Yen/Notices/twngrams.txt) 取得 v1.0.0 的 token_2gram.tsv 與 token_3gram.tsv，執行 `python3 iOS/Resources/context.py 資料夾路徑` 後再執行 `bash iOS/Tests/run.sh`。建置 App 不需要 Python 語料工具或原始語料。
- 資料衍生自 Den Patin 的 [twngrams](https://doi.org/10.57967/hf/12436)，經篩選、合併與量化。衍生表採 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 授權。

# 文言 WenInk v0.3.4｜本機測試版

- 合併 v0.3.2、v0.3.3 的共用補充詞庫、語境搭配及 128 符號組字上限。既有小麥注音基礎詞庫保持原樣。
- 讓低優先詞以較低分數參與斷詞，搭配前後詞選出「遊戲回血」「說話詼諧」「貿易壁壘」「餐廳避雷」。
- 依小麥注音詞庫讀音產生「著」的詞組轉換表。用 OpenCC 的 TextDict 與 Conversion 在送出簡體前處理，保留原有網址和信箱保護。
- 兩平台共用離線資源，鍵盤介面和操作不變。尚未實機驗收。
- 維護詞庫時，更新 iOS/Resources/data.txt 後執行 `python3 iOS/Resources/variants.py` 並重跑 `bash iOS/Tests/run.sh`。

# 文言 WenInk v0.3.1｜免聲調連打選詞

- Mac 和 iPhone 共用離線斷詞規則，每個輸入位置最多保留四種不同結尾，後面的注音可以幫助判斷前面的詞。
- 改善口語請求、先後順序、句尾「嗎」與商務用語。補入「電商」「從零」，明確指定的聲調仍須吻合。
- 保留原鍵盤 UI、按鍵操作、四種容錯、繁簡轉換與精確模式。無新增依賴、網路、雲端或學習紀錄。

# 文言 WenInk v0.3.0｜macOS 與 iOS 智慧注音容錯

兩個平台沿用原本的鍵盤、手勢與選字操作，新增四種本機候選建議。

| 情況 | 試打 | 找找看 |
|---|---|---|
| 同一音節內順序打反 | ㄍㄛㄨ | 國 |
| 連按兩次 | ㄋㄋㄧㄏㄠ | 你好 |
| 漏掉介音 | ㄍㄛ | 國 |
| 按到相鄰鍵 | ㄋㄧㄎㄠ | 你好 |

保留原本首選與指定聲調。Mac 按 ↓ 再按數字選字，iPhone 直接點候選。容錯只提供建議，按 Return 或 ↵ 不會自動採用修正。沒有原始匹配時請手動選字。退格依實際輸入順序刪除。

每次查找只嘗試一處修正，以短詞為主。較長的組字只檢查末段，無法保證每個詞都有建議。Mac 關閉智慧注音後沿用精確模式。無新增網路、AI、權限或輸入紀錄。

- [Mac 安裝指南](Yen/README.md) · Apple Silicon，macOS 13 以上，尚未經 Apple 公證
- [iPhone 安裝指南](iOS/README.md) · iOS 16 以上，需透過 Mac 和 Xcode 個人簽署

開發者 YL
