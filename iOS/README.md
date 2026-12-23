# 文言 WenInk for iOS

[回首頁](../README.md) · [Mac 安裝指南](../Yen/README.md) · [iOS v0.3.5 更新說明](CHANGELOG.md)

**iPhone 個人測試版，支援 iOS 16 以上。** 安裝後會有一個試打 App 和一套注音鍵盤。目前需透過 Mac 安裝，沒有通用 IPA。Mac 版的 DMG 無法安裝到 iPhone。

## 用 Xcode 安裝

### 1. 在 Mac 準備專案

1. 安裝支援你手機系統版本的完整 Xcode，首次開啟時完成元件安裝。在 Xcode → Settings → Apple Accounts（或 Accounts）登入自己的 Apple 帳號。
2. [下載完整專案 ZIP](https://github.com/wenyenluan/WenInk/archive/refs/heads/main.zip) 並解壓縮。請保留根目錄的 `Yen` 和 `Source`，鍵盤會用到這些檔案。
3. 在解壓縮後的資料夾中開啟 `iOS/WenInk.xcodeproj`。

### 2. 設定簽署

1. 點選 Xcode 左側的 WenInk 專案，在 **TARGETS** 依序選取 `WenInk` 和 `WenInkKeyboard`。
2. 在兩者的 **Signing & Capabilities** 勾選 **Automatically manage signing**，並選同一個 **Team**。個人帳號可選自己的 Personal Team。
3. 如果提示識別碼已被使用，選 **PROJECT → WenInk → Build Settings**，搜尋 `WENINK_ID`。將 Debug 和 Release 設為同一個專屬識別碼，例如把 `com.yourname.WenInk` 的 `yourname` 換成自己的唯一代號。鍵盤會自動加上 `.keyboard`。

### 3. 安裝到手機

1. 接上 iPhone 並解鎖，依提示信任這台 Mac。若系統要求，請到「設定 → 隱私權與安全性 → 開發者模式（Developer Mode）」開啟，並依提示重新啟動及確認。
2. 在 Xcode 上方選擇 `WenInk` 和你的 iPhone，按 `⌘ R`。看到手機開啟文言試打 App 後，接著加入鍵盤。

### 4. 加入鍵盤並試打

1. 在 iPhone 開啟「設定 → 一般 → 鍵盤 → 鍵盤 → 新增鍵盤」，選「文言 WenInk」。保持「允許完整取用」關閉。
2. 點試打欄，長按地球鍵切換到文言。長按空格鍵可切換繁簡，右下角會顯示「繁」或「簡」。部分 App 和密碼欄位可能無法使用第三方鍵盤。

## 更新或移除

- **更新或個人簽署到期**：使用原本的 Team 和 `WENINK_ID`，重新接上手機並按 `⌘ R`。更新時請先下載最新完整專案。
- **移除**：在「設定 → 一般 → 鍵盤 → 鍵盤」點「編輯」移除文言，再刪除文言 App。

## 免聲調輸入

直接輸入「ㄋㄧㄏㄠ」或「ㄊㄞㄨㄢ」。候選列可左右滑動，也可點下箭頭展開候選列。短按空格鍵指定第一聲，其他聲調直接點選。按 ↵ 確認整句。若要選用個人建議，直接點候選詞。刪除一次退回一個符號。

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
