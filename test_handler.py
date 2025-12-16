"""
ハンドラー関数をローカルでテストするスクリプト
Dockerイメージをビルドする前に、ハンドラー関数が正しく動作するか確認できます
"""

import sys
import json
from handler import handler

# テスト用のジョブデータ
test_jobs = [
    # 話者一覧を取得するテスト
    {
        "input": {
            "endpoint": "/speakers",
            "method": "GET"
        }
    },
    # 音声合成のテスト
    {
        "input": {
            "text": "こんにちは、これはテストです。",
            "speaker": 1,
            "speed_scale": 1.0,
            "pitch_scale": 0.0,
            "intonation_scale": 1.0
        }
    }
]

def test_handler():
    """ハンドラー関数をテスト"""
    print("=== ハンドラー関数のテスト ===\n")
    
    for i, job in enumerate(test_jobs, 1):
        print(f"--- テスト {i} ---")
        print(f"入力: {json.dumps(job, indent=2, ensure_ascii=False)}")
        print("\n実行中...")
        
        try:
            result = handler(job)
            print(f"結果: {json.dumps(result, indent=2, ensure_ascii=False)}")
            
            # エラーチェック
            if "error" in result:
                print(f"❌ エラー: {result['error']}")
            else:
                print("✅ 成功")
                
        except Exception as e:
            print(f"❌ 例外が発生しました: {e}")
            import traceback
            traceback.print_exc()
        
        print("\n" + "="*50 + "\n")

if __name__ == "__main__":
    # VOICEVOXエンジンが起動しているか確認
    import requests
    try:
        response = requests.get("http://localhost:50021/version", timeout=5)
        if response.status_code == 200:
            print("✅ VOICEVOXエンジンが起動しています\n")
        else:
            print("⚠️  VOICEVOXエンジンに接続できません\n")
    except:
        print("⚠️  VOICEVOXエンジンが起動していません")
        print("   ローカルでVOICEVOXエンジンを起動してからテストしてください\n")
        sys.exit(1)
    
    test_handler()

