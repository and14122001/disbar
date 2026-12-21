# Disbar（繁體中文）

[English](README.md) · **繁體中文**

Disbar 可控制 macOS 27.3 以上版本中，App 使用「系統與 App 保護覆寫」（System & App Protection Override）時顯示的即時動態及替代選單列圖示。

[下載最新版](https://github.com/stuible/disbar/releases/latest) · Apple Silicon · macOS 27.3+

## 繁體中文化聲明

本繁體中文介面與文件由 [and14122001](https://github.com/and14122001) 貢獻，使用 **OpenAI ChatGPT 輔助翻譯、程式碼修改及文件整理**，並由貢獻者進行檢查與本機實際測試。

**本中文化不是原始專案作者製作，也不是原作者發布的官方翻譯。** Disbar 原始專案由 [stuible](https://github.com/stuible) 開發；本倉庫是其 Fork，中文化屬於獨立的社群貢獻。

- 原始專案作者：[stuible](https://github.com/stuible)
- 原始專案：[stuible/disbar](https://github.com/stuible/disbar)
- 繁體中文化貢獻者：[and14122001](https://github.com/and14122001)
- AI 輔助工具：OpenAI ChatGPT
- 原始專案的著作權及授權仍依原始倉庫聲明。

## 功能

- 指示器可設為「無」、「選單列圖示」或「即時動態」。
- 可選擇套用於所有 App，或只套用於未信任的 App。
- Trusted Apps 清單可將常用 App 設為信任，避免顯示指示器。
- 在重新開機、喚醒及 MenuBarAgent 重新啟動後，重新隱藏替代選單列圖示。

## 系統需求與權限

- macOS 27.3 或更新版本、Apple Silicon Mac。
- 設定時需允許 Disbar 存取兩個指定的 macOS 設定檔／資料夾。
- 不需要完整磁碟存取權限（Full Disk Access）。
- 建議授予 Disbar 自身「系統與 App 保護覆寫」權限，以便直接檢查選單列並確認圖示狀態。未授予時仍可透過系統日誌處理圖示，但無法直接確認畫面狀態。

## 下載與安裝

1. 從[最新版 Releases](https://github.com/stuible/disbar/releases/latest)下載 Disbar.dmg。
2. 開啟 DMG，將 Disbar 拖曳到「應用程式」資料夾。
3. 開啟 Disbar，依序完成設定：
   - **允許存取：** 對每個設定項目按「允許⋯」，在 macOS 檔案選擇視窗中選取指定檔案或資料夾。若系統詢問是否允許存取其他 App 的資料，請按「允許」。
   - **Protection Override 權限（建議）：** 按「開啟設定⋯」，使用「＋」加入 Disbar，完成系統設定中的授權。
   - **選擇顯示方式：** 選擇「無」、「選單列圖示」或「即時動態」，並選擇「所有 App」或「未信任的 App」。

## 使用方式

| 設定 | 說明 |
|---|---|
| 無（None） | 隱藏即時動態及替代選單列圖示。 |
| 選單列圖示（Menu Bar Icon） | 隱藏即時動態，只顯示選單列圖示。 |
| 即時動態（Live Activity） | 保留 macOS 原生即時動態。 |
| 所有 App（All Apps） | 對所有使用 Protection Override 的 App 套用設定。 |
| 未信任的 App（Untrusted Apps） | 只對未列為信任的 App 顯示指示器。 |

在 Trusted Apps 清單中開啟某個 App 的信任狀態後，該 App 不會顯示指示器。「Trust new apps automatically」可決定新發現的 App 是否自動列為信任。

## 安全性與運作原理

Disbar 只修改 macOS 用來控制這兩種指示器的設定，不修改系統檔案、不要求關閉 SIP，也不會安裝 Disbar 以外的常駐程式。它會先保存原始設定，解除安裝時可還原。

- 控制中心選單列設定：~/Library/Group Containers/group.com.apple.controlcenter/Library/Preferences
- Live Activity 設定：~/Library/Preferences/com.apple.universalaccess.plist

專注模式、時鐘、通知中心及其他 App 的即時動態不在修改範圍內。部分底層行為依賴 macOS 未公開 API 與偏好設定鍵，未來系統更新可能影響相容性。

## 疑難排解

**權限遺失或遭撤銷**
- 在選單列選擇 Disbar › Permissions…
- 重新執行權限設定，對每個項目按「允許⋯」。

**重新開機後圖示又出現**
- 確認 Disbar 已完成設定並持續執行。
- 建議授予 Disbar 自身 Protection Override 權限，讓它能直接檢查選單列。
- 未授予時，Disbar 會透過系統日誌在登入、喚醒及 MenuBarAgent 重新啟動後處理圖示，但無法直接檢查螢幕。

**狀態顯示「can't confirm」**
- 代表 Disbar 無法直接檢查選單列；不一定代表隱藏失敗。授予 Disbar 自身 Protection Override 權限即可啟用直接檢查。

**指示器顯示不符合預期**
- 檢查 Protection Override Indicator 模式。
- 檢查 Show it for 的選擇。
- 若使用 Untrusted Apps，檢查 Trusted Apps 清單及自動信任新 App 設定。

## 解除安裝

開啟 Disbar，選擇 Disbar › Uninstall Disbar…。Disbar 會還原先前保存的選單列與即時動態設定、從登入項目移除自己，並將 App 移至垃圾桶。完成後，可到「系統設定 › 隱私權與安全性」撤銷授予 Disbar 的權限。

## 使用 Homebrew 安裝

    brew trust stuible/tap
    brew install --cask stuible/tap/disbar

Disbar 內建自動更新。解除安裝：

    brew uninstall --cask disbar

## 從原始碼建置

需求：macOS 27.3+、Apple Silicon、Xcode Command Line Tools（提供 swiftc 與 clang）。

    xcode-select --install
    git clone https://github.com/stuible/disbar.git
    cd disbar
    chmod +x build.sh
    ./build.sh
    open build/Disbar.app

首次執行 build.sh 會下載 Sparkle 2.11.0 至 Vendor/，並驗證 SHA-256。若要安裝至「應用程式」，請先確認測試正常，再執行：

    ditto build/Disbar.app /Applications/Disbar.app
    open /Applications/Disbar.app

建置腳本依序尋找 Developer ID Application、Apple Development，最後才使用 Ad-hoc 簽章。Ad-hoc 重新建置後，macOS 可能要求重新授權。可用以下方式指定簽章：

    SIGN_IDENTITY="Your Cert" ./build.sh

## 致謝

感謝 r/MacOSBeta 社群、u/JBMLHHT、[@itspdfu](https://x.com/itspdfu)、[NoLive](https://github.com/syscl/NoLive)、[@Ein-Tim](https://github.com/Ein-Tim)、[@adinklotz](https://github.com/adinklotz)、[Dimble](https://github.com/fif7y/dimble) 及 [Sparkle](https://sparkle-project.org)。

## 授權

本專案採用 MIT License，詳見 [原始專案 README 的授權聲明](https://github.com/stuible/disbar#license)。
