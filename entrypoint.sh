#!/bin/bash
# ============================================================
# コンテナ起動時に実行されるスクリプト
# /opt/ComfyUI（コンテナ内の読み取り専用）を
# /tmp/ComfyUI（書き込み可能）へコピーする
# ============================================================

echo "=== LTX2.3-10Eros 環境を準備中 ==="

# /tmp/ComfyUI がなければ /opt からコピー
if [ ! -d "/tmp/ComfyUI" ]; then
    echo ">>> /opt/ComfyUI → /tmp/ComfyUI にコピー中..."
    cp -r /opt/ComfyUI /tmp/ComfyUI
    echo ">>> コピー完了"
else
    echo ">>> /tmp/ComfyUI が既に存在します。スキップ。"
fi

# モデルディレクトリを作成
mkdir -p /tmp/ComfyUI/models/{checkpoints,text_encoders,vae,loras,upscale_models}

echo "=== 準備完了 ==="
echo ""
echo "  ComfyUI の場所 : /tmp/ComfyUI"
echo "  モデルの場所   : /tmp/ComfyUI/models/"
echo ""

# 引数があればそれを実行、なければ bash を起動
exec "$@"
