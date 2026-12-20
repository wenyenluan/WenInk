# 文言 WenInk｜macOS 注音輸入法

標準注音，繁體組字，送出時可切換繁簡。Wen 取自「文」的讀音，Ink 是書寫用的墨。

[下載 0.1 安裝包](Distribution/WenInk.zip) · [安裝指令檔](Distribution/install.command) · [相容性測試](COMPATIBILITY.md)

安裝後請搜尋 WenInk。已通過核心和隔離安裝測試，尚未驗證各 App 的實際輸入。

Apple Silicon 本機版，採用臨時簽署，未經 Apple 公證。請使用上方的 WenInk 安裝包。

## 安裝與更新

1. 保留同一資料夾內的 WenInk.zip 和 install.command，直接雙擊 install.command。也可以在該資料夾執行 `bash install.command`。不需要管理員權限。
2. 安裝位置是 `~/Library/Input Methods/WenInk.app`。登出再登入，前往「系統設定 → 鍵盤 → 文字輸入 → 編輯」，按 ＋ 搜尋 WenInk，加入「文言 WenInk 注音」。
3. 更新前切到 ABC，再執行新版安裝程式並重新登入。舊版會備份至 `~/Library/Application Support/WenInk/backup.*`。安裝程式只替換識別碼相符的 WenInk。首次安裝若偵測到 YenType 的 UserPhrases.txt，會在新詞庫不存在時複製一份。繁簡偏好需重新設定。

## 使用

- 標準注音，空白鍵輸入一聲。輸入 `eji6` 會看到「國」。按空白或 ↓ 選字，空白翻頁、方向鍵移動、1–9 或 Return 選字並送出。Esc 取消整段。
- ⌃⌘G 切換繁簡，組字與候選字維持繁體。狀態顯示在輸入法選單、切換提示與候選窗。勾選「記住此 App 的繁簡設定」後，切換只影響該 App。取消勾選即回到共用設定。
- ⌃⌘E 切換英文直通。輸入英文、數字、標點、網址和信箱時請使用此模式。注音模式會把部分數字與標點當成注音鍵。切換前請先完成音節。
- 自訂詞請用 UTF-8 編輯 `~/Library/Application Support/WenInk/UserPhrases.txt`。一行一詞，例如 `燕字 ㄧㄢˋ-ㄗˋ`，切換輸入法後重讀。請自行使用繁體字。程式不記錄輸入句子。

## 移除

先切換到 ABC，從鍵盤設定移除 WenInk，再將 `~/Library/Input Methods/WenInk.app` 移到垃圾桶並重新登入。保留 Application Support 內的詞庫和備份。若確定要清除設定，可執行 `defaults delete local.yen.inputmethod.WenInk`。

## 開發

執行 `bash Yen/build.sh` 建置及測試，再用 `bash Yen/verify.sh` 驗證隔離安裝。成品在 .yen-build。詳見 [架構](ARCHITECTURE.md) 和 [相容性測試](COMPATIBILITY.md)。

## 致謝

感謝[小麥注音輸入法（McBopomofo）](https://github.com/openvanilla/McBopomofo)開發團隊與所有貢獻者的慷慨分享。小麥注音**完全免費**，並採用 [MIT 授權](LICENSE.txt)開源釋出，讓我們能在這份成果的基礎上開發文言 WenInk。
