# 文言 WenInk for iOS

[版本更新說明](CHANGELOG.md) · iOS 16 以上 · v0.2.1 個人測試版

包含試打 App 和獨立的注音鍵盤擴充套件。完整專案需連同根目錄的 Yen、Source 一起取得。請用自己的帳號簽署安裝，沒有通用 IPA，macOS 的 DMG 不能裝到 iPhone。

## 在自己的 iPhone 試用

1. 在 Mac 安裝支援手機系統版本的完整 Xcode，開啟一次完成元件安裝。在 Xcode 的 Settings → Accounts 登入自己的 Apple 帳號。
2. 下載整個倉庫，開啟 [WenInk.xcodeproj](WenInk.xcodeproj)。在 WenInk 和 WenInkKeyboard 兩個 Target 的 Signing & Capabilities 選同一個 Team 並使用自動簽署。若識別碼已被使用，在 Project → Build Settings 搜尋 WENINK_ID，將 Debug 和 Release 改成相同的個人唯一識別碼，擴充套件會自動加上 .keyboard。
3. 接上 iPhone，依系統提示信任電腦、啟用開發者模式。選 WenInk scheme 和該手機，按 ⌘R。若採用個人簽署，到期後需重新建置安裝。
4. 開啟「設定 → 一般 → 鍵盤 → 鍵盤 → 新增鍵盤」，選文言 WenInk。保持「允許完整取用」關閉。
5. 到文言的試打欄長按地球鍵，切換到文言。第三方鍵盤在部分 App 和密碼欄位可能無法使用。

## 免聲調輸入

直接輸入「ㄋㄧㄏㄠ」或「ㄊㄞㄨㄢ」。候選列可左右滑動，也可用箭頭翻頁。短按空格鍵指定第一聲，其他聲調直接點選。按 ↵ 確認整句。若要選用個人建議，直接點候選詞。刪除一次退回一個符號。

只在記憶體中處理 iOS 提供且輸入與輸出不同的詞條。可比對注音快捷碼，也會為可辨識的中文詞組建立全注音及首碼索引。系統未提供的詞條無法使用。沒有英文字母鍵，不能直接打英文快捷碼。多音字採用高頻讀音，可能與預期不同。新增文字替代後若未出現，請重新載入鍵盤。

## 真機驗收

- 在試打欄與備忘錄輸入「ㄍㄨㄛˊ」，上方應顯示「國」。長按空格鍵切換到簡體，候選字不變，點「國」只送出一次「国」。
- 輸入「ㄊㄞˊㄨㄢ」，短按空格鍵，再按 ↵，簡體模式應得到「台湾」。組字期間文字留在鍵盤預覽列。
- 輸入「ㄕˋ」，測試翻頁、清除、退格及切換輸入框。清除不應刪除已送出的內容。
- 測試地球鍵、橫向畫面、深色模式與飛航模式。切到其他鍵盤再切回，不應殘留上次組字。

## 開發驗證

在倉庫根目錄執行 `bash iOS/Tests/run.sh`，可在 Mac 驗證共用核心與點按邏輯。若已安裝完整 Xcode，可再執行以下模擬器建置。

```sh
xcodebuild -project iOS/WenInk.xcodeproj -scheme WenInk -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

詞庫變更後請執行 `python3 iOS/Resources/index.py` 重建 Readings.idx，兩個檔案須同步更新。鍵盤直接讀取內附的繁體詞庫和 OpenCC 資料，無須下載。詞庫取自本專案 macOS 版的 data.txt。第三方授權見 Resources/Notices.txt。
