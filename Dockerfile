# ComfyUI + LTX-2.5 (text-to-video / image-to-video with audio) for RunPod Pods
# ComfyUI v0.50.0 has native LTX-2.5 support (Gemma 4 12B text encoder, diffusion video decoder)
# and ships the official LTX-2.5 T2V / I2V workflow templates.
FROM pytorch/pytorch:2.11.0-cuda12.8-cudnn9-runtime

ARG COMFYUI_REF=v0.50.0
ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PIP_NO_CACHE_DIR=1 \
    COMFYUI_DIR=/opt/ComfyUI

RUN apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl git openssh-server procps tini jq ffmpeg libgl1 libglib2.0-0 \
    && rm -rf /var/lib/apt/lists/* && mkdir -p /run/sshd

RUN git clone --depth 1 --branch "${COMFYUI_REF}" https://github.com/comfyanonymous/ComfyUI.git "$COMFYUI_DIR" \
    && cd "$COMFYUI_DIR" \
    && pip install --break-system-packages -r requirements.txt "huggingface_hub[hf_xet]>=0.34" \
    && rm -rf /root/.cache

# Official ComfyUI LTX-2.5 workflow templates (comfyui-workflow-templates-json 0.1.168) + sample I2V image
COPY workflows/ /opt/workflows/
COPY assets/neon_cyborg_portrait.png /opt/workflows/neon_cyborg_portrait.png
COPY start.sh /start.sh
RUN chmod +x /start.sh

EXPOSE 8188 22
ENTRYPOINT ["/usr/bin/tini", "-s", "-g", "--"]
CMD ["/start.sh"]
