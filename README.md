# game-dev-setup

Windows パソコンで制作したゲームを GitHub で管理するための **環境構築スクリプト** と **Antigravity スキル / プラグイン** です。
新しいパソコンでも GitHub 上のこのリポジトリを参照するだけで、同じ Git / GitHub CLI 環境をすぐに再現できます。

## この環境で揃うもの

- **Git（MinGit）**: `winget` を使って管理者権限（UAC）なしで導入
- **GitHub CLI（`gh`）**: 公式ポータブル ZIP を SHA-256 チェックサム検証付きで `%LOCALAPPDATA%\Programs\gh` に導入
- **GitHub ブラウザ認証**: Chrome などでログイン済みの GitHub セッションを使った `gh auth login --web`（HTTPS 認証）
- **Git グローバル設定**:
  - `user.name`（GitHub アカウント名から自動取得）
  - `user.email`（プライバシー保護のため `<id>+<login>@users.noreply.github.com` を自動設定）
  - `init.defaultBranch = main`
  - `core.autocrlf = input`
  - `gh auth setup-git` による認証ヘルパー連携

---

## 新しいパソコンでのセットアップ方法

事前に **Chrome などで GitHub にログインしておく** と認証がスムーズです。

### 方法 A：Antigravity に設定を任せる（おすすめ）

新しいパソコンの Antigravity で、次のどちらかを行ってください。

1. **チャットでそのまま依頼する**
   > `https://github.com/kawachilab-hub/game-dev-setup` を見て、このパソコンにも同じ Git / GitHub 環境を整えてください。
2. **プラグインとして恒久導入する**（Git 導入後、または ZIP 展開後）
   ```powershell
   git clone https://github.com/kawachilab-hub/game-dev-setup.git "$env:USERPROFILE\.gemini\config\plugins\game-dev-setup"
   ```
   導入後は、Antigravity 上で「このPCに Git と GitHub CLI を導入して初期設定して」と頼むだけでスキルが動作します。

### 方法 B：PowerShell から直接セットアップする

1. このリポジトリをクローンするか、右上の **Code → Download ZIP** からダウンロードして展開します。
2. 展開したフォルダで PowerShell を開き、セットアップスクリプトを実行します。

```powershell
# まず現状の確認だけしたい場合（変更は行いません）
powershell -ExecutionPolicy Bypass -File .\skills\github-env-setup\scripts\setup-github-env.ps1 -DryRun

# 本番実行
powershell -ExecutionPolicy Bypass -File .\skills\github-env-setup\scripts\setup-github-env.ps1
```

実行中にブラウザ認証が始まったら、画面に表示される **8桁のワンタイムコード** をコピーし、Chrome で `https://github.com/login/device` を開いて承認してください。

> **注意**: セットアップ完了後、すでに開いていたターミナルやエディタでは `Path` の更新が反映されないことがあります。コマンドが見つからない場合は一度アプリやターミナルを開き直してください。

---

## ファイル構成

```text
game-dev-setup/
├── plugin.json                                         # Antigravity プラグイン定義
├── README.md                                           # この手順書
├── .gitignore
├── .gitattributes
└── skills/
    └── github-env-setup/
        ├── SKILL.md                                    # Antigravity スキル定義
        ├── scripts/
        │   └── setup-github-env.ps1                    # 自動セットアップスクリプト
        └── references/
            └── web-game-templates.md                   # Web ゲーム向けテンプレート集
```

## 動作確認コマンド

```powershell
git --version
gh --version
gh auth status
git config --global --list
```
