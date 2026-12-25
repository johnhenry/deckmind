{
  lib,
  rustPlatform,
  fetchNpmDeps,
  npmHooks,
  nodejs,
  cargo-tauri,
  cmake,
  pkg-config,
  wrapGAppsHook3,
  writeShellScript,
  alsa-lib,
  gamescope,
  glib-networking,
  openssl,
  webkitgtk_4_1,
}:

let
  # A whole-screen session: gamescope drives the display and shows only DeckMind.
  # On NixOS the gamescope on PATH may be the module's wrapper, so it comes first.
  session = writeShellScript "deckmind-session" ''
    PATH=$PATH:${lib.makeBinPath [ gamescope ]}
    exec gamescope --fullscreen ''${DECKMIND_GAMESCOPE_ARGS:-} -- @out@/bin/deckmind "$@"
  '';
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "deckmind";
  version = (lib.importJSON ../package.json).version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../index.html
      ../package.json
      ../package-lock.json
      ../src
      ../src-tauri
      ../tsconfig.json
      ../tsconfig.node.json
      ../vite.config.ts
    ];
  };

  cargoRoot = "src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;
  cargoLock.lockFile = ../src-tauri/Cargo.lock;

  npmDeps = fetchNpmDeps {
    inherit (finalAttrs) src;
    name = "deckmind-npm-deps";
    hash = "sha256-Hjy8IEPprjth+z7GDSuSs0TwL9yaz1jBzhTzsWyszVg=";
  };

  nativeBuildInputs = [
    cargo-tauri.hook
    cmake # whisper.cpp
    nodejs
    npmHooks.npmConfigHook
    pkg-config
    rustPlatform.bindgenHook
    wrapGAppsHook3
  ];
  # cmake is for a crate's build script; there is no CMake project here.
  dontUseCmakeConfigure = true;

  buildInputs = [
    alsa-lib
    glib-networking
    openssl
    webkitgtk_4_1
  ];

  postInstall = ''
    install -Dm755 ${session} $out/bin/deckmind-session
    substituteInPlace $out/bin/deckmind-session --subst-var out
    install -Dm644 ${../nix/deckmind-session.desktop} $out/share/wayland-sessions/deckmind.desktop
    substituteInPlace $out/share/wayland-sessions/deckmind.desktop --subst-var out
  '';

  # What services.displayManager.sessionPackages looks for.
  passthru.providedSessions = [ "deckmind" ];

  meta = {
    description = "Handheld AI operations terminal for the Steam Deck and other PCs";
    homepage = "https://github.com/johnhenry/deckmind";
    platforms = lib.platforms.linux;
    mainProgram = "deckmind";
  };
})
