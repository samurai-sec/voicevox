# RunPodサーバーレス用のDockerfile
# VOICEVOXエンジンとハンドラー関数を含む

FROM voicevox/voicevox_engine:nvidia-ubuntu20.04-latest

# 必要なパッケージをインストール
RUN apt-get update && apt-get install -y \
    python3-pip \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Pythonパッケージをインストール
RUN pip3 install --no-cache-dir \
    runpod \
    requests

# ハンドラー関数をコピー
COPY handler.py /app/handler.py

# VOICEVOXエンジンを起動するスクリプト
# RunPodのサーバーレス環境では、ハンドラーが継続的に実行されるため、コンテナは停止しません
RUN echo '#!/bin/bash\n\
set -e\n\
\n\
# シグナルハンドラーを設定（コンテナ終了時にVOICEVOXエンジンも終了）\n\
cleanup() {\n\
    echo "コンテナを終了します..."\n\
    if [ ! -z "$VOICEVOX_PID" ]; then\n\
        kill $VOICEVOX_PID 2>/dev/null || true\n\
    fi\n\
    exit 0\n\
}\n\
trap cleanup SIGTERM SIGINT\n\
\n\
# VOICEVOXエンジンをバックグラウンドで起動\n\
cd /opt/voicevox_engine\n\
gosu user /opt/python/bin/python3 ./run.py --use_gpu --voicelib_dir /opt/voicevox_core/ --runtime_dir /opt/onnxruntime/lib --host 0.0.0.0 --port 50021 &\n\
VOICEVOX_PID=$!\n\
\n\
# VOICEVOXが起動するまで待機\n\
echo "VOICEVOXエンジンの起動を待っています..."\n\
for i in {1..120}; do\n\
    if curl -s http://localhost:50021/version > /dev/null 2>&1; then\n\
        echo "VOICEVOXエンジンが起動しました"\n\
        break\n\
    fi\n\
    if [ $i -eq 120 ]; then\n\
        echo "警告: VOICEVOXエンジンの起動確認に失敗しました（タイムアウト）"\n\
        echo "プロセス状態を確認:"\n\
        ps aux | grep -E "python|voicevox" | grep -v grep || true\n\
    fi\n\
    sleep 1\n\
done\n\
\n\
# RunPodのハンドラーを起動（継続的に実行される）\n\
cd /app\n\
python3 handler.py\n\
' > /app/start.sh && chmod +x /app/start.sh

WORKDIR /app

# エントリーポイント
CMD ["/app/start.sh"]

