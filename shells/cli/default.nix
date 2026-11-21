{
  mkDevShell,
  pkgs,
  ...
}:
mkDevShell {
  name = "cli";
  icon = "⚡";
  description = "Analytics, profiling & inspection tooling";

  packages = with pkgs; [
    # Structural search & refactoring
    ast-grep # AST-based structural code search & refactoring
    difftastic # Structural/semantic diff

    # Benchmarking & execution watching
    hyperfine # High-precision command-line benchmarking
    watchexec # Run commands when files change

    # Code analysis & inspection
    tokei # Fast codebase statistics
    hexyl # Colorful hex viewer
    dasel # Query/edit JSON, YAML, TOML, XML
    grex # Generate regex from examples
    erdtree # Modern tree + disk usage analyzer

    # Process & network profiling
    procs # Modern ps with tree & filtering
    bandwhich # Per-process bandwidth in real time

    # Data & log exploration
    fx # Interactive JSON explorer
    jc # Convert command output to JSON
    jless # Interactive JSON pager
    tailspin # Log viewer with syntax highlighting
    pueue # Background job manager

    # Git & GitHub workflows
    gh-dash # GitHub PR/issue dashboard (TUI)

    # File management
    superfile # TUI file manager (yazi stays at system level)

    # Transfer & sync
    rclone # Cloud & remote sync
    magic-wormhole # Secure P2P file transfer

    # ──────────────────────────────────────────────────────────────
    # Hardware, GPU & thermal inspection
    #
    # The always-needed half of this lives system-wide in
    # modules/home/cli/tools.nix (nvtopPackages.full, inxi, vulkan-tools,
    # pciutils, dmidecode). What stays here is the occasional, deeper or
    # vendor-specific layer that only matters while actively chasing a
    # VRAM / thermal / cross-device-spill problem.
    # ──────────────────────────────────────────────────────────────
    radeontop # AMD-only utilization monitor for the Lucienne UMA iGPU
    nvitop # NVIDIA-specific TUI: per-process VRAM, clocks, power limit, fan
    lm_sensors # `sensors`: CPU/package temps, which nvtop does not cover
    sysstat # mpstat -P ALL proves per-core spin; iostat/sar/pidstat for the rest
    hwloc # `lstopo`: PCIe tree, NUMA nodes and cache topology in one picture
    ncdu # Classic interactive disk usage (complements `dust` at system level)
  ];

  tips = [
    {
      key = "Profiling";
      cmd = "hyperfine / bandwhich / procs";
    }
    {
      key = "GPU & memory";
      cmd = "nvitop / radeontop / lstopo / sensors";
    }
    {
      key = "Per-core CPU";
      cmd = "mpstat -P ALL 1   (is one core pinned at 100%?)";
    }
    {
      key = "Data";
      cmd = "fx / dasel / jless / jc";
    }
    {
      key = "Code search";
      cmd = "ast-grep / tokei / difft";
    }
  ];
}
