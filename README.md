# Neovim VS Code風レイアウト構成 セットアップ手順

対象環境: Windows 11 + WSL2 (AlmaLinux 9)

```
+--------+------------------------+----------+
|        |                        |          |
|        |   エディタ (約70%)     |          |
| Explor |                        | Claude   |
| -er    +------------------------+ Code /   |
|        |   ターミナル (約30%)   | kiro CLI |
|        |                        |          |
+--------+------------------------+----------+
```

- 左ペイン: Neo-tree(ファイルエクスプローラー)
- 中央上部: 通常のテキストエディタ
- 中央下部: 汎用ターミナル(高さ約30%)
- 右ペイン: Claude Code / kiro CLI 用ターミナル(幅約28%)

---

## 0. 事前準備(Windows側)

アイコンやテーマを正しく表示するため、**Windows側のWindows Terminalに Nerd Font を設定**してください
(WSL内にフォントを入れても描画するのはWindows側のターミナルのため意味がありません)。

1. [Nerd Fonts](https://www.nerdfonts.com/font-downloads) から好きなフォント(例: `JetBrainsMono Nerd Font`)をダウンロードしてWindowsにインストール
2. Windows Terminal の設定 → AlmaLinux(WSL)プロファイル → フォント を上記フォントに変更

---

## 1. AlmaLinux 9 (WSL) 側の準備

```bash
sudo dnf install -y epel-release
sudo dnf install -y git curl unzip tar gcc make ripgrep fd-find nodejs npm
```

- `ripgrep` / `fd-find`: Telescope等の検索系プラグインを将来使う場合に必要(入れておくと安心)
- `nodejs` / `npm`: Claude Code CLI のインストールに必要(Node.js 22以上が必須です)

Node.js のバージョンを確認し、22未満であれば nvm 等でアップデートしてください。

```bash
node -v
```

AlmaLinux 9 標準/EPELリポジトリのNode.jsが古い場合は [NodeSource](https://github.com/nodesource/distributions) や `nvm` の利用を検討してください。

---

## 2. Neovim 本体のインストール

AlmaLinux 9 の dnf リポジトリのNeovimは古いバージョンのことが多く、Neo-tree等の最新プラグインが動作しないことがあります。
GitHub公式リリースの最新安定版(執筆時点 v0.12.4)を直接導入するのが確実です。

```bash
cd /tmp
curl -LO https://github.com/neovim/neovim/releases/latest/download/nvim-linux-x86_64.tar.gz
sudo mkdir -p /opt/nvim
sudo tar -C /opt/nvim --strip-components=1 -xzf nvim-linux-x86_64.tar.gz

# PATHを通す
echo 'export PATH="/opt/nvim/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

nvim --version   # NVIM v0.12.x のように表示されればOK
```

---

## 3. Claude Code CLI のインストール

```bash
npm install -g @anthropic-ai/claude-code
claude --version
```

初回起動時に認証(ログイン)が求められるので、案内に従ってください。

> **kiro CLI について**: 執筆時点で正確なインストール手順を確認できていません。
> 公式ドキュメント・配布元の案内に従ってインストールし、`kiro` コマンドがPATHに通った状態にしてください。
> 本設定では「右ペインのターミナルで `claude` または `kiro` というコマンドを実行するだけ」なので、
> コマンド名さえ合っていればそのまま使えます。

---

## 4. Neovim設定ファイルの配置

このzipに含まれる `nvim-config/` の中身を `~/.config/nvim/` に配置します。

```bash
mkdir -p ~/.config/nvim
cp -r nvim-config/* ~/.config/nvim/
```

既存の `~/.config/nvim` がある場合は事前にバックアップしてください。

```bash
mv ~/.config/nvim ~/.config/nvim.bak   # 既存設定がある場合
```

---

## 5. 初回起動

```bash
nvim
```

初回起動時に `lazy.nvim` が自動でクローンされ、続けてプラグイン(Neo-tree, toggleterm, vscode.nvim等)が
自動インストールされます。インストール画面が表示されるので完了するまで待ち、`q` で閉じてください。

**引数なしで `nvim` を起動する、または `nvim .` のようにディレクトリを指定して起動すると、
自動的に4ペインのIDEレイアウトが構築されます。**
(`nvim ファイル名` のように特定の1ファイルだけを開いた場合はレイアウトを自動発動しません。
 その場合も `<Space>ide` で手動発動できます)

---

## 6. キーマップ一覧(リーダーキーは `<Space>`)

| キー | 動作 |
|---|---|
| `<Space>ide` | VS Code風の4ペインレイアウトを(再)構築 |
| `<Space>e` | 左ペイン(Neo-tree)の表示/非表示 |
| `<Space>ac` | 右ペインで `claude` (Claude Code) を起動 |
| `<Space>ak` | 右ペインで `kiro` (kiro CLI) を起動 |
| `<Space>tt` | 中央下部ターミナルの表示/非表示(プロセスは維持) |
| `Ctrl+h/j/k/l` | ペイン間移動(ノーマルモード) |
| `Ctrl+h/j/k/l` | ペイン間移動(ターミナルの中からでも移動可能) |
| `Ctrl+q` (ターミナル内) | ターミナルのノーマルモードへ抜ける(通常の `Ctrl+\ Ctrl+n` の簡易版) |
| `Ctrl+\` | どこからでも呼び出せる簡易フローティングターミナル(toggleterm) |
| `Shift+L` / `Shift+H` | 次/前のバッファ(タブ)に切り替え |

`Esc` はターミナルモードでは意図的に奪っていません。Claude CodeやkiroのようなTUIアプリ内で
`Esc` を使った操作(入力キャンセル等)ができるようにするためです。ターミナルの操作モードから
抜けたい時は `Ctrl+q` または `Ctrl+\` → `Ctrl+n` を使ってください。

---

## 7. 補足・カスタマイズポイント

- **各ペインのサイズ比率**: `lua/config/layout.lua` の `RIGHT_WIDTH_RATIO` (右ペイン幅) /
  `BOTTOM_HEIGHT_RATIO` (下部ターミナル高さ)、`lua/plugins/neo-tree.lua` の `window.width` (左ペイン幅) を編集してください。
- **クリップボード連携**: `set clipboard=unnamedplus` を設定していますが、WSL環境でWindows側クリップボードと
  同期するには [win32yank](https://github.com/equalsraf/win32yank) の導入を推奨します(必須ではありません)。
- **自動レイアウトを常に発動させたい場合**: `lua/config/layout.lua` 内の `VimEnter` autocmd の条件式を
  `true` に変えれば、ファイルを指定して開いた場合も含め常に発動します。
- **LSP・自動補完は含まれていません**: 今回はご要望のレイアウト構築に絞った最小構成です。
  VS Code同等の補完・定義ジャンプ等が欲しい場合は `mason.nvim` + `nvim-lspconfig` + `nvim-cmp`(または `blink.cmp`)
  の追加をおすすめします。必要であれば追加設定も作成できますのでお知らせください。
