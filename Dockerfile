# ============================================================
# Paperspace Gradient 用 ComfyUI ベースイメージ
# 対象モデル : LTX2.3-10Eros (A4000 / VRAM 16GB)
# Python 3.13 + PyTorch 2.8.0 + CUDA 12.8
# 含む: xformers / sage-attention / flash-attention /
#        llama-cpp-python / ComfyUI / カスタムノード11本（旧ipynbの起動時clone分を焼き込み済み）
# 含まない: モデルファイル（毎回 /tmp にダウンロード）
# ============================================================

FROM nvidia/cuda:12.8.0-devel-ubuntu22.04

# ── 基本設定 ──────────────────────────────────────────────
ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV CUDA_HOME=/usr/local/cuda
ENV PATH="${CUDA_HOME}/bin:${PATH}"
ENV LD_LIBRARY_PATH="${CUDA_HOME}/lib64:${LD_LIBRARY_PATH}"

# MAX_JOBS を制限してOOMを防ぐ（ビルド時）
ENV MAX_JOBS=4

# ── システムパッケージ ────────────────────────────────────
RUN apt-get update && apt-get install -y \
        software-properties-common \
        build-essential \
        cmake \
        ninja-build \
        git \
        wget \
        curl \
        ffmpeg \
        libgl1 \
        libglib2.0-0 \
        libsm6 \
        libxext6 \
        libxrender-dev \
        libgomp1 \
    && add-apt-repository ppa:deadsnakes/ppa -y \
    && apt-get update \
    && apt-get install -y \
        python3.13 \
        python3.13-dev \
        python3.13-venv \
        python3-pip \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# ── Python 3.13 をデフォルトに ────────────────────────────
RUN update-alternatives --install /usr/bin/python3 python3 /usr/bin/python3.13 1 \
    && update-alternatives --install /usr/bin/python python /usr/bin/python3.13 1 \
    && python3.13 -m ensurepip --upgrade \
    && python3 -m pip install --upgrade pip setuptools wheel

# ── PyTorch 2.8.0 + CUDA 12.8 ────────────────────────────
RUN pip install \
        torch==2.8.0+cu128 \
        torchvision==0.23.0+cu128 \
        torchaudio==2.8.0+cu128 \
        --index-url https://download.pytorch.org/whl/cu128

# ── 汎用パッケージ ─────────────────────────────────────────
RUN pip install \
        numpy \
        scipy \
        pillow \
        opencv-python \
        einops \
        transformers \
        accelerate \
        diffusers \
        huggingface_hub \
        safetensors \
        omegaconf \
        pyyaml \
        aiohttp \
        tqdm \
        psutil \
        requests \
        packaging \
        kornia \
        spandrel \
        soundfile \
        jupyterlab

# ── xformers ─────────────────────────────────────────────
RUN pip install xformers==0.0.35 \
        --index-url https://download.pytorch.org/whl/cu128

# ── sage-attention 2.2.0（SageAttention2++ / コンパイル）──
RUN pip install sageattention==2.2.0 --no-build-isolation

# ── flash-attention（コンパイル / 最も時間がかかる）────────
RUN pip install flash-attn --no-build-isolation

# ── llama-cpp-python（CUDA 有効ビルド）───────────────────
RUN CMAKE_ARGS="-DGGML_CUDA=on" \
    FORCE_CMAKE=1 \
    pip install llama-cpp-python --no-cache-dir

# ── ComfyUI 本体 ──────────────────────────────────────────
RUN git clone --depth=1 \
        https://github.com/Comfy-Org/ComfyUI.git \
        /opt/ComfyUI \
    && pip install -r /opt/ComfyUI/requirements.txt

# ── カスタムノード（旧ipynb STEP5で毎回git cloneしていたものを焼き込み）──
WORKDIR /opt/ComfyUI/custom_nodes
RUN set -e; \
    for repo in \
        "ComfyUI-LTXVideo https://github.com/Lightricks/ComfyUI-LTXVideo.git" \
        "ComfyUI-Manager https://github.com/ltdrdata/ComfyUI-Manager.git" \
        "10S-Comfy-nodes https://github.com/TenStrip/10S-Comfy-nodes.git" \
        "rgthree-comfy https://github.com/rgthree/rgthree-comfy.git" \
        "ComfyUI-VideoHelperSuite https://github.com/Kosinkadink/ComfyUI-VideoHelperSuite.git" \
        "ComfyUI-KJNodes https://github.com/kijai/ComfyUI-KJNodes.git" \
        "ComfyUI-DaSiWa-Nodes https://github.com/darksidewalker/ComfyUI-DaSiWa-Nodes.git" \
        "WhatDreamsCost-ComfyUI https://github.com/WhatDreamsCost/WhatDreamsCost-ComfyUI.git" \
        "LTXDirector-Extender https://github.com/Yogurt1192/LTXDirector-Extender.git" \
        "comfyui-WhiteRabbit https://github.com/Artificial-Sweetener/comfyui-WhiteRabbit.git" \
        "ComfyUI-GGUF https://github.com/city96/ComfyUI-GGUF.git" \
    ; do \
        name=$(echo "$repo" | cut -d' ' -f1); \
        url=$(echo "$repo" | cut -d' ' -f2); \
        echo ">>> cloning $name"; \
        git clone --depth=1 "$url" "$name"; \
        if [ -f "$name/requirements.txt" ]; then \
            pip install --no-cache-dir -r "$name/requirements.txt" || true; \
        fi; \
    done

# ── 起動スクリプト ─────────────────────────────────────────
# セッション開始時に /opt/ComfyUI → /tmp/ComfyUI へコピーして使用する。
# モデルディレクトリだけは空のまま作成（DLは ipynb 側で行う）。
COPY entrypoint.sh /usr/local/bin/entrypoint.sh
RUN chmod +x /usr/local/bin/entrypoint.sh

WORKDIR /workspace
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["bash"]
