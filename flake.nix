{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    quickshell = {
      url = "git+https://git.outfoxxed.me/outfoxxed/quickshell";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      quickshell,
      self,
    }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f system);
    in
    {
      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          qtMultimedia = pkgs.kdePackages.qtmultimedia;
          qtImageFormats = pkgs.kdePackages.qtimageformats;
          libvaUtils = pkgs.libva-utils;
          ffmpeg = pkgs.ffmpeg-full;
          kirigami = pkgs.kdePackages.kirigami.unwrapped;
          qmlQuickshell = quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default;
          lockPamConfig = pkgs.writeTextDir "etc/pam.d/quickshell-lock" ''
            auth required ${pkgs.pam}/lib/security/pam_unix.so
          '';
          mediaEngine = pkgs.stdenv.mkDerivation {
            pname = "qs-mediaengine";
            version = "0.1.0";
            src = ./plugins/mediaengine;
            nativeBuildInputs = [
              pkgs.cmake
              pkgs.ninja
            ];
            buildInputs = [
              pkgs.qt6.qtbase
              pkgs.qt6.qtdeclarative
              pkgs.sqlite
            ];
            dontWrapQtApps = true;
          };
          displayPowerPlugin = pkgs.stdenv.mkDerivation {
            pname = "qs-displaypower";
            version = "0.1.0";
            src = ./plugins/displaypower;
            nativeBuildInputs = [
              pkgs.cmake
              pkgs.ninja
              pkgs.pkg-config
              pkgs.wayland-scanner
            ];
            buildInputs = [
              pkgs.qt6.qtbase
              pkgs.qt6.qtdeclarative
              pkgs.wayland
            ];
            cmakeFlags = [ "-DWLR_PROTOCOLS=${pkgs.wlr-protocols}/share/wlr-protocols" ];
            dontWrapQtApps = true;
          };
          cachePlugin = pkgs.stdenv.mkDerivation {
            pname = "qs-cache";
            version = "0.1.0";
            src = ./plugins/cache;
            nativeBuildInputs = [
              pkgs.cmake
              pkgs.ninja
            ];
            buildInputs = [
              pkgs.qt6.qtbase
              pkgs.qt6.qtdeclarative
              pkgs.sqlite
            ];
            dontWrapQtApps = true;
          };
        in
        rec {
          config = pkgs.stdenv.mkDerivation {
            name = "quickshell-config";
            src = pkgs.lib.fileset.toSource {
              root = ./.;
              fileset = pkgs.lib.fileset.unions [
                ./shell.qml
                ./greeter.qml
                ./components
                ./controlcenter
                ./core
                ./editor
                ./island
                ./modules
                ./panels
                ./services
              ];
            };
            installPhase = ''
              mkdir -p $out
              cp -r * $out/
            '';
          };

          quickshell = pkgs.symlinkJoin {
            name = "quickshell-wrapped";
            meta.mainProgram = "qs";
            paths = [
              qmlQuickshell
              mediaEngine
              cachePlugin
              displayPowerPlugin
            ];
            nativeBuildInputs = [ pkgs.makeWrapper ];
            postBuild = ''
              for bin in $out/bin/*; do
                wrapProgram "$bin" \
                  --prefix QML2_IMPORT_PATH : "${qtMultimedia}/lib/qt-6/qml" \
                  --prefix QML2_IMPORT_PATH : "${mediaEngine}/lib/qt-6/qml" \
                  --prefix QML2_IMPORT_PATH : "${cachePlugin}/lib/qt-6/qml" \
                  --prefix QML2_IMPORT_PATH : "${displayPowerPlugin}/lib/qt-6/qml" \
                  --prefix QML2_IMPORT_PATH : "${kirigami}/lib/qt-6/qml" \
                  --prefix QT_PLUGIN_PATH : "${qtMultimedia}/lib/qt-6/plugins" \
                  --prefix QT_PLUGIN_PATH : "${qtImageFormats}/lib/qt-6/plugins" \
                  --prefix PATH : "${libvaUtils}/bin" \
                  --prefix PATH : "${ffmpeg}/bin" \
                  --set QS_BUSCTL_PATH "${pkgs.systemd}/bin/busctl" \
                  --prefix XDG_DATA_DIRS : "${pkgs.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs.gsettings-desktop-schemas.name}" \
                  --set QS_LOG_FILE /dev/stderr \
                  --set QS_LOCK_PAM_DIRECTORY "${lockPamConfig}/etc/pam.d" \
                  --add-flags "--verbose"
              done
            '';
          };

          default = quickshell;
        }
      );

      apps = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          wrappedShell = self.packages.${system}.quickshell;
          qualityTools = [
            pkgs.git
            pkgs.bash
            pkgs.qt6.qtdeclarative
            pkgs.clang-tools
            pkgs.nixfmt
          ];
          makeQualityApp = name: text: {
            type = "app";
            meta.description = "Quickshell project quality tool: ${name}";
            program = "${
              pkgs.writeShellApplication {
                inherit name;
                runtimeInputs = qualityTools;
                inherit text;
              }
            }/bin/${name}";
          };
          formatCheck = ''
            root=$(git rev-parse --show-toplevel)
            cd "$root"
            if (($#)); then files=("$@"); else
              mapfile -t files < <(
                {
                  git diff --name-only --diff-filter=ACMRT HEAD -- '*.qml' '*.cpp' '*.h' '*.js' 'flake.nix' ':!temp/**' ':!notes/**'
                  git ls-files --others --exclude-standard -- '*.qml' '*.cpp' '*.h' '*.js' 'flake.nix' ':!temp/**' ':!notes/**'
                } | sort -u
              )
            fi
            status=0
            tmp=$(mktemp -d)
            trap 'rm -rf "$tmp"' EXIT
            for file in "''${files[@]}"; do
              [[ -f "$file" ]] || continue
              case "$file" in
                *.qml|*.js)
                  out="$tmp/$(basename "$file")"
                  if ! qmlformat "$file" > "$out"; then echo "format: qmlformat failed: $file" >&2; status=1
                  elif ! diff -u "$file" "$out" >/dev/null; then echo "format: $file is not qmlformat-clean" >&2; status=1; fi ;;
                *.cpp|*.h) clang-format --dry-run --Werror "$file" >/dev/null || { echo "format: $file is not clang-format-clean" >&2; status=1; } ;;
                flake.nix) nixfmt --check "$file" >/dev/null || { echo "format: $file is not nixfmt-clean" >&2; status=1; } ;;
              esac
            done
            exit "$status"
          '';
          format = ''
            root=$(git rev-parse --show-toplevel)
            cd "$root"
            if (($#)); then files=("$@"); else mapfile -t files < <(rg --files -g '*.qml' -g '*.js' -g '*.cpp' -g '*.h' -g 'flake.nix' -g '!temp/**' -g '!notes/**' -g '!result/**'); fi
            for file in "''${files[@]}"; do
              [[ -f "$file" ]] || continue
              case "$file" in *.qml|*.js) qmlformat -i "$file" ;; *.cpp|*.h) clang-format -i "$file" ;; flake.nix) nixfmt "$file" ;; esac
            done
          '';
          lint = ''
            root=$(git rev-parse --show-toplevel)
            cd "$root"
            if (($#)); then files=("$@"); else
              mapfile -t files < <(
                {
                  git diff --name-only --diff-filter=ACMRT HEAD -- '*.qml' '*.js' ':!temp/**' ':!notes/**'
                  git ls-files --others --exclude-standard -- '*.qml' '*.js' ':!temp/**' ':!notes/**'
                } | sort -u
              )
            fi
            status=0
            lintArgs=(--max-warnings -1 --import disable --missing-property disable --missing-type disable --unresolved-type disable --unqualified disable --access-singleton-via-object disable --signal-handler-parameters disable)
            for file in "''${files[@]}"; do
              [[ -f "$file" ]] || continue
              qmllint "''${lintArgs[@]}" "$file" || status=1
              if [[ "$file" == *.qml ]] && rg -q '^Singleton[[:space:]]*\{' "$file" && ! rg -q '^import Quickshell([[:space:]]|$)' "$file"; then
                echo "lint: Quickshell Singleton without Quickshell import: $file" >&2
                status=1
              fi
              if [[ "$file" == *.qml ]] && rg -q 'Theme\.' "$file" && [[ "$file" != core/Theme.qml ]] && ! rg -q '^import qs\.core([[:space:]]|$)' "$file"; then
                echo "lint: Theme consumer without qs.core import: $file" >&2
                status=1
              fi
            done
            exit "$status"
          '';
          test = ''
            root=$(git rev-parse --show-toplevel)
            cd "$root"
            export QML2_IMPORT_PATH="${wrappedShell}/lib/qt-6/qml:${pkgs.qt6.qtdeclarative}/lib/qt-6/qml:${pkgs.kdePackages.qtmultimedia}/lib/qt-6/qml:${pkgs.kdePackages.kirigami.unwrapped}/lib/qt-6/qml''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
            hasInput=0
            for argument in "$@"; do
              if [[ "$argument" == "-input" ]]; then hasInput=1; fi
            done
            if ((hasInput)); then
              exec qmltestrunner "$@"
            else
              exec qmltestrunner -input tests "$@"
            fi
          '';
        in
        {
          format-check = makeQualityApp "quickshell-format-check" formatCheck;
          format = makeQualityApp "quickshell-format" format;
          lint = makeQualityApp "quickshell-lint" lint;
          test = makeQualityApp "quickshell-test" test;
          visual-lab = {
            type = "app";
            meta.description = "Quickshell isolated visual motion laboratory";
            program = "${
              pkgs.writeShellApplication {
                name = "quickshell-visual-lab";
                runtimeInputs = [
                  wrappedShell
                  pkgs.coreutils
                  pkgs.git
                ];
                text = ''
                  root=$(git rev-parse --show-toplevel)
                  lab=$(mktemp -d)
                  cleanup() {
                    rm -f "$lab/shell.qml" "$lab/tests"
                    rmdir "$lab"
                  }
                  trap cleanup EXIT
                  cp "$root/tests/visual/VisualLabEntry.qml" "$lab/shell.qml"
                  ln -s "$root/tests" "$lab/tests"
                  quickshell -p "$lab" "$@"
                '';
              }
            }/bin/quickshell-visual-lab";
          };
        }
      );

      formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);

      nixosModules.default =
        {
          pkgs,
          lib,
          config,
          ...
        }:
        let
          cfg = config.services.quickshell-greeter;
          sessionFile = pkgs.writeText "quickshell-greeter-sessions.json" (builtins.toJSON cfg.sessions);
        in
        {
          options.services.quickshell-greeter = {
            enable = lib.mkEnableOption "Quickshell Greeter";
            package = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.quickshell;
              description = "The wrapped quickshell package.";
            };
            configPackage = lib.mkOption {
              type = lib.types.package;
              default = self.packages.${pkgs.stdenv.hostPlatform.system}.config;
              description = "The package containing greeter.qml and assets.";
            };
            sessions = lib.mkOption {
              type = lib.types.listOf (
                lib.types.submodule {
                  options = {
                    id = lib.mkOption { type = lib.types.str; };
                    name = lib.mkOption { type = lib.types.str; };
                    command = lib.mkOption { type = lib.types.listOf lib.types.str; };
                  };
                }
              );
              default = [
                {
                  id = "hyprland";
                  name = "Hyprland";
                  command = [
                    "${pkgs.dbus}/bin/dbus-run-session"
                    "${pkgs.hyprland}/bin/Hyprland"
                  ];
                }
              ];
              description = "Login sessions offered by the Quickshell greeter.";
            };
            localPasswordOnly = lib.mkOption {
              type = lib.types.bool;
              default = true;
              description = "Authenticate greetd sessions with the local Unix password module, avoiding network authentication delays.";
            };
          };

          config = lib.mkIf cfg.enable {
            assertions = [
              {
                assertion = cfg.sessions != [ ];
                message = "Quickshell greeter needs at least one login session.";
              }
              {
                assertion =
                  lib.length (lib.unique (map (session: session.id) cfg.sessions)) == lib.length cfg.sessions;
                message = "Quickshell greeter session IDs must be unique.";
              }
              {
                assertion = lib.all (
                  session:
                  session.id != ""
                  && session.name != ""
                  && session.command != [ ]
                  && lib.all (part: part != "") session.command
                ) cfg.sessions;
                message = "Quickshell greeter sessions need a name, ID, and nonempty command.";
              }
            ];

            users.users.greeter.extraGroups = [
              "video"
              "input"
              "render"
              "seat"
            ];
            users.users.greeter.home = "/var/lib/quickshell-greeter";
            users.users.greeter.createHome = true;
            services.seatd.enable = true;

            services.greetd = {
              enable = true;
              settings = {
                terminal.vt = 1;
                default_session = {
                  command = "${pkgs.coreutils}/bin/env QS_GREETER_SESSION_FILE=${sessionFile} ${pkgs.dbus}/bin/dbus-run-session ${pkgs.labwc}/bin/labwc -S \"${cfg.package}/bin/quickshell --path ${cfg.configPackage}/greeter.qml\"";
                  user = "greeter";
                };
              };
            };

            environment.systemPackages = [
              pkgs.labwc
              cfg.package
            ];
            environment.variables.WLR_NO_HARDWARE_CURSORS = "1";

            systemd.services.greetd.serviceConfig = {
              Environment = "QS_GREETER_SESSION_FILE=${sessionFile}";
              Type = "idle";
              StandardInput = "null";
              StandardOutput = "journal";
              StandardError = "journal";
              TTYReset = true;
              TTYVHangup = true;
              TTYVTDisallocate = true;
            };

            services.gnome.gnome-keyring.enable = true;
            security.pam.services.login.enableGnomeKeyring = true;
            security.pam.services.greetd.enableGnomeKeyring = true;
            security.pam.services.greetd.rules.auth = lib.mkIf cfg.localPasswordOnly (
              lib.mkForce {
                unix = {
                  order = 100;
                  control = "required";
                  modulePath = config.security.pam.pam_unixModulePath;
                };
              }
            );
          };
        };

      devShells = forAllSystems (
        system:
        let
          pkgs = import nixpkgs { inherit system; };
          kirigami = pkgs.kdePackages.kirigami.unwrapped;
          qtMultimedia = pkgs.kdePackages.qtmultimedia;
        in
        {
          default = pkgs.mkShell {
            nativeBuildInputs = [
              quickshell.packages.${pkgs.stdenv.hostPlatform.system}.default
              pkgs.libcava
              pkgs.quickshell
              pkgs.upower
              pkgs.libnotify
              pkgs.wf-recorder
              pkgs.pulseaudio
              qtMultimedia
              pkgs.ffmpeg-full
              kirigami
              pkgs.kdePackages.sonnet
              pkgs.kdePackages.qtimageformats
              pkgs.kdePackages.kimageformats
              pkgs.libva-utils
              pkgs.clang-tools
              pkgs.nixfmt
            ];

            shellHook = ''
              export QML2_IMPORT_PATH="${pkgs.qt6.qtdeclarative}/lib/qt-6/qml:${qtMultimedia}/lib/qt-6/qml:${kirigami}/lib/qt-6/qml''${QML2_IMPORT_PATH:+:$QML2_IMPORT_PATH}"
            '';
          };
        }
      );
    };
}
