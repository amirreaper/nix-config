{
  mkDevShell,
  pkgs,
  ...
}:
# ==============================================================================
# AGENT — Sandbox-First Autonomous Agent & MCP Toolchain
# ==============================================================================
# Provides the clean host-side runtimes and CLI primitives inherited by isolated
# agent sandboxes (`dev agent box`):
#   • Multi-Language Runtimes (Python 3, uv, Node.js 24, pnpm, Bun)
#   • Structural Code Intelligence (ast-grep, universal-ctags, difftastic, tokei)
#   • Deterministic QA & Linters (ruff, biome, pyright, shellcheck, shfmt, taplo)
#   • State DB, PDF & Web Extraction (sqlite, poppler-utils, htmlq, jq, yq-go, xh)
#   • Provider-Neutral Env (no forced gateway; per-agent keys stay inside .box/home)
# ==============================================================================
mkDevShell {
  name = "agent";
  icon = "🤖";
  description = "Autonomous Agent Toolchain: Runtimes, AST, QA, SQLite & Sandbox";

  packages = with pkgs; [
    # ── Core Multi-Language Runtimes & Package Runners ──
    python3
    uv # Fast Python venv & isolated tool runner (uvx / uv tool)
    nodejs_24 # Current LTS Node.js runtime (>=22.19 for letta-code & MCPs)
    pnpm
    bun # Ultra-fast JS/TS runtime (required by omp, letta-code & TS MCPs)

    # ── Reference CLI Agents & Pipe Runner ──
    opencode
    aichat # Lightweight CLI model probe & UNIX pipe runner

    # ── Code Intelligence, AST & Structural Navigation ──
    ast-grep # Syntax-tree (AST) search and rewrite engine (sg)
    universal-ctags # Fast multi-language symbol map & outline generator
    ripgrep # Ultra-fast text and code search (rg)
    fd # Intuitive, rapid file finder
    sd # Modern, fast find-and-replace tool (safer sed)
    difftastic # Structural, syntax-aware diff tool (difft)
    tokei # Code statistics and token/LOC sizing by language

    # ── Deterministic Self-Correction, Linters & Formatters ──
    ruff # Sub-10ms Python linter & formatter
    biome # Sub-10ms Rust-powered JS/TS/JSON/CSS formatter & linter
    pyright # Static Python type checker and LSP
    shellcheck # Shell script static analysis tool
    shfmt # Shell script formatter
    taplo # TOML schema validator & formatter

    # ── State Blackboard, Document & Web Extraction ──
    sqlite # SQLite3 + FTS5 CLI for Shared Blackboard & agent memory DBs
    poppler-utils # Sub-second PDF text extraction (`pdftotext`, `pdfinfo`)
    htmlq # Extract text and CSS selectors from HTML (jq for web)
    jq # Command-line JSON processor
    yq-go # Feature-rich YAML/TOML/XML processor
    xh # Fast, friendly HTTP client for API & token probes
    curl # Standard HTTP client
    tlrc # Fast official tldr client in Rust

    # ── IPC, Socket & Multi-Agent Diagnostics ──
    socat # Unix domain socket & MCP stdio stream bridge/inspector
    hyperfine # Command-line benchmarking tool
    tree # Recursive directory visualization
    git # Version control & worktree management
  ];

  env = {
    PYTHONUNBUFFERED = "1";
    PIP_DISABLE_PIP_VERSION_CHECK = "1";
    NPM_CONFIG_UPDATE_NOTIFIER = "false";
  };

  tips = [
    {
      key = "Isolated Agent Box";
      cmd = "box                          (private .box/home & /work)";
    }
    {
      key = "AST Search/Edit";
      cmd = "ast-grep --pattern 'fn \$NAME(\$\$\$)'";
    }
    {
      key = "Symbol Map";
      cmd = "ctags --output-format=json -R .";
    }
    {
      key = "Format / Lint";
      cmd = "ruff check . / biome check . / shellcheck *.sh";
    }
    {
      key = "PDF / Web Text";
      cmd = "pdftotext doc.pdf -  /  curl -fsSL <url> | htmlq 'article' --text";
    }
    {
      key = "Blackboard SQL";
      cmd = "sqlite3 blackboard.db '.tables'";
    }
  ];

  notes = [
    "Provider-neutral: configure per-agent keys & endpoints inside .box/home"
    "Local GGUF server (from dev ai): http://127.0.0.1:8080/v1"
    "Install & run agents safely inside Box; wipe anytime with: box --clean"
  ];

  extraHook = ''
    # Keep project & sandbox Python environments free of global Nix library leakage
    unset PYTHONPATH

    # Expose user/sandbox-local tool bins (.box/home inside Box) when present
    for _agent_bin in "$HOME/.local/bin" "$HOME/.bun/bin" "$HOME/.npm-global/bin"; do
      if [ -d "$_agent_bin" ]; then
        case ":$PATH:" in
          *":$_agent_bin:"*) ;;
          *) export PATH="$_agent_bin:$PATH" ;;
        esac
      fi
    done
    unset _agent_bin

    # Auto-activate project virtual environment if present
    if [ -d .venv ]; then
      # shellcheck disable=SC1091
      source .venv/bin/activate
      printf '\033[1;32m🤖 Activated project .venv\033[0m\n'
    fi

    if [ -t 1 ] && [ -z "''${DEVSHELL_QUIET:-}" ]; then
      printf '  \033[1;30mRuntimes: Python %s · uv %s · Node %s · Bun %s\033[0m\n' \
        "$(python3 -c 'import platform; print(platform.python_version())' 2>/dev/null)" \
        "$(uv --version 2>/dev/null | cut -d' ' -f2)" \
        "$(node -v 2>/dev/null)" \
        "$(bun --version 2>/dev/null)"
    fi
  '';
}
