# 文言 WenInk

**Mac 和 iPhone 都能用的台灣注音輸入法。繁體思考，繁簡自由輸出。**

用熟悉的繁體中文組字、選字，送出時再決定要用繁體或簡體。兩個版本都能離線使用，免費、開源，無廣告。

| 你的裝置 | 安裝方式 | 切換繁簡 |
| --- | --- | --- |
| **Mac** · macOS v0.3.5 | [Mac 發行版本](https://github.com/wenyenluan/WenInk/releases/latest) · [安裝步驟](#在-mac-安裝) | 按 `⌃ ⌘ G` |
| **iPhone** · iOS v0.3.5 測試版 | [用 Mac 和 Xcode 安裝](iOS/README.md) | 長按空格鍵 |

**只有 iPhone 也能安裝嗎？** 目前需要在 Mac 上用 Xcode 簽署並安裝，尚未提供 App Store 或 TestFlight 下載。GitHub Releases 裡的 DMG 僅供 Mac 使用。

## 智慧注音

[v0.3.5 更新說明](CHANGELOG.md) · 試打 `ㄍㄛㄨ`，從候選中選「國」。打反、連按、漏掉介音或按到鄰鍵時，文言會提供建議，保留你原來的輸入。

Mac 和 iPhone 都能直接連打 `ㄋㄧㄏㄠ`、混用聲調 `ㄋㄧˇㄏㄠ`，或用 `ㄋㄏ` 找「你好」。候選字維持繁體，送出時才依設定轉換。

- **Mac** 直接按 Return 送出首選。要挑其他候選字，先按 ↓ 再按 1–9。組字結束後，可在輸入法選單取消「智慧注音（可省略聲調）」切回原本的精確模式。
- **iPhone** 點選候選字或按 ↵ 送出，長按空格切換繁簡。iPhone 記住上一次的輸出模式，Mac 可另為各 App 設定偏好。

智慧注音單次最多可輸入 128 個注音符號，聲調也算一個符號。輸入「遊戲回血」或「說話詼諧」時，前面的詞會幫助選字。簡體模式可將「當著」轉為「当着」，並保留「著作」。

## 在 Mac 安裝

**Apple Silicon Mac · macOS 13 以上**（建置目標）

1. [前往 Releases 下載 Mac 安裝檔（DMG）](https://github.com/wenyenluan/WenInk/releases/latest)，按兩下開啟。
2. 在 Finder 按 `⇧ ⌘ G`，輸入 `~/Library/Input Methods/`，按 Return。
3. 將磁碟映像檔內的 `WenInk.app` 拖進剛開啟的資料夾。退出磁碟映像檔，登出再登入 macOS。
4. 開啟「系統設定 → 鍵盤 → 文字輸入 → 編輯」，按「＋」，搜尋 `WenInk` 並加入「文言 WenInk 注音」。
5. 從選單列切換到文言。按 **`⌃ ⌘ G`** 切換繁簡，按 **`⌃ ⌘ E`** 切換英文直通模式。

> 目前版本尚未經 Apple 公證，macOS 可能顯示安全提示。

[Mac 完整指南](Yen/README.md) · [Mac 版本紀錄](CHANGELOG.md)

## 在 iPhone 安裝

**iOS 16 以上 · 另需一台裝有 Xcode 的 Mac、Apple 帳號及連接線**

1. 在 Mac [下載完整專案 ZIP](https://github.com/wenyenluan/WenInk/archive/refs/heads/main.zip)，解壓縮後開啟 `iOS/WenInk.xcodeproj`。請保留整個專案資料夾。
2. 在 Xcode 登入 Apple 帳號，為 `WenInk` 和 `WenInkKeyboard` 選擇同一個簽署團隊。第一次操作請看[詳細簽署步驟](iOS/README.md#用-xcode-安裝)。
3. 接上 iPhone，依提示信任電腦並開啟「開發者模式」。在 Xcode 選擇 `WenInk` 和你的 iPhone，按 `⌘ R` 安裝。
4. 在 iPhone 開啟「設定 → 一般 → 鍵盤 → 鍵盤 → 新增鍵盤」，選「文言 WenInk」。無需開啟「允許完整取用」。
5. 打開備忘錄，長按地球鍵切換到文言。試打 `ㄋㄧㄏㄠ`，不用輸入聲調就能選「你好」。

[完整簽署、安裝與更新指南](iOS/README.md) · [iOS 版本紀錄](iOS/CHANGELOG.md)

## 兩個版本怎麼用？

例如輸入「國」，即使切到簡體模式，候選列仍顯示「國」，選取後才送出「国」。

- **Mac** 可以替不同 App 記住繁簡偏好，並用本機自訂詞庫加入常用詞。輸入網址或程式碼時可切到英文直通模式。
- **iPhone** 支援免聲調連打、滑動選字、數字符號與常用 Emoji。鍵盤跟隨 iOS 深淺色，空格鍵右下角顯示「繁／簡」。要打英文時，長按地球鍵切換鍵盤。

兩個版本都在裝置上處理注音、候選字與 OpenCC 繁簡轉換。文言不傳送輸入內容、不保存原始輸入句子，也不需要註冊文言帳號。

[回報問題](https://github.com/wenyenluan/WenInk/issues) 時請註明裝置、系統版本、文言版本與重現步驟，並隱去私人資料。

---

## 📖 文言的誕生

因為工作與生活的需要，我經常得在繁體中文與簡體中文之間來回切換，偏偏我只會使用台灣的注音輸入法。我希望能保留自己最熟悉的打字習慣，用繁體中文組字、選字，卻能在需要的時候，自由決定送出的是繁體中文還是簡體中文。
這個看似簡單的需求，成了我開發文言的起點。過去使用其他輸入法時，偶爾會遇到一些影響日常工作的 Bug。即使問題已經回報，仍得配合企業的產品開發時程、版本迭代週期，有時還受到跨時區溝通的影響，只能被動等待問題解決。

於是有一天，我突然異想天開。

> **既然輸入法是我每天都在使用的工具，為什麼不自己做一個？**

做一個符合自己打字習慣的輸入法。需要什麼功能，就自己加；遇到什麼問題，就自己修。不需要等待下一次版本更新，也不需要遷就別人的產品規劃。
我對它的期待其實很簡單：
- 用自己最熟悉的注音輸入法打字。
- 在繁體與簡體中文之間自由切換。
- 讓不同的應用程式記住我的使用習慣。
- 足夠輕巧、穩定，不打擾日常工作。
- 我輸入的每一個字，都留在自己的裝置裡。

很幸運地，在開源社群的無私分享下，我找到了小麥注音輸入法（McBopomofo）與 OpenCC，讓這個原本只是異想天開的念頭，有了實現的可能。
就這樣，**文言 WenInk** 誕生了。

---

## 🖋️ 為什麼叫文言？
「文」是寫下的文字，「言」是想說的話。
**Wen** 取自「文」的讀音，**Ink** 則是書寫用的墨。
無論繁體或簡體，文字的形式可以不同，想表達的心意始終如一。
我希望文言能像一支順手的筆，平時幾乎感覺不到它的存在，卻能在每一次落筆時，準確地寫下心中所想。
因此，文言的輸入法圖示也採用了手寫的「文」字，最後一捺帶著一滴尚未乾透的墨。
這是一個從個人需求出發的獨立開發專案。
初衷很單純，就是想做一個自己每天都願意使用，也真正覺得好用的輸入法。

---

## 🙏 特別致謝

### 小麥注音輸入法 McBopomofo

特別感謝 [小麥注音輸入法（McBopomofo）](https://github.com/openvanilla/McBopomofo) 開發團隊與所有開源貢獻者的大愛與無私分享。

小麥注音輸入法**完全免費**，且採用 **MIT 授權**開源釋出，讓每個人都能自由使用、學習、修改與延伸開發。

開發一套中文輸入法，需要投入大量的時間、技術與心力。從注音輸入引擎、詞庫整理、候選字排序，到作業系統的整合與相容性維護，每一個環節都凝聚了許多人的努力。

因為有前人的累積與無私分享，才讓我有機會站在這些成果之上，打造一款符合自己需求的輸入法。

文言沿用小麥注音的注音解析元件 Mandarin、組字引擎 Gramambular2 與詞庫。特別感謝 Lukhnos Liu、小麥注音團隊，以及長年參與詞庫校訂的每一位貢獻者。

[小麥注音官方網站](https://mcbopomofo.openvanilla.org/) · [MIT 授權](LICENSE.txt)

### twngrams 台灣華語詞組統計

感謝 Den Patin 整理並公開 [twngrams v1.0.0（2026）](https://doi.org/10.57967/hf/12436)。省略聲調時，「好想」和「好像」的注音相同。有了台灣網站上相鄰兩個詞、三個詞的搭配統計，文言就能參考後面接的是什麼詞，調整候選順序。

YL 將原始統計篩選、合併不同斷詞方式的結果，再把次數分級壓縮，製成 Mac 與 iPhone 共用的離線搭配表。原始資料與改編表均採 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 授權。[資料來源與改編說明](Yen/Notices/twngrams.txt)

### OpenCC 與繁簡轉換詞典

感謝以下開發者與貢獻者，讓文言能在裝置上完成繁簡轉換，保留繁體候選字，選字送出時再依設定轉成簡體。

- [OpenCC](https://github.com/BYVoid/OpenCC) 由 Carbo Kuo 與社群共同開發。文言使用其轉換引擎，並在整理候選詞庫時使用其字形對照表。[Apache 2.0 授權](Yen/Notices/OpenCC.txt)
- [SwiftyOpenCC](https://github.com/ddddxxx/SwiftyOpenCC) 由 DengXiang 開發。文言取用專案收錄的 OpenCC 單字與詞組轉換詞典（`TSCharacters.ocd2`、`TSPhrases.ocd2`）。[MIT 授權](Yen/Notices/SwiftyOpenCC.txt)
- [MARISA Trie](https://github.com/s-yata/marisa-trie) 由 Susumu Yata 開發。OpenCC 透過這套工具查詢壓縮詞典。文言採用其 [BSD 2-Clause 授權](Yen/Notices/Marisa.md)。

### 開源社群

文言也保留了[小麥注音原始致謝](ACKNOWLEDGEMENTS.md)，包括 Stephen Celis 的 SQLite.swift 與 But Ko 的注音 IVS 字型規格及國字讀音整理檔。這份清單涵蓋上游專案，部分項目未打包進文言。

開源最令人感動的地方，是一個人曾經花費無數時間解決的問題，能夠成為另一個人實現想法的起點。

希望有一天，文言也能成為某個人解決問題的起點。

---

## 📄 授權條款

本專案採用 [MIT License](LICENSE.txt) 授權。

第三方程式庫、詞典與語料各自遵循原授權。完整聲明請見 [macOS 授權文件](Yen/Notices/) 與 [iOS 授權文件](iOS/Resources/Notices.txt)。

---

## 👨‍💻 開發者

**YL**

GitHub：[ @wenyenluan](https://github.com/wenyenluan)

一個因為自己每天都需要使用注音輸入法，於是異想天開，決定自己做一個輸入法的人。

---

<div align="center">

### 文言 WenInk

**繁體思考，繁簡自由輸出。**


🔍 Keywords
注音輸入法、智慧注音、免聲調注音、繁轉簡輸入法、繁體輸入簡體輸出、Mac 注音輸入法、iPhone 注音鍵盤、台灣注音、離線輸入法、小麥注音、文言輸入法
Zhuyin Keyboard, Bopomofo Input Method, Taiwanese Mandarin Keyboard, Traditional to Simplified Chinese, Chinese IME for macOS, iOS Chinese Keyboard, Offline Chinese Input Method, Privacy-First Keyboard, OpenCC, McBopomofo, WenInk

讓輸入回歸簡單，讓文字自由表達。

Made with ❤️ for Traditional Chinese Users.

</div>
