# ComfyUI + LTX-2.5 (Image-to-Video & Text-to-Video)

<p align="center">
  <a href="https://console.runpod.io/deploy?template=TEMPLATE_ID"><img src="assets/deploy-on-runpod.svg" alt="Deploy on RunPod" height="32"></a>
</p>

One-click [RunPod](https://www.runpod.io/) Pod template: [ComfyUI](https://github.com/comfyanonymous/ComfyUI) with **LTX-2.5** (Lightricks' open audio-video generation model, 22B distilled) ready for **text-to-video** and **image-to-video** with synchronized audio.

- **UI:** ComfyUI v0.50.0 (native LTX-2.5 support, no extra custom nodes needed), PyTorch 2.11 / CUDA 12.8.
- **Models (downloaded on first boot, ~39.7 GB):** the exact files used by the official ComfyUI LTX-2.5 templates:
  - `diffusion_models/ltx-2.5-22b-distilled-transformer-comfy-int8-convrot.safetensors` (21.5 GB)
  - `text_encoders/gemma4-12b-with-proj-ltx-2.5-comfy-int8-convrot.safetensors` (15.4 GB)
  - `vae/ltx-2.5-video-vae-bf16.safetensors` (1.47 GB), `vae/ltx-2.5-audio-vae-bf16.safetensors` (0.36 GB)
  - `latent_upscale_models/ltx-2.5-latent-spatial-upscaler-x2-bf16-1.0.safetensors` (1.0 GB)
- **No Hugging Face token needed:** the official `Lightricks/LTX-2.5` repo is gated, so the default source is the ungated mirror `caohoangkha99/ltx2.5-model-image-to-video`, whose five files are byte-identical to the official ones (same LFS SHA-256).
- **Workflows preloaded** in *Workflows* panel: `video_ltx2_5_t2v` and `video_ltx2_5_i2v` (official ComfyUI templates). The I2V sample image `neon_cyborg_portrait.png` is in the input folder.
- **Image:** `ghcr.io/prilojject/runpod-comfyui-ltx25-template:latest` (built by GitHub Actions from this repo).

## Quick start on RunPod

**Deploy:** https://console.runpod.io/deploy?template=TEMPLATE_ID

1. Deploy the template on a **48 GB GPU** (A40, L40S, RTX A6000, RTX 6000 Ada) or bigger.
2. Open **Connect → HTTP 8188**. ComfyUI loads while the models download (~40 GB, first boot only). Reload the page when the download is done.
3. Open **Workflows → video_ltx2_5_t2v** (or **video_ltx2_5_i2v**), write a prompt (and upload a start image for I2V), press **Run**.

Outputs are saved to `/workspace/comfyui/output/video/`.

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `MODEL_REPO` | `caohoangkha99/ltx2.5-model-image-to-video` | Source repo for the LTX-2.5 files. Use `Lightricks/LTX-2.5` with `HF_TOKEN` for the official gated repo |
| `MODEL_REVISION` | `main` | Repo revision |
| `DOWNLOAD_PROMPT_ENHANCER` | `false` | `true` also downloads `gemma4_e2b_it_int8_convrot.safetensors` (~5.2 GB) from `Comfy-Org/gemma-4`, needed only if you enable **prompt_enhance** |
| `HF_TOKEN` | empty | Only needed for gated/private repos |
| `COMFY_EXTRA_ARGS` | empty | Extra `main.py` flags (e.g. `--lowvram`) |

## Storage

Models, outputs, inputs, workflows and logs live under `/workspace` (template default: 80 GB volume): `/workspace/models`, `/workspace/comfyui/{output,input,user}`, `/workspace/logs` (`status.txt`, `download.log`, `comfyui.log`). Restarts reuse the downloaded models.

License: MIT (this repo). LTX-2.5 weights are under the LTX-2.x Community License; ComfyUI is GPL-3.0.
