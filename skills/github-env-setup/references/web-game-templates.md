# Web 系ゲーム向けリポジトリテンプレート

HTML / JavaScript / TypeScript などで新しいゲームを `WORKSPACE` 配下に作成する際の標準構成です。

## 推奨 `.gitignore`

```gitignore
# Dependencies
node_modules/
.pnpm-store/

# Build outputs
dist/
build/
out/
.vite/

# Logs & caches
*.log
npm-debug.log*
yarn-debug.log*
pnpm-debug.log*
.eslintcache
.cache/

# Env & local secrets
.env
.env.local
.env.*.local

# OS & editor files
.DS_Store
Thumbs.db
desktop.ini
.vscode/*
!.vscode/extensions.json
!.vscode/settings.json
```

## 推奨 `.gitattributes`

```gitattributes
* text=auto eol=lf
*.ps1 text eol=crlf
*.bat text eol=crlf
*.cmd text eol=crlf

# Binary game assets
*.png binary
*.jpg binary
*.jpeg binary
*.webp binary
*.gif binary
*.ico binary
*.wav binary
*.mp3 binary
*.ogg binary
*.woff2 binary
```

## 新規リポジトリ作成・初回プッシュ手順

```powershell
# 1. WORKSPACE 内にゲーム用フォルダを作成
mkdir c:\Users\kawac\WORKSPACE\my-game
cd c:\Users\kawac\WORKSPACE\my-game

# 2. Git 初期化と初回コミット
git init
git add .
git commit -m "Initial commit"

# 3. GitHub 上にリポジトリを作成してプッシュ（public または private）
gh repo create my-game --private --source=. --remote=origin --push
```
