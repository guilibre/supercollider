{
  description = "SuperCollider (local build)";

  # Include git submodules (external_libraries/*, editors/*) in the flake source.
  inputs.self.submodules = true;

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/5d67bbb77f884d1241d78cc7037efa20762c5294";

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});
    in
    {
      packages = forAllSystems (pkgs: rec {
        supercollider = pkgs.callPackage (
          {
            lib,
            stdenv,
            cmake,
            ninja,
            pkg-config,
            qt6,
            runtimeShell,
            libjack2,
            libsndfile,
            fftw,
            fftwFloat,
            libxt,
            avahi,
            udev,
            boost,
            alsa-lib,
            icu,
            readline,
            ncurses,
          }:
          stdenv.mkDerivation {
            pname = "supercollider";
            version = "3.15.0-dev-${self.shortRev or self.dirtyShortRev or "unknown"}";

            # Everything tracked by git, minus local build directories.
            src = lib.cleanSourceWith {
              src = self;
              filter = path: type: !(lib.hasPrefix "build" (baseNameOf path) && type == "directory");
            };

            postPatch = ''
              substituteInPlace common/sc_popen.cpp --replace-fail '"/bin/sh"' '"${runtimeShell}"'
            '';

            strictDeps = true;

            nativeBuildInputs = [
              cmake
              ninja
              pkg-config
              qt6.wrapQtAppsHook
              qt6.qttools
            ];

            buildInputs = [
              libjack2
              libsndfile
              fftw
              fftwFloat
              libxt
              avahi
              udev
              boost
              alsa-lib
              icu
              readline
              ncurses
              qt6.qtbase
              qt6.qtsvg
              qt6.qtwayland
              qt6.qtwebengine
              qt6.qtwebsockets
              qt6.qtwebchannel
              qt6.qtpositioning
            ];

            hardeningDisable = [ "stackprotector" ];

            cmakeFlags = [
              (lib.cmakeBool "SYSTEM_BOOST" true)
              (lib.cmakeBool "ENABLE_TESTSUITE" false)
              (lib.cmakeBool "USE_CCACHE" false)
              (lib.cmakeBool "SC_EL" false)
            ];

            meta = {
              description = "Programming language for real time audio synthesis";
              homepage = "https://supercollider.github.io";
              license = lib.licenses.gpl3Plus;
              platforms = lib.platforms.linux;
              mainProgram = "sclang";
            };
          }
        ) { };
        default = supercollider;
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          inputsFrom = [ self.packages.${pkgs.stdenv.hostPlatform.system}.supercollider ];
          packages = [ pkgs.git ];
        };
      });
    };
}
