FROM node:22-slim

# gws は native TLS（OS の CA ストア）を使うため、slim イメージに不足している
# CA 証明書を導入する（未導入だと UnknownIssuer で TLS 検証に失敗する）。
RUN apt-get update \
  && apt-get install -y --no-install-recommends ca-certificates \
  && rm -rf /var/lib/apt/lists/*

# Google Workspace CLI (gws) をインストール。再現性のためバージョンを固定。
RUN npm install -g @googleworkspace/cli@0.22.5

# ホスト側の作業ディレクトリをマウントする想定のパス
WORKDIR /workspace

# gws をそのままエントリポイントに。docker run 時の引数が gws の引数になる。
ENTRYPOINT ["gws"]
