{pkgs, ...}: {
  home.packages = with pkgs; [
    # ──────────────────────────────────────────────
    # 📂 File & Directory Management
    # ──────────────────────────────────────────────
    eza # Modern ls with git status, icons, and tree support
    fd # Fast, user-friendly find alternative
    trash-cli # Safe delete with trash bin (prevents accidental rm)

    # ──────────────────────────────────────────────
    # 💾 Disk & System Inspection
    # ──────────────────────────────────────────────
    duf # Modern df with beautiful, readable output
    dust # Interactive du with tree visualization (very practical)
    lsof # List open files, sockets and ports

    # ──────────────────────────────────────────────
    # 🎛️ GPU & Hardware Diagnostics
    # ──────────────────────────────────────────────
    # System-level on purpose: this laptop is a hybrid GPU rig (GTX 1650
    # 4 GiB dGPU + AMD Lucienne UMA iGPU) and every local-AI decision here
    # is bounded by VRAM, PCIe width and single-channel RAM. These are the
    # tools that turn "I think it's a memory problem" into a number, so they
    # must be reachable without entering a devshell first.
    #
    # `nvtopPackages.full` rather than plain `nvtop`: the plain attrset only
    # enables the backend nixpkgs guesses at, while `.full` builds every
    # supported family (NVIDIA + AMD + Intel + MSM + Ascend). On a hybrid rig
    # that is the difference between seeing one GPU and seeing both, plus
    # per-process VRAM, clocks, power draw and temperature in one pane.
    nvtopPackages.full # Live GPU util/VRAM/temp/power for BOTH GPUs at once
    inxi # `inxi -Gxxx` GPU+driver+Vulkan; `sudo inxi -mxxx` DIMM/rank/speed
    vulkan-tools # `vulkaninfo` = device order, memory heaps, int-dot support
    pciutils # `lspci -v` LnkCap/LnkSta: PCIe gen & width decide spill cost
    dmidecode # Authoritative DIMM count/speed/rank — needs sudo, no guessing

    # ──────────────────────────────────────────────
    # 🔎 Search, Text & Data Processing
    # ──────────────────────────────────────────────
    ripgrep # Extremely fast grep with regex support
    ripgrep-all # `rga`: ripgrep across PDF/zip/sqlite/docx/media metadata
    sd # Intuitive find & replace (modern sed)
    jq # Powerful JSON processor
    yq-go # YAML processor (jq for YAML)

    # ──────────────────────────────────────────────
    # 🌐 Network & Transfer
    # ──────────────────────────────────────────────
    curl # Classic and reliable HTTP client
    wget # Recursive downloads with resume support
    xh # Modern, clean HTTP client (daily use)
    aria2 # Fast multi-connection downloader (HTTP + Torrent)
    rsync # Efficient incremental file synchronization

    # ──────────────────────────────────────────────
    # 📡 Network Diagnostics
    # ──────────────────────────────────────────────
    dnsutils # dig, nslookup, host
    doggo # Modern DNS client with DoH/DoT support
    gping # Ping with beautiful live graph
    whois # Domain and IP ownership lookup
    librespeed-cli # Speed test via free LibreSpeed servers (Go, no Ookla)
    ipcalc # IP address and subnet calculations
    sing-box # set proxy

    # ──────────────────────────────────────────────
    # 🛠️ Git, API & Development
    # ──────────────────────────────────────────────
    just # Modern, simple command runner (better than make)

    # ──────────────────────────────────────────────
    # 🚀 Productivity & Cheatsheets
    # ──────────────────────────────────────────────
    tlrc # Official tldr client in Rust (beautiful colors)

    # ──────────────────────────────────────────────
    # ⌨️ Keyboard Flow & Media
    # ──────────────────────────────────────────────
    ttyper # Terminal-based typing practice (Rust, code support)
    tt # Minimalist terminal typing test
    yt-dlp # Command-line audio/video downloader

    # ──────────────────────────────────────────────
    # 🔐 Passwords
    # ──────────────────────────────────────────────
    bitwarden-cli # Bitwarden CLI for API key & password management
  ];

  # ============================================================
  # Native Program Configurations
  # ============================================================
  programs = {
    bat = {
      enable = true;
      config = {
        theme = "ansi";
        style = "numbers,changes,header";
      };
    };

    yazi = {
      enable = true;
      enableFishIntegration = true;
      shellWrapperName = "y";
    };

    zoxide = {
      enable = true;
      enableFishIntegration = true;
      options = ["--cmd" "z"];
    };

    fzf = {
      enable = true;
      enableFishIntegration = true;
      defaultCommand = "fd --type f --strip-cwd-prefix --hidden --follow --exclude .git";
      defaultOptions = [
        "--height 55%"
        "--layout=reverse"
        "--border rounded"
        "--multi"
        "--color=fg:#cdd6f4,bg:#1e1e2e,hl:#f38ba8"
        "--color=fg+:#cdd6f4,bg+:#313244,hl+:#f38ba8"
        "--color=info:#cba6f7,prompt:#89b4fa,pointer:#f5e0dc"
      ];
    };

    carapace = {
      enable = true;
      enableFishIntegration = true;
    };

    btop.enable = true;
    bottom.enable = true;
    fastfetch.enable = true;
    lazygit.enable = true;
  };
}
