# gws (Dockerized Google Workspace CLI)

[`@googleworkspace/cli`](https://www.npmjs.com/package/@googleworkspace/cli) の `gws`
コマンドを Docker コンテナ内に隔離して実行するための構成です。
秘密鍵（サービスアカウント）やその権限をホスト環境から切り離し、AI エージェントに
ローカル環境を直接触らせずに Google Workspace を操作させたい場合に向いています。

## 構成

| ファイル     | 役割 |
|--------------|------|
| `Dockerfile` | `gws` をインストールしたイメージ定義 |
| `bin/gws`    | `docker run ...` を呼ぶだけのホスト側ラッパー |
| `.dockerignore` | ビルドコンテキストから秘密情報・不要物を除外 |

## 1. イメージのビルド

```bash
docker build -t my-gws-cli .
```

## 2. サービスアカウント鍵を用意

鍵はイメージに焼き込まず、実行時に読み取り専用でマウントします。デフォルトの
参照先は `~/.config/gws/service-account-key.json` です。

```bash
mkdir -p ~/.config/gws
cp /path/to/service-account-key.json ~/.config/gws/service-account-key.json
chmod 600 ~/.config/gws/service-account-key.json
```

別の場所に置きたい場合は `GWS_SA_KEY` で上書きできます。

## 3. ラッパーを PATH に通す

```bash
chmod +x bin/gws
# 例: このリポジトリの bin を PATH に追加
export PATH="$PWD/bin:$PATH"
```

これで Codex CLI などのエージェントは、Docker を意識せず通常どおり `gws ...` を
実行できます。

```bash
gws drive files list
```

## 環境変数

| 変数        | 既定値                                  | 説明 |
|-------------|------------------------------------------|------|
| `GWS_IMAGE` | `my-gws-cli`                             | 使用する Docker イメージ名 |
| `GWS_SA_KEY`| `~/.config/gws/service-account-key.json` | マウントするサービスアカウント鍵のパス |

## 補足

- カレントディレクトリは `/workspace` としてマウントされるため、
  ファイルのダウンロード/アップロードはそのディレクトリ基準で行われます。
- コンテナはホストの UID/GID で実行するため、生成ファイルが root 所有に
  ならないようにしています。
