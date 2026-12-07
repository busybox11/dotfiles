{
  config,
  lib,
  pkgs,
  dotfilesPath,
  flakeHost,
  nestedInNixOS ? false,
  ...
}:

let
  nhSwitch =
    if nestedInNixOS then "nh os switch -H ${flakeHost}" else "nh home switch -c ${flakeHost}";
in
{
  home.packages =
    with pkgs;
    [
      zsh-powerlevel10k
      zoxide
      eza
      direnv
    ]
    ++ lib.optional (!nestedInNixOS) nh;

  programs.zsh = {
    dotDir = config.home.homeDirectory;

    enable = true;
    enableCompletion = true;

    history = {
      extended = true;
    };

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "git-extras"
        "fzf"
        "zoxide"
        "eza"
        "colorize"
        "extract"
        "docker"
        "docker-compose"
        "systemd"
        "tailscale"
        "nvm"
        "command-not-found"
        "direnv"
      ];
    };

    shellAliases = {
      cdot = "cd ${dotfilesPath}";
      hmdot-upd = nhSwitch;

      n = "nvim";
      z = "nocorrect z";
      dmenu = "vicinae dmenu";
    };

    sessionVariables = {
      ARCHFLAGS = "-arch $(uname -m)"; # host-specific config todo

      EDITOR = "nvim"; # maybe set in nvim nix module later on / handle ssh sessions

      COMPLETION_WAITING_DOTS = "true";

      NH_FLAKE = dotfilesPath;
    };

    initContent = lib.mkMerge [
      (lib.mkOrder 1 ''
        if [[ -n "$TERM" ]] && command -v tput &>/dev/null; then
          export SUDO_PROMPT="$(tput bel)$(tput setab 1 setaf 7 bold)[sudo]$(tput sgr0) $(tput setaf 6)password for$(tput sgr0) $(tput setaf 5)%p$(tput sgr0): "
        else
          export SUDO_PROMPT="[sudo] password for %p: "
        fi
      '')
      (lib.mkOrder 10 ''
        _dotfiles_is_ai_agent_shell() {
          local v
          for v in AI_AGENT AGENT CURSOR_AGENT CURSOR_SANDBOX OPENCODE OPENCODE_PID \
            CLAUDECODE CLAUDE_CODE_CHILD_SESSION CODEX_THREAD_ID CODEX_SANDBOX CODEX_CI \
            GEMINI_CLI AUGMENT_AGENT CLINE_ACTIVE ROO_ACTIVE ANTIGRAVITY_AGENT \
            AMP_CURRENT_THREAD_ID COPILOT_AGENT_SESSION_ID CRUSH GOOSE_TERMINAL; do
            [[ -n "''${(P)v}" ]] && return 0
          done
          return 1
        }
        typeset -g _DOTFILES_AI_AGENT_SHELL=0
        _dotfiles_is_ai_agent_shell && typeset -g _DOTFILES_AI_AGENT_SHELL=1
      '')
      (lib.mkOrder 50 ''
        # gitstatus needs job control; without it init fails and leaves $?=1
        if (( ! _DOTFILES_AI_AGENT_SHELL )) && [[ -o interactive ]] && ! setopt monitor 2>/dev/null; then
          typeset -g _p9k_no_gitstatus=1 POWERLEVEL9K_DISABLE_GITSTATUS=1 POWERLEVEL9K_VCS_BACKENDS=()
          rm -f "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-dump-''${(%):-%n}.zsh"{,.zwc} \
                "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"{,.zwc} 2>/dev/null
        fi
      '')
      (lib.mkOrder 100 ''
        zstyle ':omz:plugins:eza' 'header' no
        zstyle ':omz:plugins:eza' 'dirs-first' yes
        zstyle ':omz:plugins:eza' 'git-status' yes
        zstyle ':omz:plugins:eza' 'icons' yes
        zstyle ':omz:plugins:nvm' lazy yes
      '')
      (lib.mkOrder 500 ''
        if (( _DOTFILES_AI_AGENT_SHELL )); then
          PROMPT='%n@%m %1~ %# '
        else
          if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
            source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
          fi
          source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme
          source ${../../../shell/p10k.zsh}
        fi
      '')
      (lib.mkBefore ''
        hmu() {
          cd ${dotfilesPath} &&
          nix flake update --commit-lock-file &&
          ${nhSwitch} &&
          cd -
        }
      '')
      (lib.mkOrder 1500 ''
        export PATH="$HOME/.bun/bin:$HOME/.cache/.bun/bin:$PATH:$HOME/.local/bin:$HOME/go/bin:$HOME/.cargo/bin"
        (( ! _DOTFILES_AI_AGENT_SHELL )) && typeset -g POWERLEVEL9K_TERM_SHELL_INTEGRATION=true
        [ "$TERM" = "xterm-kitty" ] && alias ssh="kitty +kitten ssh"
      '')
      (lib.mkOrder 2000 ''
        # clear spurious non-zero when gitstatus failed during p10k init
        if (( ! _DOTFILES_AI_AGENT_SHELL )) && (( ! ''${+_GITSTATUS_STATE_POWERLEVEL9K} || _GITSTATUS_STATE_POWERLEVEL9K != 2 )); then
          true
        fi
      '')
    ];
  };
}
