# nvim-vscode-layout

VS Code のような「エクスプローラー / エディタ / ターミナル」3カラムレイアウトを
起動時に自動構築する Neovim 設定です。中央下部に操作用ターミナル、右側に
AI エージェント用ターミナル(例: Claude Code などの CLI エージェント)を
配置し、Neovim だけで VS Code に近い開発体験を再現することを目指しています。

## 特徴

- 起動時に **左:中央:右 = 2:5:3** の3カラムレイアウトを自動構築
  - 左側: ファイルエクスプローラー (nvim-tree, 全面)
  - 中央上部: テキストエディタ(通常のバッファ編集領域)
  - 中央下部: 操作用ターミナル (toggleterm, 水平分割)
  - 右側: AI エージェント用ターミナル (toggleterm, 垂直分割)
- 各ターミナル領域(ペイン)は内部に複数のターミナルインスタンス(タブ)を
  保持でき、ウィンドウ構成を保ったままバッファだけを差し替えて切り替え可能
- `gt` / `gT` を VS Code のタブ切り替え相当として、ファイルタブ(バッファ)や
  ターミナルタブの切り替えに利用
- `:q` / `:bd` を「ウィンドウは維持したままエディタのタブだけを閉じる」
  VSCodeVim 風の挙動に変更
- ウィンドウリサイズ時もレイアウト比率を自動で再調整

詳しいキー操作は [USAGE.md](./USAGE.md) を参照してください。

## 必要要件

- [Neovim](https://neovim.io/) 0.9 以降推奨
- `git`(プラグインマネージャ [lazy.nvim](https://github.com/folke/lazy.nvim) の
  自動インストールに使用)
- [Nerd Font](https://www.nerdfonts.com/) 対応フォント
  (ファイルアイコン表示に `nvim-web-devicons` を使用しているため)
- ターミナルで利用したい CLI ツール(任意)
  - 右側の AI エージェント用ターミナルで使う CLI エージェント(例: Claude Code)など

## セットアップ

1. 既存の Neovim 設定がある場合はバックアップしてください。

   ```sh
   mv ~/.config/nvim ~/.config/nvim.bak
   ```

2. このリポジトリを `~/.config/nvim` に配置します。

   ```sh
   git clone <このリポジトリのURL> ~/.config/nvim
   ```

3. Neovim を起動します。初回起動時に
   [lazy.nvim](https://github.com/folke/lazy.nvim) が自動的にブートストラップされ、
   続けて `lazy-lock.json` に記録されたバージョンのプラグインが自動インストールされます。

   ```sh
   nvim
   ```

4. プラグインのインストール完了後、Neovim を再起動すると
   VS Code 風のレイアウトが自動構築されます。

## ディレクトリ構成

```
.
├── init.lua                 エントリーポイント(各モジュールの読み込み)
├── lazy-lock.json            プラグインのバージョン固定ファイル
└── lua
    ├── config
    │   ├── options.lua       基本オプション(行番号、クリップボード連携 等)
    │   ├── keymaps.lua       キーマップ・ユーザーコマンド定義
    │   ├── lazy.lua           lazy.nvim のブートストラップ・セットアップ
    │   └── layout.lua        VS Code 風レイアウトの自動構築ロジック
    └── plugins
        ├── colorscheme.lua   vscode.nvim(カラースキーム)
        ├── nvim-tree.lua     ファイルエクスプローラー
        ├── bufferline.lua    ファイルタブ(バッファ)UI
        ├── lualine.lua       ステータスライン
        └── toggleterm.lua    ターミナル管理
```

## 使用しているプラグイン

| プラグイン | 役割 |
| --- | --- |
| [lazy.nvim](https://github.com/folke/lazy.nvim) | プラグインマネージャ |
| [vscode.nvim](https://github.com/Mofiqul/vscode.nvim) | VS Code 風カラースキーム |
| [nvim-tree.lua](https://github.com/nvim-tree/nvim-tree.lua) | ファイルエクスプローラー |
| [bufferline.nvim](https://github.com/akinsho/bufferline.nvim) | ファイルタブ(バッファ)UI |
| [lualine.nvim](https://github.com/nvim-lualine/lualine.nvim) | ステータスライン |
| [toggleterm.nvim](https://github.com/akinsho/toggleterm.nvim) | ターミナル管理 |
| [nvim-web-devicons](https://github.com/nvim-tree/nvim-web-devicons) | ファイルアイコン表示 |

## ライセンス

このリポジトリのライセンスは未設定です。公開時に必要に応じて `LICENSE` を追加してください。
