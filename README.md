# RunPodサーバーレスでVOICEVOXをデプロイする方法

## デプロイ手順

**注意**: Gitでpushするだけではデプロイできません。Dockerイメージをビルドしてプッシュする必要があります。

### 1. Dockerイメージをビルドしてプッシュ

```bash
# Docker Hubにログイン（初回のみ）
docker login

# Dockerイメージをビルド
docker build -t your-username/voicevox-runpod:latest .

# Docker Hubにプッシュ
docker push your-username/voicevox-runpod:latest
```

**注意**: `your-username`はDocker Hubのユーザー名に置き換えてください。

### 2. ローカルでテスト（オプション）

ビルドしたDockerイメージをローカルでテストできます：

```bash
# テストスクリプトを実行
./test_docker.sh
```

または、VOICEVOXエンジンがローカルで起動している場合：

```bash
# ハンドラー関数を直接テスト
python3 test_handler.py
```

### 3. RunPodでデプロイ

1. RunPodのダッシュボードにログイン
2. 「Serverless」→「Create Endpoint」をクリック
3. 以下の設定を行う：
   - **Container Image**: `your-username/voicevox-runpod:latest`（Docker Hubのイメージ名）
   - **GPU**: 必要に応じて選択
   - **Container Disk**: 適切なサイズを選択
   - **Handler**: `/app/handler.py`

## ファイル構成

```
voicevox/
├── handler.py      # RunPodサーバーレス用のハンドラー関数
├── Dockerfile      # Dockerイメージの定義
├── test_handler.py # ローカルテスト用スクリプト
├── test_docker.sh  # Dockerイメージテスト用スクリプト
├── .gitignore      # Gitで無視するファイル
└── README.md       # このファイル
```


---

docker build -t naohikob/voicevox-runpod:v0.1 .  
docker push naohikob/voicevox-runpod:v0.1
