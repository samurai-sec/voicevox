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
RUN echo '#!/bin/bash\n\
# VOICEVOXエンジンをバックグラウンドで起動\n\
/opt/voicevox/run.sh &\n\
VOICEVOX_PID=$!\n\
\n\
# VOICEVOXが起動するまで待機\n\
echo "VOICEVOXエンジンの起動を待っています..."\n\
for i in {1..60}; do\n\
    if curl -s http://localhost:50021/version > /dev/null; then\n\
        echo "VOICEVOXエンジンが起動しました"\n\
        break\n\
    fi\n\
    sleep 1\n\
done\n\
\n\
# RunPodのハンドラーを起動\n\
python3 /app/handler.py\n\
' > /app/start.sh && chmod +x /app/start.sh

WORKDIR /app

# エントリーポイント
CMD ["/app/start.sh"]

