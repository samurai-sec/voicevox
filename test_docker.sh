#!/bin/bash
# Dockerイメージをビルドしてローカルでテストするスクリプト

set -e

IMAGE_NAME="voicevox-runpod:test"
CONTAINER_NAME="voicevox-test"

echo "=== Dockerイメージをビルド ==="
docker build -t $IMAGE_NAME .

echo ""
echo "=== コンテナを起動 ==="
# 既存のコンテナがあれば削除
docker rm -f $CONTAINER_NAME 2>/dev/null || true

# VOICEVOXエンジンだけを起動（RunPodのハンドラーは起動しない）
# ローカルテストではCPUモードで実行（GPUが利用できない場合があるため）
docker run -d --name $CONTAINER_NAME -p 50021:50021 \
    voicevox-runpod:test \
    bash -c "cd /opt/voicevox_engine && gosu user /opt/python/bin/python3 ./run.py --voicelib_dir /opt/voicevox_core/ --runtime_dir /opt/onnxruntime/lib --host 0.0.0.0 --port 50021"

echo "VOICEVOXエンジンの起動を待っています..."
# VOICEVOXエンジンが起動するまで待機（最大120秒）
for i in {1..120}; do
    if docker exec $CONTAINER_NAME curl -s http://localhost:50021/version > /dev/null 2>&1; then
        echo "✅ VOICEVOXエンジンが起動しました"
        break
    fi
    if [ $i -eq 120 ]; then
        echo "❌ VOICEVOXエンジンの起動に失敗しました（タイムアウト）"
        echo "コンテナのログを確認してください:"
        docker logs $CONTAINER_NAME | tail -20
        docker stop $CONTAINER_NAME
        docker rm $CONTAINER_NAME
        exit 1
    fi
    echo -n "."
    sleep 1
done
echo ""

echo ""
echo "=== テスト実行 ==="
echo "テスト1: 話者一覧を取得"
docker exec $CONTAINER_NAME python3 -c "
import json
import sys
sys.path.insert(0, '/app')
from handler import handler

job = {
    'input': {
        'endpoint': '/speakers',
        'method': 'GET'
    }
}
result = handler(job)
if 'error' in result:
    print('❌ エラー:', result['error'])
    sys.exit(1)
elif 'output' in result:
    print('✅ 成功: 話者一覧を取得しました')
    speakers = result['output']
    if isinstance(speakers, list) and len(speakers) > 0:
        print(f'話者数: {len(speakers)}')
        print(f'最初の話者: {speakers[0].get(\"name\", \"N/A\") if isinstance(speakers[0], dict) else \"N/A\"}')
    else:
        print('話者データ:', json.dumps(speakers, indent=2, ensure_ascii=False)[:200])
    sys.exit(0)
else:
    print('❌ 予期しない結果:', json.dumps(result, indent=2, ensure_ascii=False))
    sys.exit(1)
"

TEST1_RESULT=$?

if [ $TEST1_RESULT -eq 0 ]; then
    echo "✅ テスト1: 成功"
else
    echo "❌ テスト1: 失敗"
fi

echo ""
echo "テスト2: 音声合成（VOICEVOXエンジンの初期化を待機）"
sleep 5  # エンジンの初期化を待つ
docker exec $CONTAINER_NAME python3 -c "
import json
import sys
import time
import requests
sys.path.insert(0, '/app')
from handler import handler

# まず、audio_queryが利用可能か確認
for i in range(10):
    try:
        response = requests.get('http://localhost:50021/speakers', timeout=5)
        if response.status_code == 200:
            break
    except:
        pass
    time.sleep(1)

job = {
    'input': {
        'text': 'こんにちは',
        'speaker': 1
    }
}
result = handler(job)
if 'error' in result:
    print('❌ エラー:', result['error'])
    # エラーの詳細を確認
    if '500' in result['error']:
        print('   注: VOICEVOXエンジンの初期化が完了していない可能性があります')
        print('   実際のRunPod環境では、コールドスタート時に自動的に待機します')
    sys.exit(1)
elif 'output' in result and 'audio' in result['output']:
    audio_size = len(result['output']['audio'])
    print(f'✅ 成功: 音声データが生成されました（base64エンコード済み、{audio_size}文字）')
    sys.exit(0)
else:
    print('❌ 予期しない結果:', json.dumps(result, indent=2, ensure_ascii=False))
    sys.exit(1)
"

TEST2_RESULT=$?

if [ $TEST2_RESULT -eq 0 ]; then
    echo "✅ テスト2: 成功"
else
    echo "❌ テスト2: 失敗"
fi

echo ""
echo "=== コンテナを停止 ==="
docker stop $CONTAINER_NAME
docker rm $CONTAINER_NAME

echo ""
if [ $TEST1_RESULT -eq 0 ] && [ $TEST2_RESULT -eq 0 ]; then
    echo "✅ すべてのテストが成功しました！"
    exit 0
else
    echo "❌ 一部のテストが失敗しました"
    exit 1
fi

