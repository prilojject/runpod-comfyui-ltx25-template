# ComfyUI + LTX-2.5 (Image-to-Video & Text-to-Video)

<p align="center">
  <a href="https://console.runpod.io/deploy?template=kxn19mrski"><img src="assets/deploy-on-runpod.svg" alt="Deploy on RunPod" height="32"></a>
</p>

One-click [RunPod](https://www.runpod.io/) Pod template: [ComfyUI](https://github.com/comfyanonymous/ComfyUI) with **LTX-2.5** (Lightricks' open audio-video generation model, 22B distilled) ready for **text-to-video** and **image-to-video** with synchronized audio.

- **UI:** ComfyUI v0.50.0 (native LTX-2.5 support, no extra custom nodes needed), PyTorch 2.11 / CUDA 12.8.
- **Models (downloaded on first boot, ~45 GB):** the exact files used by the official ComfyUI LTX-2.5 templates, plus the optional prompt enhancer:
  - `diffusion_models/ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors` (21.5 GB)
  - `text_encoders/gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors` (15.4 GB)
  - `vae/ltx-2.5-video-vae-bf16.safetensors` (1.47 GB), `vae/ltx-2.5-audio-vae-bf16.safetensors` (0.36 GB)
  - `latent_upscale_models/ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors` (1.0 GB)
  - `text_encoders/gemma4_e2b_it_int8_convrot.safetensors` (5.2 GB, prompt enhancer, from ungated `Comfy-Org/gemma-4`; downloaded by default because ComfyUI v0.50.0 validates the enhancer branch even when **prompt_enhance** is off)
- **No Hugging Face token needed:** the official `Lightricks/LTX-2.5` repo is gated, so the default source is the ungated mirror `caohoangkha99/ltx2.5-model-image-to-video`, whose five files are byte-identical to the official ones (same LFS SHA-256).
- **Workflows preloaded** in *Workflows* panel: `video_ltx2_5_t2v` and `video_ltx2_5_i2v` (official ComfyUI templates). The I2V sample image `neon_cyborg_portrait.png` is in the input folder.
- **Image:** `ghcr.io/prilojject/runpod-comfyui-ltx25-template:latest` (built by GitHub Actions from this repo).

## Quick start on RunPod

**Deploy:** https://console.runpod.io/deploy?template=kxn19mrski

1. Deploy the template on a **48 GB GPU** (A40, L40S, RTX A6000, RTX 6000 Ada) or bigger.
2. Open **Connect → HTTP 8188**. ComfyUI loads while the models download (~45 GB, first boot only). Reload the page when the download is done.
3. Open **Workflows → video_ltx2_5_t2v** (or **video_ltx2_5_i2v**), write a prompt (and upload a start image for I2V), press **Run**.

Outputs are saved to `/workspace/comfyui/output/video/`.

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `MODEL_REPO` | `caohoangkha99/ltx2.5-model-image-to-video` | Source repo for the LTX-2.5 files. Use `Lightricks/LTX-2.5` with `HF_TOKEN` for the official gated repo |
| `MODEL_REVISION` | `main` | Repo revision |
| `DOWNLOAD_PROMPT_ENHANCER` | `true` | Downloads `gemma4_e2b_it_int8_convrot.safetensors` (~5.2 GB) from `Comfy-Org/gemma-4`. Keep it on: with the file missing, the preloaded workflows fail validation (`Value not in list`) even when **prompt_enhance** is off |
| `HF_TOKEN` | empty | Only needed for gated/private repos |
| `COMFY_EXTRA_ARGS` | empty | Extra `main.py` flags (e.g. `--lowvram`) |

## Storage

Models, outputs, inputs, workflows and logs live under `/workspace` (template default: 80 GB volume): `/workspace/models`, `/workspace/comfyui/{output,input,user}`, `/workspace/logs` (`status.txt`, `download.log`, `comfyui.log`). Restarts reuse the downloaded models.

## Measured test (2026-12-28, SECURE A40 48 GB)

- First boot of the fixed image: pod rented 12:35:02 BKK, ComfyUI started 12:40:23 BKK (~5 min 20 s, mostly image pull on that host), all six model files present by 12:41:30 BKK (~6 min 30 s after rental).
- Earlier boot of the same image without the enhancer: ComfyUI was up ~1 min 45 s after rental and the five LTX files were present ~1 min 53 s after rental.
- Text-to-video with the preloaded `video_ltx2_5_t2v` workflow (prompt_enhance off, duration 5 s, 24 fps, 1280x704): **166.8 s**, output `LTX_2.5_t2v_00001_.mp4`, 1.72 MB, H.264 + AAC audio, 121 frames, 5.04 s. The same settings without the enhancer nodes in the graph took 166.3 s.

License: MIT (this repo). LTX-2.5 weights are under the LTX-2.x Community License; ComfyUI is GPL-3.0.
