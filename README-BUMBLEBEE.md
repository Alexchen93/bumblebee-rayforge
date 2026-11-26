# 大黃蜂雷切機：Rayforge Ubuntu 版本

此儲存庫是 [Rayforge](https://github.com/barebaric/rayforge) 的公開分支，以官方 **1.14.0** 原始碼為基礎，保留上游專案與授權。上游原有的使用方式請見 [README.md](README.md)。

本分支另提供 [Ruida 控制器資訊讀取工具](contrib/ruida-probe/README.md)。它是獨立的診斷程式，並非 Rayforge 上游功能，也不包含在以下 `.deb` 內。

## Ubuntu 24.04 安裝

從本儲存庫 Releases 下載 `rayforge_1.14.0-1~ppa1~noble1+packscope1_amd64.deb`。此套件基於 [Rayforge 官方 1.14.0 Ubuntu 24.04 套件](https://github.com/barebaric/rayforge/releases/tag/1.14.0)重新封裝，**並非未修改的官方套件**。差異是將 Rayforge 啟動器改用 Python `-s`，避免使用者目錄的 NumPy 與系統 OpenCV 衝突；另調整 Debian 版本與校驗碼。它不會預設個別機器設定。

```sh
sha256sum 'rayforge_1.14.0-1~ppa1~noble1+packscope1_amd64.deb'
sudo apt install './rayforge_1.14.0-1~ppa1~noble1+packscope1_amd64.deb'
```

修正版 SHA-256：`1acdfe2295b557a13c603602c7ab7c9de64487d207a03ed4db01fbb01aaf288f`。安裝後可從應用程式選單或 PackScope 開啟 Rayforge。

## 重建與檢查

在 Ubuntu 24.04 amd64 下載官方 1.14.0 `.deb`，並建立空的輸出目錄後，執行：

```sh
mkdir -p out
packaging/ubuntu/build-fixed-deb.sh /path/to/official-rayforge.deb out
packaging/ubuntu/verify-fixed-deb.sh /path/to/official-rayforge.deb 'out/rayforge_1.14.0-1~ppa1~noble1+packscope1_amd64.deb'
```

建置腳本會核對官方套件 SHA-256；驗證腳本會比對套件內容及啟動環境。以上重封裝與檢查都不會連接雷切機。

使用 Ruida 控制器前，依機器實際型號選擇 Rayforge 的 Ruida RPA USB 驅動與正確序列埠。工作區、原點、軸向、速度和功率均須依實際機器核對；診斷程式僅查詢資訊，不能取代加工測試。Rayforge 上游將 Ruida 驅動標記為實驗性。

## 授權

Rayforge 使用上游 [MIT 授權](LICENSE)；獨立診斷工具及其依賴各自的授權資訊列於工具目錄。Rayforge 版權屬其原作者與貢獻者。
