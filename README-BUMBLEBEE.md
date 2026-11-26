# 大黃蜂雷切機：Rayforge Ubuntu 版本

此儲存庫是 [Rayforge](https://github.com/barebaric/rayforge) 的公開分支，以官方 **1.14.0** 原始碼為基礎，保留上游專案與授權。上游原有的使用方式請見 [README.md](README.md)。

本分支另提供 [Ruida 控制器資訊讀取工具](contrib/ruida-probe/README.md)。它是獨立的診斷程式，並非 Rayforge 上游功能，也不包含在以下 `.deb` 內。

## Ubuntu 24.04 安裝

從本儲存庫的最新 Releases 下載 `rayforge-1.14.0-ruida2-ubuntu24.04-amd64.deb`。此套件基於 [Rayforge 官方 1.14.0 Ubuntu 套件](https://github.com/barebaric/rayforge/releases/tag/1.14.0)重新封裝，**並非未修改的官方套件**。

本版讓啟動器使用 Python `-s`，避免使用者 NumPy 與 Ubuntu 系統 OpenCV 衝突；並移除 Ruida 驅動初始化時自動覆寫速度的動作，以避免背景執行緒直接觸發 GTK 更新造成崩潰。原有速度將保留，必須按實機需求核實。套件不會預設個別機器設定。

```sh
sha256sum rayforge-1.14.0-ruida2-ubuntu24.04-amd64.deb
sudo apt install ./rayforge-1.14.0-ruida2-ubuntu24.04-amd64.deb
```

修正版 SHA-256：`836ef232442b1631b8dd91e16e9ab0b7b6e6b0f4a30b784fdd2679f9ba57cc31`。

## 重建與檢查

在 Ubuntu 24.04 amd64 下載官方 1.14.0 `.deb`，建立空的輸出目錄後：

```sh
mkdir -p out
packaging/ubuntu/build-fixed-deb.sh /path/to/official-rayforge.deb out
packaging/ubuntu/build-packscope2.sh 'out/rayforge_1.14.0-1~ppa1~noble1+packscope1_amd64.deb' out
packaging/ubuntu/verify-packscope2.sh 'out/rayforge_1.14.0-1~ppa1~noble1+packscope1_amd64.deb' 'out/rayforge_1.14.0-1~ppa1~noble1+packscope2_amd64.deb'
```

建置腳本核對輸入套件雜湊；檢查腳本比對套件內容，並以模擬後端驗證驅動初始化。以上重封裝與檢查都不會連接雷切機。

使用 Ruida 控制器前，依機器實際型號選擇 Rayforge 的 Ruida RPA USB 驅動與正確序列埠。工作區、原點、軸向、速度和功率均須依實際機器核對；診斷程式僅查詢資訊，不能取代加工測試。Rayforge 上游將 Ruida 驅動標記為實驗性。

## 授權

Rayforge 使用上游 [MIT 授權](LICENSE)；獨立診斷工具及其依賴各自的授權資訊列於工具目錄。Rayforge 版權屬其原作者與貢獻者。
