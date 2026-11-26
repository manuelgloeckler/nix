{
  description = "Nix configs for macOS and Linux server environments";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # Pin: last nixpkgs revision with opencode 1.19.3 (v2 bumped Oct 19, 2026).
    # Used only by the opencodeV1Overlay below; remove once configs are v2-ready.
    nixpkgs-opencode.url = "github:NixOS/nixpkgs/48571feca7fb156248ed747dab5860467c141768";
    # Pin: last nixpkgs revision whose Swift builds Herdi (Nov 15 moved to Apple
    # SDK 27, where SwiftUI's @State needs a macro plugin only Xcode ships).
    nixpkgs-herdi.url = "github:NixOS/nixpkgs/4fe25e12eb9f4c744966dd3de5a05246cf098601";
    nix-darwin.url = "github:LnL7/nix-darwin/master";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    mac-app-util.url = "github:hraban/mac-app-util";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    nix-homebrew.url = "github:zhaofengli-wip/nix-homebrew";
    # nix-homebrew pins brew 7.0.4, whose cask DSL rejects `zap :not_required`
    # (used by current font-* casks). 7.0.9+ accepts it.
    nix-homebrew.inputs.brew-src.url = "github:Homebrew/brew/7.0.11";

    # Optional: Declarative tap management
    homebrew-core = { url = "github:homebrew/homebrew-core"; flake = false; };
    homebrew-cask = { url = "github:Homebrew/homebrew-cask"; flake = false; };
    homebrew-bundle = { url = "github:homebrew/homebrew-bundle"; flake = false; };
    homebrew-services = { url = "github:homebrew/homebrew-services"; flake = false; };

    # Additional taps for formulae used below
    felixkratz-formulae = { url = "github:FelixKratz/homebrew-formulae"; flake = false; };

  };

  outputs = inputs@{ self, nix-darwin, nixpkgs, nixpkgs-opencode, nixpkgs-herdi, mac-app-util, home-manager, nix-homebrew,
                     homebrew-core, homebrew-cask, homebrew-bundle, homebrew-services,
                     felixkratz-formulae, ... }:
  let
    # Keep opencode on 1.x (config/skills/commands not yet v2-ready).
    opencodeV1Overlay = final: prev: {
      opencode = nixpkgs-opencode.legacyPackages.${prev.stdenv.hostPlatform.system}.opencode;
      herdi = nixpkgs-herdi.legacyPackages.${prev.stdenv.hostPlatform.system}.callPackage ./pkgs/herdi.nix { };
    };

    configuration = { pkgs, lib, ... }: {
      nixpkgs = {
        hostPlatform = "aarch64-darwin";
        overlays = [ opencodeV1Overlay ];
        config = {
          allowUnfree = true;
          # Avoid surprising breakages
          allowBroken = false;
        };
      };

      # Base packages
      environment.systemPackages = with pkgs; [
        git
        gh 
        github-mcp-server
        lazygit 
        vim neovim 
        tree-sitter 
        fd 
        ripgrep 
        jq 
        imagemagick
        chafa
        kitty       # only for `kitten icat`: exact-pixel previews through Ghostty's kitty-graphics support
        imagemagick.dev   # ships MagickWand.pc — needed for the magick LuaRock that image.nvim builds against
        pkg-config
        obsidian 
        herdi  # herdr-remote menu-bar app
        vscode 
        wget 
        fastfetch
        uv 
        nodejs_22 
        python3 
        python3Packages.jupytext 
        ghostscript
        cargo 
        lowfi
        ffmpeg 
        macmon 
        opencode
        claude-code
        pi-coding-agent  # pi coding agent; config in dotfiles/pi
        herdr       # terminal multiplexer/runtime for coding agents; nvim integration via herdr-nvim
        texpresso   # live LaTeX renderer; pairs with let-def/texpresso.vim in nvim
        tectonic    # single-binary TeX engine texpresso uses to actually compile (no system TeX needed)
        eternal-terminal  # et client: ssh sessions that survive sleep/network changes
      ];

      # ET sends crash/error reports by default; opt out on the client.
      environment.variables.ET_NO_TELEMETRY = "1";

      # Enable flakes & nix-command
      nix.settings.experimental-features = [ "nix-command" "flakes" ];

      # Shells
      programs.zsh.enable = true;

      # macOS defaults
      system.defaults = {
        dock = {
          autohide = true;
          persistent-apps = [
            "/Applications/Ghostty.app"
            "/Applications/Google Chrome.app"
            "/System/Applications/Mail.app"
            "/System/Applications/Calendar.app"
          ];
          magnification = false;
          mineffect = "genie";
          mru-spaces = false; # Do not rearrange Spaces
        };
        finder = {
          FXPreferredViewStyle = "clmv";
          CreateDesktop = false; # Hide desktop icons
          AppleShowAllFiles = true;
          ShowPathbar = true;
          ShowStatusBar = true;
        };
        loginwindow.GuestEnabled = false;
        NSGlobalDomain = {
          AppleInterfaceStyle = "Dark";
          AppleInterfaceStyleSwitchesAutomatically = false;
          KeyRepeat = 2;
          ApplePressAndHoldEnabled = false;
          InitialKeyRepeat = 15;
          "com.apple.keyboard.fnState" = true;
        };
        spaces.spans-displays = false; # Separate Spaces per display (for yabai)
      };

      system.defaults.CustomUserPreferences = {
        NSGlobalDomain = {
          NSWindowResizeTime = 0.001;
          NSAutomaticWindowAnimationsEnabled = false;
        };

        "com.apple.dock" = {
          expose-animation-duration = 0.1;
        };

        "com.apple.universalaccess" = {
          reduceMotion = true;
        };
      };

      # Update individual shortcuts rather than replacing the entire shortcut
      # dictionary, then tell macOS to reload them (SystemUIServer alone isn't enough).
      # Use XML values: the old-style `{ enabled = 0; }` syntax stores strings,
      # which macOS ignores, so the shortcuts stay active.
      system.activationScripts.postActivation.text = ''
        user_id="$(id -u manug)"
        hotkey() {
          launchctl asuser "$user_id" sudo --user=manug -- /usr/bin/defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "$1" "$2"
        }
        # Disable a Space-based shortcut: hotkey id, modifier mask.
        disable_space_hotkey() {
          hotkey "$1" "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>$2</integer></array><key>type</key><string>standard</string></dict></dict>"
        }
        hotkey 36 '<dict><key>enabled</key><false/></dict>'
        # Ctrl+Space / Ctrl+Opt+Space switch input sources; Herdr's prefix needs Ctrl+Space.
        disable_space_hotkey 60 262144
        disable_space_hotkey 61 786432
        disable_space_hotkey 64 1048576
        launchctl asuser "$user_id" sudo --user=manug -- /System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings -u
      '';

      # Use custom launchd agents instead of nix-darwin services or brew services
      #services.yabai.enable = lib.mkForce false;
      #services.skhd.enable = lib.mkForce false;

      ## Launch WM components via launchd (user agents)
      #launchd.user.agents.borders = {
      #  serviceConfig = {
      #    ProgramArguments = [ "/opt/homebrew/bin/borders" ];
      #    RunAtLoad = true;
      #    KeepAlive = true;
      #  };
      #};

      # Herdi watches local Herdr agents plus the servers set in herdiRemotes.
      launchd.user.agents.herdi.serviceConfig = {
        ProgramArguments = [ "${pkgs.herdi}/Applications/Herdi.app/Contents/MacOS/Herdi" ];
        RunAtLoad = true;
      };

      # Homebrew declarative management
      homebrew = {
        enable = true;

        taps = [
          "FelixKratz/formulae"
        ];

        brews = [
          "mas"
          "lua"
          "switchaudio-osx"
          "nowplaying-cli"
          "tgpt"
          # Helpful extras
          # WM stack
          "FelixKratz/formulae/borders"
        ];

        casks = [
          "zoom"
          "inkscape"
          "karabiner-elements"
          "linearmouse"
          "raycast"
          "rectangle"
          "hammerspoon"     # keyboard focus across displays (dotfiles/hammerspoon)
          "font-jetbrains-mono"
          "font-jetbrains-mono-nerd-font"
          "ghostty"
          "klatexformula"
          "basictex"
          "sf-symbols"
        ];

        masApps = {
          # New MAS needs sudo... not compatible
          #"Microsoft Word" = 462054704;
          #"Microsoft Excel" = 462058435;
          #"Microsoft PowerPoint" = 462062816;
          #"Microsoft OneNote" = 784801555;
          #"OneDrive" = 823766827;
          #"Highlights" = 1498912833;
        };

        onActivation.autoUpdate = true;
        onActivation.upgrade = true;
      };


      # Version pins
      system.configurationRevision = self.rev or self.dirtyRev or null;
      # Required by recent nix-darwin: primary login user
      system.primaryUser = "manug";
      system.stateVersion = 6; # nix-darwin versioning
    };

    linuxServerHomeModule = { pkgs, lib, ... }: {
      home = {
        username = "manug";
        homeDirectory = "/home/manug";
        stateVersion = "24.11";
      };

      targets.genericLinux.enable = true;
      programs.home-manager.enable = true;

      home.sessionVariables.ET_NO_TELEMETRY = "1";

      home.packages = with pkgs; [
        git
        gh
        github-mcp-server
        lazygit
        vim
        neovim
        tree-sitter
        fd
        ripgrep
        jq
        imagemagick
        chafa
        imagemagick.dev   # ships MagickWand.pc — needed for the magick LuaRock that image.nvim builds against
        pkg-config
        wget
        fastfetch
        uv
        nodejs_22
        python3
        python3Packages.jupytext
        ghostscript
        cargo
        ffmpeg
        opencode
        claude-code
        pi-coding-agent  # pi coding agent; config in dotfiles/pi
        herdr       # terminal multiplexer/runtime for coding agents; nvim integration via herdr-nvim
        texpresso   # live LaTeX renderer; pairs with let-def/texpresso.vim in nvim
        texlive.combined.scheme-medium   # Linux box has no basictex, give texpresso a real TeX install
        eternal-terminal  # et client + etserver + etterminal
      ];

      # `et` launches etterminal over a non-interactive ssh command. The box's
      # non-interactive PATH includes ~/.local/bin but not ~/.nix-profile/bin,
      # so link the helper where ssh can always find it.
      home.file.".local/bin/etterminal".source = "${pkgs.eternal-terminal}/bin/etterminal";

      # Single-user server: a user service is enough (etserver supports running
      # unprivileged). Linger is already enabled on hs-ts, so it survives logout.
      systemd.user.services.etserver = {
        Unit.Description = "Eternal Terminal server";
        Service = {
          ExecStart = "${pkgs.eternal-terminal}/bin/etserver --port=2022 --logtostdout";
          Restart = "always";
          RestartSec = 2;
        };
        Install.WantedBy = [ "default.target" ];
      };

      home.file.".gitconfig".source = ./dotfiles/git/.gitconfig;
      home.file.".local/bin/ticat-view" = { source = ./scripts/ticat-view; executable = true; };
      home.file.".local/bin/herdr-image-pane" = { source = ./dotfiles/bin/herdr-image-pane; executable = true; };
      home.file.".local/bin/sbi-skills" = { source = ./dotfiles/bin/sbi-skills; executable = true; };
      home.file.".local/bin/herdr-fleet" = { source = ./dotfiles/bin/herdr-fleet; executable = true; };
      home.file.".local/bin/herdr-show-code" = { source = ./dotfiles/bin/herdr-show-code; executable = true; };
      home.file.".local/bin/google-workspace-mcp" = { source = ./dotfiles/bin/google-workspace-mcp; executable = true; };
      home.file.".local/bin/tmux-maybe-preview" = { source = ./scripts/tmux-maybe-preview; executable = true; };
      home.file.".local/bin/dotsync" = {
        text = ''
          #!${pkgs.bash}/bin/bash
          exec ${pkgs.bash}/bin/bash ${./scripts/dotsync} ${./dotfiles} ${./scripts/dotsync-remote} ${./scripts/dotsync-env} "$@"
        '';
        executable = true;
      };
      programs.tmux = {
        enable = true;
        plugins = [ {
          plugin = pkgs.tmuxPlugins.resurrect;
          extraConfig = ''
            set -g @resurrect-save 'S'
            set -g @resurrect-restore 'R'
          '';
        } ];
        extraConfig = builtins.readFile ./dotfiles/tmux/tmux.conf;
      };
      xdg.configFile."nvim".source = ./dotfiles/nvim;
      xdg.configFile."lazygit/config.yml".source = ./dotfiles/lazygit/config.yml;

      xdg.configFile."opencode/opencode.json".source = ./dotfiles/opencode/opencode.json;
      xdg.configFile."opencode/system-prompt.md".source = ./dotfiles/opencode/system-prompt.md;
      xdg.configFile."opencode/skills".source = ./dotfiles/opencode/skills;
      xdg.configFile."opencode/commands".source = ./dotfiles/opencode/commands;
      xdg.configFile."opencode/themes".source = ./dotfiles/opencode/themes;

      # pi: models, MCP servers and skills mirror OpenCode. /settings writes
      # settings.json, so install a writable copy; nix wins on the next switch.
      home.file.".pi/agent/models.json".source = ./dotfiles/pi/models.json;
      home.file.".pi/agent/mcp.json".source = ./dotfiles/pi/mcp.json;
      home.file.".pi/agent/APPEND_SYSTEM.md".source = ./dotfiles/opencode/system-prompt.md;
      home.activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        ${pkgs.coreutils}/bin/install -Dm0644 ${./dotfiles/pi/settings.json} "$HOME/.pi/agent/settings.json"
      '';

      # Herdr writes TUI settings (theme, onboarding) back into config.toml, so
      # install a writable copy rather than a read-only store symlink; nix wins
      # again on the next switch.
      home.activation.herdrConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        rm -f "$HOME/.config/herdr/config.toml"
        ${pkgs.coreutils}/bin/install -Dm0644 ${./dotfiles/herdr/config.toml} "$HOME/.config/herdr/config.toml"
      '';

      home.file.".claude/CLAUDE.md".source = ./dotfiles/claude/CLAUDE.md;

      home.activation.claudeCodeConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        settings_json="$HOME/.claude/settings.json"
        claude_json="$HOME/.claude.json"
        tmp="$(${pkgs.coreutils}/bin/mktemp)"
        mkdir -p "$HOME/.claude"

        if [ ! -f "$settings_json" ]; then
          printf '{}\n' > "$settings_json"
        fi

        if ${pkgs.jq}/bin/jq --slurpfile settings ${./dotfiles/claude/settings.json} '
          .enableAllProjectMcpServers = $settings[0].enableAllProjectMcpServers |
          .autoCompactEnabled = $settings[0].autoCompactEnabled |
          .askUserQuestionTimeout = $settings[0].askUserQuestionTimeout |
          .permissions = (.permissions // {}) |
          .permissions.defaultMode = $settings[0].permissions.defaultMode |
          .permissions.additionalDirectories = (((.permissions.additionalDirectories // []) + ($settings[0].permissions.additionalDirectories // [])) | unique) |
          .permissions.allow = (((.permissions.allow // []) + ($settings[0].permissions.allow // [])) | unique) |
          .permissions.deny = $settings[0].permissions.deny |
          .env = ((.env // {}) * ($settings[0].env // {}))
        ' "$settings_json" > "$tmp"; then
          mv "$tmp" "$settings_json"
        else
          rm -f "$tmp"
          echo "Skipping Claude Code settings merge: $settings_json is not valid JSON" >&2
        fi

        tmp="$(${pkgs.coreutils}/bin/mktemp)"

        if [ ! -f "$claude_json" ]; then
          printf '{}\n' > "$claude_json"
        fi

        if ${pkgs.jq}/bin/jq --slurpfile mcp ${./dotfiles/claude/mcp.json} '
          .mcpServers = ((.mcpServers // {}) * ($mcp[0].mcpServers // {}))
        ' "$claude_json" > "$tmp"; then
          mv "$tmp" "$claude_json"
        else
          rm -f "$tmp"
          echo "Skipping Claude Code MCP merge: $claude_json is not valid JSON" >&2
        fi
      '';

      home.activation.openagents = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if ! command -v openagents >/dev/null 2>&1 && [ ! -f "$HOME/.openagents/nodejs/node_modules/.bin/openagents" ]; then
          echo "Installing OpenAgents..."
          curl -fsSL https://openagents.org/install.sh | bash 2>/dev/null || true
        fi
      '';

      # Seed each harness's skills dir from the canonical base. Copy only when a
      # skill is missing so per-harness copies can diverge and existing skills stay.
      home.activation.agentSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        base="${./dotfiles/opencode/skills}"
        for dir in "$HOME/.claude/skills" "$HOME/.codex/skills"; do
          mkdir -p "$dir"
          for skill in "$base"/*/; do
            name="$(basename "$skill")"
            # Refresh stale copies too, so skill edits reach every harness.
            if ! diff -rq "$skill" "$dir/$name" >/dev/null 2>&1; then
              chmod -R u+w "$dir/$name" 2>/dev/null || true
              rm -rf "$dir/$name"
              cp -R "$skill" "$dir/$name"
            fi
          done
        done
      '';

      # Install herdr plugins: the nvim sidebar/file-picker (the nvim-side plugin
      # only provides annotations), the herdr-bar command bar, the herdr-dagr run DAG and tsk
      # (plain-text tasks). All are global to the user, so guard on them to skip reinstalls.
      home.activation.herdrPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        if command -v herdr >/dev/null 2>&1; then
          if ! herdr plugin list 2>/dev/null | grep -q 'herdr-nvim'; then
            echo "Installing herdr-nvim plugin..."
            herdr plugin install ChmaraX/herdr-nvim --yes 2>/dev/null || \
              echo "herdr plugin install failed; run: herdr plugin install ChmaraX/herdr-nvim"
          fi
          if ! herdr plugin list 2>/dev/null | grep -q 'herdr-bar'; then
            echo "Installing herdr-bar plugin..."
            herdr plugin install jeffarese/herdr-bar --yes 2>/dev/null || \
              echo "herdr plugin install failed; run: herdr plugin install jeffarese/herdr-bar"
          fi
          if ! herdr plugin list 2>/dev/null | grep -q 'herdr-dagr'; then
            echo "Installing herdr-dagr plugin..."
            herdr plugin install aemrebarut/herdr-dagr --yes 2>/dev/null || \
              echo "herdr plugin install failed; run: herdr plugin install aemrebarut/herdr-dagr"
          fi
          if ! herdr plugin list 2>/dev/null | grep -q ' tsk '; then
            echo "Installing tsk plugin..."
            herdr plugin install chrisg32/tsk --yes 2>/dev/null || \
              echo "herdr plugin install failed; run: herdr plugin install chrisg32/tsk"
          fi
          # Put dagr on PATH so agents' dagr-producer skill can validate run files;
          # the plugin root changes on reinstall, so relink every switch.
          dagr_root="$(herdr plugin list --json 2>/dev/null | ${pkgs.jq}/bin/jq -r '.result.plugins[] | select(.plugin_id == "herdr-dagr") | .plugin_root')"
          if [ -x "$dagr_root/bin/dagr" ]; then
            mkdir -p "$HOME/.local/bin"
            ln -sfn "$dagr_root/bin/dagr" "$HOME/.local/bin/dagr"
          fi
        fi
      '';

      programs.zsh = {
        enable = true;
        # Slurm's client tools are Linux-only; ask the controller on hs-ts.
        shellAliases = {
          sinfo = "ssh hs-ts sinfo";
          squeue = "ssh hs-ts squeue";
          scancel = "ssh hs-ts scancel";
          sacct = "ssh hs-ts sacct";
        };
        initContent = ''

          # OpenAgents PATH
          export PATH="$HOME/.openagents/nodejs/node_modules/.bin:$PATH"

          # UV tools PATH
          export PATH="$HOME/.local/bin:$PATH"

          # GitHub MCP auth from gh CLI
          if command -v gh >/dev/null 2>&1; then
            _gh_pat="$(gh auth token 2>/dev/null || true)"
            if [ -n "$_gh_pat" ]; then
              export GITHUB_PAT="$_gh_pat"
            fi
            unset _gh_pat
          fi
        '';
      };
    };
  in
  {
    # Build with: darwin-rebuild switch --flake .#mac
    darwinConfigurations."mac" = nix-darwin.lib.darwinSystem {
      modules = [
        configuration
        mac-app-util.darwinModules.default
        nix-homebrew.darwinModules.nix-homebrew
        home-manager.darwinModules.home-manager
        {
          # nix-homebrew bootstrap & taps
          nix-homebrew = {
            enable = true;
            enableRosetta = true;   # Apple Silicon only
            user = "manug";        # Homebrew owner
            taps = {
              "homebrew/homebrew-core" = homebrew-core;
              "homebrew/homebrew-cask" = homebrew-cask;
              "homebrew/homebrew-bundle" = homebrew-bundle;
              "homebrew/homebrew-services" = homebrew-services;
              "felixkratz/formulae" = felixkratz-formulae;
            };
            mutableTaps = true;
            autoMigrate = true;
          };

          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "hm-backup";
            users."manug" = { pkgs, lib, config, ... }: {
              home = {
                username = "manug";
                homeDirectory = lib.mkForce "/Users/manug";
                stateVersion = "24.11";
              };

              # Herdi polls these over SSH; the phone dashboard is the relay on hs-ts
              # (scripts/herdr-relay-install).
              home.activation.herdiRemotes = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                /usr/bin/defaults write com.dcolinmorgan.herdi herdi_remotes -array hs-ts ws-ts ws2-ts
                # GUI apps lack the nix PATH, so point Herdi at herdr directly.
                /usr/bin/defaults write com.dcolinmorgan.herdi herdi_herdr_path -string /run/current-system/sw/bin/herdr
              '';

              home.activation.rectangleShortcuts = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                # Quit Rectangle so it reloads prefs
                /usr/bin/killall Rectangle >/dev/null 2>&1 || true

                # Ctrl+Opt+Cmd + Right Arrow => Next Display
                /usr/bin/defaults write com.knollsoft.Rectangle nextDisplay -dict \
                  keyCode -int 124 \
                  modifierFlags -int 1835008

                # Ctrl+Opt+Cmd + Left Arrow => Previous Display
                /usr/bin/defaults write com.knollsoft.Rectangle previousDisplay -dict \
                  keyCode -int 123 \
                  modifierFlags -int 1835008

                # Optional: start Rectangle at login
                /usr/bin/defaults write com.knollsoft.Rectangle launchOnLogin -bool true

                # Restart
                /usr/bin/open -gja Rectangle
              '';

              # dotfiles
              xdg.configFile."karabiner/karabiner.json" = {
                source = ./dotfiles/karabiner/karabiner.json;
                force = true;
              };
              home.file.".gitconfig".source = ./dotfiles/git/.gitconfig;
              home.file.".local/bin/ticat-view" = { source = ./scripts/ticat-view; executable = true; };
              home.file.".local/bin/herdr-image-pane" = { source = ./dotfiles/bin/herdr-image-pane; executable = true; };
              home.file.".local/bin/sbi-skills" = { source = ./dotfiles/bin/sbi-skills; executable = true; };
              home.file.".local/bin/herdr-fleet" = { source = ./dotfiles/bin/herdr-fleet; executable = true; };
              home.file.".local/bin/herdr-show-code" = { source = ./dotfiles/bin/herdr-show-code; executable = true; };
              home.file.".local/bin/google-workspace-mcp" = { source = ./dotfiles/bin/google-workspace-mcp; executable = true; };
              home.file.".local/bin/tmux-maybe-preview" = { source = ./scripts/tmux-maybe-preview; executable = true; };
              home.file.".local/bin/dotsync" = {
                text = ''
                  #!${pkgs.bash}/bin/bash
                  exec ${pkgs.bash}/bin/bash ${./scripts/dotsync} ${./dotfiles} ${./scripts/dotsync-remote} ${./scripts/dotsync-env} "$@"
                '';
                executable = true;
              };
              programs.tmux = {
                enable = true;
                plugins = [ {
                  plugin = pkgs.tmuxPlugins.resurrect;
                  extraConfig = ''
                    set -g @resurrect-save 'S'
                    set -g @resurrect-restore 'R'
                  '';
                } ];
                extraConfig = builtins.readFile ./dotfiles/tmux/tmux.conf;
              };
              xdg.configFile."ghostty/config".source = ./dotfiles/ghostty/config;
              xdg.configFile."ghostty/themes".source = ./dotfiles/ghostty/themes;
              xdg.configFile."nvim".source = ./dotfiles/nvim;

              # WM + bar configs
              # yabai/skhd disabled and not linked

              # Lazygit config
              xdg.configFile."lazygit/config.yml".source = ./dotfiles/lazygit/config.yml;

              # OpenCode config
              xdg.configFile."opencode/opencode.json".source = ./dotfiles/opencode/opencode.json;
              xdg.configFile."opencode/system-prompt.md".source = ./dotfiles/opencode/system-prompt.md;
              xdg.configFile."opencode/skills".source = ./dotfiles/opencode/skills;
              xdg.configFile."opencode/commands".source = ./dotfiles/opencode/commands;
              xdg.configFile."opencode/themes".source = ./dotfiles/opencode/themes;

              # pi: models, MCP servers and skills mirror OpenCode. /settings writes
              # settings.json, so install a writable copy; nix wins on the next switch.
              home.file.".pi/agent/models.json".source = ./dotfiles/pi/models.json;
              home.file.".pi/agent/mcp.json".source = ./dotfiles/pi/mcp.json;
              home.file.".pi/agent/APPEND_SYSTEM.md".source = ./dotfiles/opencode/system-prompt.md;
              home.activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                ${pkgs.coreutils}/bin/install -Dm0644 ${./dotfiles/pi/settings.json} "$HOME/.pi/agent/settings.json"
              '';

              # Herdr writes TUI settings (theme, onboarding) back into
              # config.toml, so install a writable copy rather than a read-only
              # store symlink; nix wins again on the next switch.
              home.activation.herdrConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                rm -f "$HOME/.config/herdr/config.toml"
                ${pkgs.coreutils}/bin/install -Dm0644 ${./dotfiles/herdr/config.toml} "$HOME/.config/herdr/config.toml"
              '';

              # Claude Code config
              # Hammerspoon: Hyper+H/L focus the display to the west/east.
              home.file.".hammerspoon/init.lua".source = ./dotfiles/hammerspoon/init.lua;

              home.file.".claude/CLAUDE.md".source = ./dotfiles/claude/CLAUDE.md;

              home.activation.claudeCodeConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                settings_json="$HOME/.claude/settings.json"
                claude_json="$HOME/.claude.json"
                tmp="$(${pkgs.coreutils}/bin/mktemp)"
                mkdir -p "$HOME/.claude"

                if [ ! -f "$settings_json" ]; then
                  printf '{}\n' > "$settings_json"
                fi

                if ${pkgs.jq}/bin/jq --slurpfile settings ${./dotfiles/claude/settings.json} '
                  .enableAllProjectMcpServers = $settings[0].enableAllProjectMcpServers |
                  .autoCompactEnabled = $settings[0].autoCompactEnabled |
                  .askUserQuestionTimeout = $settings[0].askUserQuestionTimeout |
                  .permissions = (.permissions // {}) |
                  .permissions.defaultMode = $settings[0].permissions.defaultMode |
                  .permissions.additionalDirectories = (((.permissions.additionalDirectories // []) + ($settings[0].permissions.additionalDirectories // [])) | unique) |
                  .permissions.allow = (((.permissions.allow // []) + ($settings[0].permissions.allow // [])) | unique) |
                  .permissions.deny = $settings[0].permissions.deny |
                  .env = ((.env // {}) * ($settings[0].env // {}))
                ' "$settings_json" > "$tmp"; then
                  mv "$tmp" "$settings_json"
                else
                  rm -f "$tmp"
                  echo "Skipping Claude Code settings merge: $settings_json is not valid JSON" >&2
                fi

                tmp="$(${pkgs.coreutils}/bin/mktemp)"

                if [ ! -f "$claude_json" ]; then
                  printf '{}\n' > "$claude_json"
                fi

                if ${pkgs.jq}/bin/jq --slurpfile mcp ${./dotfiles/claude/mcp.json} '
                  .mcpServers = ((.mcpServers // {}) * ($mcp[0].mcpServers // {}))
                ' "$claude_json" > "$tmp"; then
                  mv "$tmp" "$claude_json"
                else
                  rm -f "$tmp"
                  echo "Skipping Claude Code MCP merge: $claude_json is not valid JSON" >&2
                fi
              '';

              home.activation.openagents = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                if ! command -v openagents >/dev/null 2>&1 && [ ! -f "$HOME/.openagents/nodejs/node_modules/.bin/openagents" ]; then
                  echo "Installing OpenAgents..."
                  curl -fsSL https://openagents.org/install.sh | bash 2>/dev/null || true
                fi
              '';

              # Seed each harness's skills dir from the canonical base. Copy only when a
              # skill is missing so per-harness copies can diverge and existing skills stay.
              home.activation.agentSkills = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                base="${./dotfiles/opencode/skills}"
                for dir in "$HOME/.claude/skills" "$HOME/.codex/skills"; do
                  mkdir -p "$dir"
                  for skill in "$base"/*/; do
                    name="$(basename "$skill")"
                    # Refresh stale copies too, so skill edits reach every harness.
                    if ! diff -rq "$skill" "$dir/$name" >/dev/null 2>&1; then
                      chmod -R u+w "$dir/$name" 2>/dev/null || true
                      rm -rf "$dir/$name"
                      cp -R "$skill" "$dir/$name"
                    fi
                  done
                done
              '';

              # Install herdr plugins: nvim sidebar/file-picker (the nvim-side
              # lazy plugin only provides annotations), herdr-bar command bar,
              # herdr-dagr run DAG and tsk (plain-text tasks). All are global to
              # the user, so guard to skip reinstalls.
              home.activation.herdrPlugins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
                if command -v herdr >/dev/null 2>&1; then
                  if ! herdr plugin list 2>/dev/null | grep -q 'herdr-nvim'; then
                    echo "Installing herdr-nvim plugin..."
                    herdr plugin install ChmaraX/herdr-nvim --yes 2>/dev/null || \
                      echo "herdr plugin install failed; run: herdr plugin install ChmaraX/herdr-nvim"
                  fi
                  if ! herdr plugin list 2>/dev/null | grep -q 'herdr-bar'; then
                    echo "Installing herdr-bar plugin..."
                    herdr plugin install jeffarese/herdr-bar --yes 2>/dev/null || \
                      echo "herdr plugin install failed; run: herdr plugin install jeffarese/herdr-bar"
                  fi
                  if ! herdr plugin list 2>/dev/null | grep -q 'herdr-dagr'; then
                    echo "Installing herdr-dagr plugin..."
                    herdr plugin install aemrebarut/herdr-dagr --yes 2>/dev/null || \
                      echo "herdr plugin install failed; run: herdr plugin install aemrebarut/herdr-dagr"
                  fi
                  if ! herdr plugin list 2>/dev/null | grep -q ' tsk '; then
                    echo "Installing tsk plugin..."
                    herdr plugin install chrisg32/tsk --yes 2>/dev/null || \
                      echo "herdr plugin install failed; run: herdr plugin install chrisg32/tsk"
                  fi
                  # Put dagr on PATH so agents' dagr-producer skill can validate run files;
                  # the plugin root changes on reinstall, so relink every switch.
                  dagr_root="$(herdr plugin list --json 2>/dev/null | ${pkgs.jq}/bin/jq -r '.result.plugins[] | select(.plugin_id == "herdr-dagr") | .plugin_root')"
                  if [ -x "$dagr_root/bin/dagr" ]; then
                    mkdir -p "$HOME/.local/bin"
                    ln -sfn "$dagr_root/bin/dagr" "$HOME/.local/bin/dagr"
                  fi
                fi
              '';

              programs.zsh = {
                enable = true;
                # Slurm's client tools are Linux-only; ask the controller on hs-ts.
                shellAliases = {
                  sinfo = "ssh hs-ts sinfo";
                  squeue = "ssh hs-ts squeue";
                  scancel = "ssh hs-ts scancel";
                  sacct = "ssh hs-ts sacct";
                };
                initContent = ''

                  # OpenAgents PATH
                  export PATH="$HOME/.openagents/nodejs/node_modules/.bin:$PATH"

                  # UV tools PATH
                  export PATH="$HOME/.local/bin:$PATH"

                  # GitHub MCP auth from gh CLI
                  if command -v gh >/dev/null 2>&1; then
                    _gh_pat="$(gh auth token 2>/dev/null || true)"
                    if [ -n "$_gh_pat" ]; then
                      export GITHUB_PAT="$_gh_pat"
                    fi
                    unset _gh_pat
                  fi

                  # Show system info at shell start
                  if command -v fastfetch >/dev/null 2>&1; then
                      fastfetch
                  fi
                '';
              };

              # Managed by launchd user agents defined above
            };
          };
        }
      ];
    };

    # Build with: home-manager switch --flake .#linux-server
    homeConfigurations."linux-server" = home-manager.lib.homeManagerConfiguration {
      pkgs = import nixpkgs {
        system = "x86_64-linux";
        config = {
          allowUnfree = true;
          allowBroken = false;
        };
        overlays = [ opencodeV1Overlay ];
      };

      modules = [
        linuxServerHomeModule
      ];
    };
  };
}
