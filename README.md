# RunPodサーバーレスでVOICEVOXをデプロイする方法

## デプロイ手順

### 1. Dockerイメージをビルド

```bash
docker build -t your-username/voicevox-runpod:latest .
docker push your-username/voicevox-runpod:latest
```

### 2. RunPodでデプロイ

1. RunPodのダッシュボードにログイン
2. 「Serverless」→「Create Endpoint」をクリック
3. 以下の設定を行う：
   - **Container Image**: `your-username/voicevox-runpod:latest`
   - **GPU**: 必要に応じて選択
   - **Container Disk**: 適切なサイズを選択
   - **Handler**: `/app/handler.py`

## ファイル構成

```
voicevox/
├── handler.py      # RunPodサーバーレス用のハンドラー関数
├── Dockerfile      # Dockerイメージの定義
├── .gitignore      # Gitで無視するファイル
└── README.md       # このファイル
```

