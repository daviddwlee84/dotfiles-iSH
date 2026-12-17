# iSH 上的 Herdr

Herdr 已有實驗性的 iSH／i386 相容建置。經核對的 v0.8.2 binary 已安裝到一台
iPad 原版 App 的 `~/.local/bin/herdr`，並透過 SSH 確認確切版本、大小與 SHA-256。
這證明該裝置可安裝及啟動。Resize、長時間 session 與真正 coding-agent 工作流程
仍須驗收，之後才會向所有使用者開放 bootstrap 安裝。

此 iSH build 由本 repo 維護，因為 upstream Herdr release 目前只提供 64 位元
Linux 資產，而 iSH 執行 32 位元 x86 userspace。相容建置另需限制範圍的 Rust
標準庫、local socket、Ghostty ABI／allocator patches。預設 builder 仍鎖定 upstream
[Herdr v0.9.0](https://github.com/herdrdev/herdr/releases/tag/v0.9.0)。先前的
24,286,088-byte candidate 已建置成功，並通過 CLI named session、pane I/O、detach
與 reattach，SHA-256 為
`fe35d6587f524626512f6897d3113825717d2cdf3bdc791161988f8b084672af`。
CLI host resize 尚未解決，原版 iPad 傳輸仍待續。

## v0.9.5 實驗建置 — 2026-12-17

在 x86_64 Linux 上，以 [v0.9.5 tag](https://github.com/herdrdev/herdr/releases/tag/v0.9.5)
和乾淨 target 建置出靜態 i386 ELF32，執行後回傳 `herdr 0.9.5`（29,529,420 bytes，
SHA-256 `086ce1cb40b378eb3abf842153228199de73cae1d3e26af8397a8aafce7e11d3`）。
這是 **host 版本檢查**，不代表 iSH CLI 或原版 iPad 驗收通過。
`experiments/herdr/v0.9.5-results.json` 另列首次試編與 Linux v0.9.0 對照版的雜湊。
每次產物可能不同，請測試實際要用的檔案。預設 lock 與 iPad 安裝均未變更。

同一 SHA-256 另於 Linux 上的離線 iSH CLI（3.14.10 guest）測試。
Named server 和 pane API 可用：`ish_herdr` 開出 Bash 5.1.16，shell 可回傳測試文字，
新增 tab 與右側 split 後有三個 Bash 行程。前景 client 停在 Local machine 畫面，
尚未確認直接輸入、detach 和同 PID 重連。host PTY 從 44×132 改為 55×172，
pane 仍是 40×119。請勿替換原 iPad binary。

在具備 Rustup、`readelf`、`jq`、Git、curl，且能執行靜態 i386 binary 的
x86_64 Linux 主機上使用新目錄：

```sh
sh scripts/build-herdr-ish.sh --candidate --version v0.9.5 --print-plan
out=$(mktemp -d)
sh scripts/build-herdr-ish.sh --candidate --version v0.9.5 --output "$out"
(cd "$out" && sha256sum -c herdr-v0.9.5-ish-i386.sha256)
```

`--candidate` 選用 `config/herdr-build-candidate.lock` 和該版本的 Ghostty patches，
要求空的輸出目錄及全新 Cargo target。產物包含 binary、checksum、`manifest.json`
與 `patches.sha256`，**不會**產生 `assets-lock-row.txt`。未加此旗標時會拒絕
`--version v0.9.5`。

兩版均使用 Rust 1.96.1 的 i586 musl CRT，套用 process 與 sleep patches 後重建 std。
候選版使用 Zig 0.16.0、Pentium 純量指令、libc page allocator 與四個 i386 C bridge。
`ghostty_terminal_new` 改為直接接收行列數，不再傳 struct。要重新產生 bindings，
使用 bindgen 0.72.1 與未修改的 v0.9.5 headers 執行
`sh experiments/generate-herdr-bindings.sh /path/to/bindgen /path/to/herdr /path/to/zig-dir`。

如果 Rust mirror 缺少指定版本，只對建置指令設定
`RUSTUP_DIST_SERVER=https://static.rust-lang.org`。本次 Zig HTTP client 回報
`400 Bad Request` 或 `HttpConnectionClosing`。v0.9.5 可用 curl 將各相依套件的
archive 分別下載到空目錄，再從該版本的 `vendor/libghostty-vt` 執行
`zig fetch /absolute/path/to/archive.tar.gz`，間接依賴也要處理。逐一核對輸出雜湊
與各自 `build.zig.zon` 一致，才把 `zig-pkg` 絕對路徑以 `LIBGHOSTTY_VT_ZIG_SYSTEM_DIR`
傳給 builder。不要替換成未核對的 archive 或舊版 Ghostty 函式庫。

兩版在 Unix 開新 pane 時，優先採用非空的 `[terminal].default_shell`，再取 **server**
的 `SHELL`，最後才是 `/bin/sh`。Linux 上 `shell_mode = "auto"` 預設為 non-login。
變更 client 的環境變數不會重新設定既有 server。

## v0.9.1 相容性檢查 — 2026-09-23

當時上游的 stable 為 v0.9.1（`065ef9d6a531c49fb8bee7e818ef837065b21ee9`），
build 需要 Zig 0.16.0，而已審核的 i386 流程固定為 0.15.2。對精確 tag 做
patch-only 檢查時，`build.rs` 以及 Ghostty 的 `src/lib_vt.zig`、
`src/build/Config.zig`、`src/terminal/PageList.zig`、
`src/terminal/build_options.zig` 均無法套用原補丁。C ABI shim、allocator
workaround 與產生的 i586 bindings 需要依新版 Ghostty 重新審核。
因此 builder lock 保留 v0.9.0，尚未完成 0.9.1 build 或原裝置驗收。
共用 ARM64／x86_64 asset lock 更新供 OpenWrt 使用，不會開放未支援的 i386 安裝。


## 目前裝置上的安裝

已測試的 v0.8.2 產物如下：

| 欄位 | 值 |
|---|---|
| 路徑 | `~/.local/bin/herdr` |
| 版本 | `herdr 0.8.2` |
| Bytes | `21556492` |
| SHA-256 | `3ede5a4aed39470a67a66453b305f086bf51275c03d7bd0c16c513beb3dd9809` |

納管的 profile 會把 `~/.local/bin` 加入 `PATH`。手動安裝後開新的 login shell，
或重新載入：

```sh
. ~/.profile
command -v herdr
herdr --version
```

既有檔案採 install-only：在使用者明確選擇新的鎖定 release 前，bootstrap 與
update hook 都會保留可用 binary。

## 提供給使用者的方式

通過驗收的 iSH build 會放在本 repo 的 GitHub Releases。像
`herdr-ish-v0.9.0-r1` 的 release tag 可區分 upstream 版本與本相容包的 revision。
每個 release 包含 ELF32 binary、SHA-256 檔、build manifest 與 patch checksums。

確切 release 產物完成原版實機驗收後，維護者把生成的 row 加入
`config/assets.lock`、開啟 iSH `herdr` 選項並補 installer fixtures。使用者即可執行：

```sh
sh bootstrap.sh --manager sh --with herdr
```

Release row 尚未存在時，iSH 會刻意拒絕 `--with herdr`，避免 bootstrap 依賴未發布
產物，也避免把 host 建置／版本檢查誤當成實機驗收。

## 可重現的 v0.9.0 建置

在 x86_64 Linux 維護主機上，先查看完全鎖定的計畫；此指令不連網、不產生輸出檔：

```sh
sh scripts/build-herdr-ish.sh --print-plan
```

把已審查版本建置到新的輸出目錄：

```sh
sh scripts/build-herdr-ish.sh \
  --version v0.9.0 \
  --release-revision r1 \
  --output /tmp/herdr-ish
```

`config/herdr-build.lock` 固定 upstream tag commit、Rust／rust-src、Zig、bytes 與
SHA-256。Script clone 確切 commit、套用該版本與共用相容 patches、建置 i586 musl
binary、核對版本，並產生：

- `herdr-v0.9.0-ish-i386`
- `herdr-v0.9.0-ish-i386.sha256`
- `manifest.json`
- `patches.sha256`
- `assets-lock-row.txt`

## GitHub Actions：Herdr iSH artifact

若 GitHub 因長期沒有活動而暫停 workflow，請先到 Actions 選 **Enable workflow**。
每週排程與手動 `latest` 會比對兩份 lock。未收錄的 stable tag 只發出 warning，
不自動建置；API 錯誤或 tag 無效仍會失敗。變更 candidate lock、patch、建置腳本
或對應 workflow 的 PR 會自動建置 candidate。

1. 手動選 `candidate` 建置實驗版，或 `reviewed` 建置正式 lock 版本。
   Artifact 含 manifest 和校驗檔，保留 30 天；解壓後需恢復 binary 的執行權限。
   Candidate 不可發布。要升級正式版，先審查並更新預設 lock 與 patch，再從 `main` 建置 `reviewed`。
2. 在原版 iSH 實機驗收 reviewed artifact。記下 run ID、包裝 revision 及 **binary 本身**的 SHA-256，
   不要使用 ZIP 的雜湊。
3. 在相同的 `main` commit 執行 `publish`，提供 `source_run`、`release_revision`、
   `accepted_sha256` 並勾選 `device_accepted`。流程會下載並驗證先前的 reviewed artifact，
   不重新編譯或覆蓋已發布版本。若 `main` 已前進或 artifact 過期，需重新建置及實機驗收。

每個 upstream 新版都要更新 lock，並建立已審查的
`experiments/patches/herdr-VERSION-ish.patch`。Patch 套用、lock 驗證、建置與實機
驗收必須全部通過。這能明確呈現 upstream API、IPC 與 vendored Ghostty 的變更，
避免舊 iSH 假設被靜默沿用。

## 發布前驗收

透過可信任 SSH，在 iSH 原版 App 測試最終產物的確切 SHA-256：

1. 核對傳輸大小、SHA-256 與 `herdr --version`。
2. 啟動 named session 與 shell pane，檢查輸入輸出。
3. Detach 後 reattach 到相同 pane 與程序。
4. Resize SSH PTY，確認 pane 收到新尺寸。
5. 執行有期限的真實 agent 工作流程，結束時只停止測試建立的 session。
6. 重開 iSH，不替換使用者設定，再重做啟動／session 檢查。

把驗證層級記入 manifest 與[實驗結果](experiments.md)。
