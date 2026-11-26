# 大黃蜂雷切機：Rayforge Ubuntu 版本

此儲存庫是 [Rayforge](https://github.com/barebaric/rayforge) 的公開分支，以官方 **1.14.0** 原始碼為基礎，保留上游專案與授權。上游原有的使用方式請見 [README.md](README.md)。

本分支另提供 [Ruida 控制器資訊讀取工具](contrib/ruida-probe/README.md)。它是獨立的診斷程式，並非 Rayforge 上游功能，也不包含在以下官方 `.deb` 內。

## Ubuntu 24.04 安裝

從本儲存庫 Releases 下載 `rayforge_1.14.0-1.ppa1.noble1_amd64.deb`。此檔案是 **Rayforge 官方未修改的 1.14.0 Ubuntu 24.04 amd64 套件**，不是由本分支重新建置，也沒有預設個別機器的設定。原始發行來源：[Rayforge 1.14.0](https://github.com/barebaric/rayforge/releases/tag/1.14.0)。

```sh
sha256sum rayforge_1.14.0-1.ppa1.noble1_amd64.deb
sudo apt install ./rayforge_1.14.0-1.ppa1.noble1_amd64.deb
```

官方 SHA-256：`799b69d020202a7eb3260cdd57919e3ee1c167693372efaf63e8a31bd57b7fd8`。安裝後可從應用程式選單開啟 Rayforge。

使用 Ruida 控制器前，依機器實際型號選擇 Rayforge 的 Ruida RPA USB 驅動與正確序列埠。工作區、原點、軸向、速度和功率均須依實際機器核對；診斷程式僅查詢資訊，不能取代加工測試。Rayforge 上游將 Ruida 驅動標記為實驗性。

## 授權

Rayforge 使用上游 [MIT 授權](LICENSE)；獨立診斷工具及其依賴各自的授權資訊列於工具目錄。Rayforge 版權屬其原作者與貢獻者。
