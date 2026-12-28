#!/usr/bin/env bash
# Starts ComfyUI on port 8188 and downloads the LTX-2.5 models into /workspace (pod volume).
# ComfyUI reads the models through symlinks, workflows are copied into user/default/workflows.
set -uo pipefail

COMFYUI_DIR="${COMFYUI_DIR:-/opt/ComfyUI}"
WS="${WORKSPACE_DIR:-/workspace}"
PORT="${COMFYUI_PORT:-8188}"
# Default source is an ungated mirror whose LTX-2.5 files are byte-identical (same LFS sha256) to the
# gated official Lightricks/LTX-2.5 files, so no HF token is needed. Set MODEL_REPO=Lightricks/LTX-2.5
# together with HF_TOKEN to download from the official gated repo instead.
MODEL_REPO="${MODEL_REPO:-caohoangkha99/ltx2.5-model-image-to-video}"
MODEL_REVISION="${MODEL_REVISION:-main}"
MODEL_FILES="${MODEL_FILES:-diffusion_models/ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors text_encoders/gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors vae/ltx-2.5-video-vae-bf16.safetensors vae/ltx-2.5-audio-vae-bf16.safetensors latent_upscale_models/ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors}"
# Prompt enhancer model (~5.2 GB). Downloaded by default: ComfyUI v0.50.0 validates the optional
# prompt-enhancer branch even when prompt_enhance is off, so without this file the preloaded
# T2V/I2V workflows fail with "Value not in list". Set DOWNLOAD_PROMPT_ENHANCER=false to skip it
# (then remove the enhancer nodes from the workflow before running).
DOWNLOAD_PROMPT_ENHANCER="${DOWNLOAD_PROMPT_ENHANCER:-true}"
ENHANCER_REPO="${ENHANCER_REPO:-Comfy-Org/gemma-4}"
ENHANCER_FILE="text_encoders/gemma4_e2b_it_int8_convrot.safetensors"
COMFY_EXTRA_ARGS="${COMFY_EXTRA_ARGS:-}"

MODELS="$WS/models"
LOG_DIR="$WS/logs"
DATA="$WS/comfyui"
mkdir -p "$MODELS" "$LOG_DIR" "$DATA/output" "$DATA/input" "$DATA/user" "$DATA/temp" "$WS/.cache"
STATUS="$LOG_DIR/status.txt"
status() { echo "$(date -u '+%F %T UTC') $*" | tee -a "$STATUS"; }

# --- optional SSH (RunPod injects PUBLIC_KEY) ---
if [ -n "${PUBLIC_KEY:-}" ]; then
  mkdir -p ~/.ssh && chmod 700 ~/.ssh && echo "$PUBLIC_KEY" >> ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
  ssh-keygen -A >/dev/null 2>&1; /usr/sbin/sshd || true
fi

nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv,noheader 2>/dev/null | tee -a "$STATUS"

# --- workflows + sample input (never overwrite user edits) ---
WF_DIR="$DATA/user/default/workflows"
mkdir -p "$WF_DIR"
for f in /opt/workflows/*.json; do
  [ -e "$WF_DIR/$(basename "$f")" ] || cp "$f" "$WF_DIR/"
done
[ -e "$DATA/input/neon_cyborg_portrait.png" ] || cp /opt/workflows/neon_cyborg_portrait.png "$DATA/input/"

# --- symlinks: ComfyUI model folders -> /workspace/models ---
for d in diffusion_models text_encoders vae latent_upscale_models loras model_patches checkpoints; do
  mkdir -p "$MODELS/$d"
  rm -rf "${COMFYUI_DIR:?}/models/$d"
  ln -sfn "$MODELS/$d" "$COMFYUI_DIR/models/$d"
done

export HF_HOME="$WS/.cache/huggingface"
export HF_XET_HIGH_PERFORMANCE=1

download_models() {
  local t0=$(date +%s) f missing=()
  for f in $MODEL_FILES; do [ -s "$MODELS/$f" ] || missing+=("$f"); done
  if [ "$DOWNLOAD_PROMPT_ENHANCER" = "true" ] && [ ! -s "$MODELS/$ENHANCER_FILE" ]; then
    status "downloading optional prompt enhancer $ENHANCER_REPO/$ENHANCER_FILE"
    hf download "$ENHANCER_REPO" "$ENHANCER_FILE" --local-dir "$MODELS" >> "$LOG_DIR/download.log" 2>&1 || status "WARNING: prompt enhancer download failed"
  fi
  if [ ${#missing[@]} -eq 0 ]; then status "all LTX-2.5 model files already present in $MODELS"; return; fi
  status "downloading ${#missing[@]} file(s) from $MODEL_REPO@$MODEL_REVISION -> $MODELS"
  ( while sleep 60; do status "download progress: $(du -sh "$MODELS" 2>/dev/null | cut -f1) on disk"; done ) & local mon=$!
  for i in 1 2 3 4 5 6; do
    hf download "$MODEL_REPO" "${missing[@]}" --revision "$MODEL_REVISION" --local-dir "$MODELS" >> "$LOG_DIR/download.log" 2>&1
    missing=(); for f in $MODEL_FILES; do [ -s "$MODELS/$f" ] || missing+=("$f"); done
    [ ${#missing[@]} -eq 0 ] && break
    status "download attempt $i incomplete, missing: ${missing[*]} (tail: $(tail -c 300 "$LOG_DIR/download.log" | tr '\n' ' ')), retrying in 15s"; sleep 15
  done
  kill $mon 2>/dev/null
  if [ ${#missing[@]} -ne 0 ]; then
    status "ERROR: missing model files: ${missing[*]}. If MODEL_REPO is gated, accept its terms on Hugging Face and set HF_TOKEN."
  fi
  status "download step done in $(( $(date +%s) - t0 ))s, $(du -sh "$MODELS" | cut -f1) on disk"
  for f in $MODEL_FILES; do [ -e "$MODELS/$f" ] && status "  $f $(stat -c %s "$MODELS/$f") bytes"; done
}

# ComfyUI starts immediately so the UI is reachable while models download;
# the model lists refresh on page reload once the files are in place.
download_models &

status "starting ComfyUI on :$PORT"
cd "$COMFYUI_DIR"
while true; do
  python main.py --listen 0.0.0.0 --port "$PORT" \
    --output-directory "$DATA/output" --input-directory "$DATA/input" \
    --user-directory "$DATA/user" --temp-directory "$DATA/temp" \
    $COMFY_EXTRA_ARGS >> "$LOG_DIR/comfyui.log" 2>&1
  status "ComfyUI exited with code $?, restarting in 10s (see $LOG_DIR/comfyui.log)"
  sleep 10
done
