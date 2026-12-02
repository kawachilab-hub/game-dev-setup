---
name: github-env-setup
description: >-
  Windows 環境に管理者権限なしで Git (MinGit) と GitHub CLI (gh) を導入し、
  ブラウザ認証と Git 初期設定・ゲーム開発用リポジトリ作成を行うスキル。
  別の PC で同じ GitHub 管理環境を再現したいとき、または新しいゲーム制作環境を整えるときに使用する。
---

# GitHub Environment Setup (Windows / Non-Admin Friendly)

別の PC でも同じ開発環境を再現するためのセットアップ手順です。
管理者権限（UAC プロンプト）で止まることを避けるため、以下の構成で導入します。

- **Git**: `winget` 経由の `Git.MinGit`（ポータブル版、Git Credential Manager 内蔵）
- **GitHub CLI (`gh`)**: GitHub Releases 公式 ZIP を SHA-256 検証して `%LOCALAPPDATA%\Programs\gh` へ展開
- **認証**: Chrome などのログイン済みブラウザを使った `gh auth login --web`（HTTPS プロトコル）
- **Git 設定**: `gh api user` からアカウント情報を取得し、GitHub の `noreply` メールと `init.defaultBranch = main` を設定

## 手順

### 1. 自動セットアップスクリプトの実行（推奨）

付属スクリプト [setup-github-env.ps1](./scripts/setup-github-env.ps1) を実行します。
事前に状態だけ確認したい場合は `-DryRun` を付けます。

```powershell
# 変更せずに現状確認（DryRun）
powershell -ExecutionPolicy Bypass -File .\skills\github-env-setup\scripts\setup-github-env.ps1 -DryRun

# 実際のセットアップを実行
powershell -ExecutionPolicy Bypass -File .\skills\github-env-setup\scripts\setup-github-env.ps1
```

スクリプトが未認証を検知すると、`gh auth login --hostname github.com --git-protocol https --web` が起動し、ワンタイムコード（8桁）と URL (`https://github.com/login/device`) が表示されます。
GitHub にログイン済みの Chrome で URL を開き、コードを入力して承認してください。

### 2. 手動で実行する場合の要点

スクリプトを使わずコマンドを個別に実行する場合は、以下を順番に行います。

1. `MinGit` の導入:
   ```powershell
   winget install --id Git.MinGit -e --source winget --accept-source-agreements --accept-package-agreements
   ```
2. `gh` ポータブル ZIP の展開先 `%LOCALAPPDATA%\Programs\gh\bin` をユーザー `Path` に追加。
3. ブラウザ認証と Git 連携:
   ```powershell
   gh auth login --hostname github.com --git-protocol https --web
   gh auth setup-git
   ```
4. Git グローバル設定（`user.email` は `<id>+<login>@users.noreply.github.com` 推奨）:
   ```powershell
   git config --global user.name "<login>"
   git config --global user.email "<id>+<login>@users.noreply.github.com"
   git config --global init.defaultBranch main
   git config --global core.autocrlf input
   ```

### 3. 新しいゲーム用リポジトリを作る場合

Web 系ゲーム（HTML / JavaScript / TypeScript 等）の新規リポジトリを作成する場合は、[web-game-templates.md](./references/web-game-templates.md) の `.gitignore`・`.gitattributes` テンプレートを参照してください。

## 検証チェックリスト

セットアップ完了後、以下がすべてエラーなく表示されることを確認します（`Path` 反映のため、必要に応じてターミナルを開き直してください）。

```powershell
git --version
gh --version
gh auth status
git config --global --list
```
