{
  mkDevShell,
  pkgs,
  ...
}: let
  aiDoctor = pkgs.writeShellApplication {
    name = "ai-doctor";
    runtimeInputs = with pkgs; [coreutils curl gnugrep gnused llama-cpp-vulkan vulkan-tools];
    text = ''
      host="''${LOCAL_LLM_HOST:-127.0.0.1:8080}"

      printf '\033[1;36m━━━ Local GGUF AI Lab (4 GiB VRAM Profile) ━━━\033[0m\n'
      printf 'OpenAI API: http://%s/v1\n' "$host"

      if command -v nvidia-smi >/dev/null 2>&1; then
        printf '\n\033[1;35mNVIDIA GPU\033[0m\n'
        nvidia-smi --query-gpu=name,memory.total,memory.used,memory.free,driver_version \
          --format=csv,noheader 2>/dev/null \
          | sed 's/^/  /' || true
      else
        printf '\n\033[1;33mGPU: nvidia-smi is not available\033[0m\n'
      fi

      printf '\n\033[1;35mllama.cpp Backends & Devices\033[0m\n'
      llama-server --list-devices 2>/dev/null || true

      printf '\n\033[1;35mRuntimes\033[0m\n'
      for tool in llama-server llama-cli llama-bench llama-swap llmfit aichat hf aria2c nvtop; do
        if command -v "$tool" >/dev/null 2>&1; then
          printf '  \033[1;32m✓\033[0m %s\n' "$tool"
        else
          printf '  \033[1;30m-\033[0m %s\n' "$tool"
        fi
      done

      printf '\n\033[1;35mLocal Server (%s)\033[0m\n' "$host"
      if curl --silent --fail --max-time 1 "http://$host/health" >/dev/null 2>&1; then
        printf '  \033[1;32mready\033[0m (http://%s/v1)\n' "$host"
      else
        printf '  stopped — start manually with: ai-serve <path/to/model.gguf>\n'
      fi
    '';
  };

  aiStorage = pkgs.writeShellApplication {
    name = "ai-storage";
    runtimeInputs = with pkgs; [coreutils];
    text = ''
      paths=(
        "''${AI_MODELS_DIR:-$HOME/models}"
        "$HOME/.local/share/models"
        "''${HF_HOME:-$HOME/.cache/huggingface}"
      )

      printf '\033[1;36mLocal model storage\033[0m\n'
      for path in "''${paths[@]}"; do
        if [ -e "$path" ]; then
          du -sh "$path"
        else
          printf '%-8s %s\n' 'empty' "$path"
        fi
      done
    '';
  };

  aiServe = pkgs.writeShellApplication {
    name = "ai-serve";
    runtimeInputs = with pkgs; [coreutils gnused llama-cpp-vulkan];
    text = ''
      if [ "$#" -lt 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
        printf '%s\n' \
          "Usage:" \
          "  ai-serve <path/to/model.gguf> [extra llama-server flags...]" \
          "" \
          "Defaults tuned for GTX 1650 Mobile (4 GiB VRAM) + AMD iGPU hybrid laptops:" \
          "  • Auto-selects the dedicated NVIDIA Vulkan device (avoids 512 MiB AMD iGPU)" \
          "  • Loopback-only OpenAI endpoint: http://127.0.0.1:8080/v1 (+ Jinja tool calling)" \
          "  • Full GPU offload (-ngl 99), Flash Attention (-fa auto), 8-bit KV cache (-ctk/-ctv q8_0)" \
          "  • 16K context window (-c 16384) fitting ~2.7 GB 4B Q4_K_M models comfortably in 4 GiB" \
          "" \
          "Examples:" \
          "  ai-serve ~/models/qwen3.5-4b-heretic-q4_k_m.gguf" \
          "  ai-serve ~/models/qwen3.5-4b.gguf --mmproj ~/models/mmproj-f16.gguf -c 12288" \
          "  ai-serve ~/models/qwen3.5-9b-iq4_xs.gguf -ngl 20 -c 8192"
        if [ "$#" -ge 1 ]; then
          exit 0
        fi
        exit 2
      fi

      model="$1"
      shift

      if [ ! -f "$model" ]; then
        printf 'ai-serve: model file not found: %s\n' "$model" >&2
        exit 1
      fi

      has_ctx=0
      has_ctk=0
      has_ctv=0
      has_fa=0
      has_ngl=0
      has_port=0
      has_host=0
      has_dev=0
      for arg in "$@"; do
        case "$arg" in
          -c|--ctx-size) has_ctx=1 ;;
          -ctk|--cache-type-k) has_ctk=1 ;;
          -ctv|--cache-type-v) has_ctv=1 ;;
          -fa|--flash-attn) has_fa=1 ;;
          -ngl|--gpu-layers|--n-gpu-layers) has_ngl=1 ;;
          --port) has_port=1 ;;
          --host) has_host=1 ;;
          --device|-dev) has_dev=1 ;;
        esac
      done

      default_args=(--jinja)
      if [ "$has_host" -eq 0 ]; then
        default_args+=(--host 127.0.0.1)
      fi
      if [ "$has_port" -eq 0 ]; then
        default_args+=(--port 8080)
      fi
      if [ "$has_ngl" -eq 0 ]; then
        default_args+=(-ngl 99)
      fi
      if [ "$has_fa" -eq 0 ]; then
        default_args+=(-fa auto)
      fi
      if [ "$has_ctk" -eq 0 ]; then
        default_args+=(-ctk q8_0)
      fi
      if [ "$has_ctv" -eq 0 ]; then
        default_args+=(-ctv q8_0)
      fi
      if [ "$has_ctx" -eq 0 ]; then
        default_args+=(-c "''${AI_CTX:-16384}")
      fi

      dev_args=()
      if [ "$has_dev" -eq 0 ] && [ -z "''${LLAMA_ARG_DEVICE:-}" ]; then
        nv_dev="$(llama-server --list-devices 2>/dev/null \
          | sed -n -E 's/^[[:space:]]*(Vulkan[0-9]+):.*(NVIDIA|GeForce|GTX|RTX).*/\1/p' \
          | head -n 1 || true)"
        if [ -n "$nv_dev" ]; then
          dev_args=(--device "$nv_dev")
          printf '\033[1;32m[ai-serve]\033[0m Pinning inference to %s (dedicated dGPU)\n' "$nv_dev"
        fi
      fi

      exec llama-server \
        -m "$model" \
        "''${default_args[@]}" \
        "''${dev_args[@]}" \
        "$@"
    '';
  };
in
  mkDevShell {
    name = "ai";
    icon = "🧠";
    description = "Lean Local GGUF Lab: llama.cpp Vulkan, llama-swap & 4 GiB Tools";

    packages = with pkgs; [
      # ── Lightweight Binary-Cached Local Inference (Zero CUDA Source Compile) ──
      llama-cpp-vulkan # llama-server, llama-cli, llama-bench (+ built-in Web UI)
      llama-swap # On-demand multi-model router & hot-swapper on 127.0.0.1:8080
      llmfit # Hardware VRAM/RAM fit analyzer TUI
      aichat # Fast CLI chat & endpoint tester

      # ── Resumable Model Acquisition ──
      aria2 # Multi-connection resumable GGUF downloads (`aria2c -x16 -s16 -c`)
      python3Packages.huggingface-hub # `hf` CLI for browsing & pulling GGUF / mmproj files
      curl
      jq
      sqlite

      # ── Hybrid GPU & VRAM Inspection ──
      nvtopPackages.nvidia # Live dual-GPU (GTX 1650 + AMD iGPU) VRAM & compute graph
      vulkan-tools # `vulkaninfo` ICD verification

      # ── Local Helpers (no auto-start, no auto-download) ──
      aiDoctor
      aiStorage
      aiServe
    ];

    env = {
      LOCAL_LLM_HOST = "127.0.0.1:8080";
      LOCAL_AI_API = "http://127.0.0.1:8080/v1";
      PYTHONUNBUFFERED = "1";
    };

    tips = [
      {
        key = "Health & GPUs";
        cmd = "ai-doctor                           (dGPU, Vulkan IDs, API)";
      }
      {
        key = "Serve 4B GGUF";
        cmd = "ai-serve ~/models/<model>.gguf      (16K ctx, q8 KV, dGPU)";
      }
      {
        key = "Multi-Model Swap";
        cmd = "llama-swap --config swap.yaml       (hot-swap 3-5 models)";
      }
      {
        key = "Resume Download";
        cmd = "aria2c -x16 -s16 -c -d ~/models <gguf-url>";
      }
      {
        key = "VRAM Fit Check";
        cmd = "llmfit                              (RAM/VRAM sizing TUI)";
      }
      {
        key = "Benchmark";
        cmd = "llama-bench -m ~/models/<model>.gguf";
      }
      {
        key = "GPU Monitor";
        cmd = "nvtop / ai-storage";
      }
    ];

    notes = [
      "100% binary-cached (no ollama-cuda / open-webui / qdrant multi-GB builds)"
      "GTX 1650 4 GiB sweet spot: 3B-4B GGUF Q4_K_M + q8_0 KV cache (16K context)"
      "No service starts and no model downloads when entering this shell"
      "Sandbox GPU run: box -g -s ~/models:/models ai-serve /models/<model>.gguf"
    ];
  }
