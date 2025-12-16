"""
RunPodサーバーレス用のVOICEVOXハンドラー関数
このファイルをコンテナ内に配置し、RunPodのハンドラーとして使用します
"""

import runpod
import requests
import base64
from typing import Dict, Any


def handler(job: Dict[str, Any]) -> Dict[str, Any]:
    """
    RunPodのサーバーレスハンドラー関数

    Args:
        job: RunPodから渡されるジョブデータ
            {
                "input": {
                    "endpoint": "/speakers",  # VOICEVOXのエンドポイント
                    "method": "GET",          # HTTPメソッド
                    "params": {},             # クエリパラメータ（オプション）
                    "data": {}                # リクエストボディ（POST/PUT用）
                }
            }
            または
            {
                "input": {
                    "text": "こんにちは",
                    "speaker": 1,
                    "speed_scale": 1.0,
                    "pitch_scale": 0.0,
                    "intonation_scale": 1.0
                }
            }

    Returns:
        {
            "output": {...}  # VOICEVOXのAPIレスポンス
        }
    """
    input_data = job.get("input", {})

    # VOICEVOXのAPIベースURL（コンテナ内ではlocalhost）
    VOICEVOX_URL = "http://localhost:50021"

    # エンドポイントとメソッドが指定されている場合（/speakersなど）
    if "endpoint" in input_data:
        endpoint = input_data["endpoint"]
        method = input_data.get("method", "GET")
        params = input_data.get("params", {})
        data = input_data.get("data", {})

        url = f"{VOICEVOX_URL}{endpoint}"

        try:
            if method.upper() == "GET":
                response = requests.get(url, params=params, timeout=30)
            elif method.upper() == "POST":
                response = requests.post(url, json=data, params=params, timeout=30)
            else:
                return {"error": f"サポートされていないHTTPメソッド: {method}"}

            response.raise_for_status()

            # バイナリデータ（音声ファイルなど）の場合はbase64エンコード
            if response.headers.get("content-type", "").startswith("audio/"):
                return {
                    "output": {
                        "audio": base64.b64encode(response.content).decode("utf-8"),
                        "content_type": response.headers.get("content-type"),
                    }
                }
            else:
                return {"output": response.json()}

        except requests.exceptions.RequestException as e:
            return {"error": f"VOICEVOX API呼び出しエラー: {str(e)}"}

    # 音声合成のショートカット形式
    elif "text" in input_data:
        text = input_data["text"]
        speaker = input_data.get("speaker", 1)
        speed_scale = input_data.get("speed_scale", 1.0)
        pitch_scale = input_data.get("pitch_scale", 0.0)
        intonation_scale = input_data.get("intonation_scale", 1.0)

        try:
            # 1. audio_queryを取得
            audio_query_url = f"{VOICEVOX_URL}/audio_query"
            audio_query_params = {"text": text, "speaker": speaker}
            audio_query_response = requests.post(
                audio_query_url, params=audio_query_params, timeout=30
            )
            audio_query_response.raise_for_status()
            audio_query = audio_query_response.json()

            # パラメータを設定
            audio_query["speedScale"] = speed_scale
            audio_query["pitchScale"] = pitch_scale
            audio_query["intonationScale"] = intonation_scale

            # 2. synthesisで音声を生成
            synthesis_url = f"{VOICEVOX_URL}/synthesis"
            synthesis_params = {"speaker": speaker}
            synthesis_response = requests.post(
                synthesis_url, params=synthesis_params, json=audio_query, timeout=60
            )
            synthesis_response.raise_for_status()

            # 音声データをbase64エンコード
            audio_base64 = base64.b64encode(synthesis_response.content).decode("utf-8")

            return {"output": {"audio": audio_base64, "content_type": "audio/wav"}}

        except requests.exceptions.RequestException as e:
            return {"error": f"音声合成エラー: {str(e)}"}

    else:
        return {
            "error": "無効な入力データです。'endpoint'または'text'を指定してください。"
        }


# RunPodのサーバーレスワーカーを起動
if __name__ == "__main__":
    runpod.serverless.start({"handler": handler})
