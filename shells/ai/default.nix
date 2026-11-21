{
  mkDevShell,
  pkgs,
  ...
}: let
  llama = pkgs.llama-cpp-vulkan;

  aiDoctor = pkgs.writeShellApplication {
    name = "ai-doctor";
    runtimeInputs = [ pkgs.coreutils pkgs.gnugrep pkgs.gnused pkgs.pciutils llama ];
    text = ''
      printf '\033[1;36m━━━ Local GGUF lab · Vulkan ━━━\033[0m\n'
      printf 'API default: http://127.0.0.1:9931/v1\n\n'
      if command -v nvidia-smi >/dev/null 2>&1; then
        nvidia-smi --query-gpu=name,memory.total,memory.used,memory.free,driver_version --format=csv,noheader || true
      else
        printf 'nvidia-smi unavailable (NVIDIA driver tools are not on PATH)\n'
      fi
      printf '\nVulkan devices reported by llama.cpp:\n'
      llama-server --list-devices 2>&1 || true
      printf '\nPCI devices:\n'
      lspci -nn | grep -Ei 'vga|3d|display' || true
    '';
  };

  aiStorage = pkgs.writeShellApplication {
    name = "ai-storage";
    runtimeInputs = [ pkgs.coreutils pkgs.findutils ];
    text = ''
      dirs=("''${@:-$HOME/models}")
      for dir in "''${dirs[@]}"; do
        if [ -e "$dir" ]; then
          du -sh "$dir"
          find "$dir" -maxdepth 2 -type f -printf '  %s\t%p\n' 2>/dev/null | sort -nr | head -30
        else
          printf 'not found: %s\n' "$dir"
        fi
      done
    '';
  };

  aiServe = pkgs.writeShellApplication {
    name = "ai-serve";
    runtimeInputs = [ pkgs.coreutils llama ];
    text = ''
      if [ "$#" -lt 1 ] || [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
        cat <<'HELP'
Usage: ai-serve MODEL.gguf [llama-server flags...]

GTX 1650 Mobile defaults: Vulkan1, full GPU offload, q8_0 K / q4_0 V,
context 49152, one slot, ubatch 256. Override with AI_CTX, AI_CTK, AI_CTV,
AI_UB, AI_PARALLEL, AI_ALIAS or explicit llama-server flags. No model is downloaded.

Examples:
  ai-serve ~/models/model.gguf
  AI_CTX=72704 ai-serve ~/models/model.gguf
  AI_CTX=16384 AI_PARALLEL=2 ai-serve ~/models/model.gguf
  ai-serve ~/models/model.gguf --port 9932 --ctx-size 32768
HELP
        [ "$#" -gt 0 ] && exit 0 || exit 2
      fi

      model="$1"; shift
      [ -f "$model" ] || { printf 'ai-serve: model not found: %s\n' "$model" >&2; exit 1; }
      has_jinja=0; has_alias=0; has_host=0; has_port=0; has_ngl=0
      has_device=0; has_fa=0; has_ctk=0; has_ctv=0; has_ctx=0; has_ub=0; has_np=0
      for arg in "$@"; do
        case "$arg" in
          --jinja|--no-jinja) has_jinja=1 ;;
          -a|--alias) has_alias=1 ;;
          --host) has_host=1 ;;
          --port) has_port=1 ;;
          -ngl|--gpu-layers|--n-gpu-layers) has_ngl=1 ;;
          --device|-dev) has_device=1 ;;
          -fa|--flash-attn) has_fa=1 ;;
          -ctk|--cache-type-k) has_ctk=1 ;;
          -ctv|--cache-type-v) has_ctv=1 ;;
          -c|--ctx-size) has_ctx=1 ;;
          -ub|--ubatch-size) has_ub=1 ;;
          -np|--parallel) has_np=1 ;;
        esac
      done
      args=()
      [ "$has_jinja" -eq 1 ] || args+=(--jinja)
      [ "$has_alias" -eq 1 ] || args+=(--alias "''${AI_ALIAS:-local-model}")
      [ "$has_host" -eq 1 ] || args+=(--host "''${AI_HOST:-127.0.0.1}")
      [ "$has_port" -eq 1 ] || args+=(--port "''${AI_PORT:-9931}")
      [ "$has_ngl" -eq 1 ] || args+=(-ngl "''${AI_NGL:-99}")
      [ "$has_device" -eq 1 ] || args+=(--device "''${AI_DEVICE:-Vulkan1}")
      [ "$has_fa" -eq 1 ] || args+=(-fa "''${AI_FA:-on}")
      [ "$has_ctk" -eq 1 ] || args+=(-ctk "''${AI_CTK:-q8_0}")
      [ "$has_ctv" -eq 1 ] || args+=(-ctv "''${AI_CTV:-q4_0}")
      [ "$has_ctx" -eq 1 ] || args+=(-c "''${AI_CTX:-49152}")
      [ "$has_ub" -eq 1 ] || args+=(-ub "''${AI_UB:-256}")
      [ "$has_np" -eq 1 ] || args+=(-np "''${AI_PARALLEL:-1}")
      args+=("$@")
      printf '\033[1;32m[ai-serve]\033[0m starting Vulkan server at http://%s:%s/v1\n' "''${AI_HOST:-127.0.0.1}" "''${AI_PORT:-9931}"
      exec llama-server -m "$model" "''${args[@]}"
    '';
  };

  aiBench = pkgs.writeShellApplication {
    name = "ai-bench";
    runtimeInputs = [ pkgs.coreutils llama ];
    text = ''
      if [ "$#" -lt 1 ]; then
        printf 'Usage: ai-bench MODEL.gguf [extra llama-bench flags...]\n' >&2
        printf 'Defaults: Vulkan1, pp=512, n=128, depth=4096, reps=3, ubatch=256\n' >&2
        exit 2
      fi
      model="$1"; shift
      [ -f "$model" ] || { printf 'ai-bench: model not found: %s\n' "$model" >&2; exit 1; }
      exec llama-bench -m "$model" --device Vulkan1 -ngl 99 -fa 1 \
        -ctk "''${AI_CTK:-q8_0}" -ctv "''${AI_CTV:-q4_0}" \
        -ub "''${AI_UB:-256}" -p 512 -n 128 -d 4096 -r 3 "$@"
    '';
  };
in
mkDevShell {
  name = "ai";
  icon = "🧠";
  description = "Local GGUF inference and agent workspace · llama.cpp Vulkan";

  packages = with pkgs; [
    llama
    opencode # TUI + paired browser UI for the same project/session
    llama-swap # Optional model router / on-demand model switching
    llmfit # VRAM/RAM estimator TUI
    aichat # CLI endpoint and prompt testing
    aria2
    python3Packages.huggingface-hub
    curl
    jq
    sqlite
    nvtopPackages.full
    vulkan-tools
    pciutils
    inxi
    dmidecode
    nvitop
    lm_sensors
    sysstat
    hwloc
    aiDoctor
    aiStorage
    aiServe
    aiBench
  ];

  env = {
    LOCAL_LLM_HOST = "127.0.0.1:9931";
    LOCAL_AI_API = "http://127.0.0.1:9931/v1";
    PYTHONUNBUFFERED = "1";
  };

  extraHook = ''
    if [ -d /run/opengl-driver/bin ]; then
      export PATH="/run/opengl-driver/bin:$PATH"
    fi
  '';

  tips = [
    { key = "Health"; cmd = "ai-doctor (NVIDIA + Vulkan devices)"; }
    { key = "Serve"; cmd = "ai-serve ~/models/<model>.gguf (Vulkan, K=q8, V=q4)"; }
    { key = "Web coding agent"; cmd = "opencode (then `opencode pair` for its browser UI)"; }
    { key = "Benchmark"; cmd = "ai-bench ~/models/<model>.gguf"; }
    { key = "Model files"; cmd = "ai-storage ~/models"; }
    { key = "Download"; cmd = "aria2c -x8 -s8 -c -d ~/models <GGUF URL>"; }
    { key = "Monitor"; cmd = "nvtop / vulkaninfo --summary / sensors"; }
  ];
}
