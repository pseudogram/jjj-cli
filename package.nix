{
  lib,
  stdenvNoCC,
  bash,
  coreutils,
  findutils,
  gnugrep,
  gnused,
  gawk,
  less,
  jujutsu,
  gh,
  gitMinimal,
}:
let
  # Appended to PATH, so host tools win and Nix only fills gaps.
  runtimePath = lib.makeBinPath [
    jujutsu
    gh
    gitMinimal
    less
    coreutils
    findutils
    gnugrep
    gnused
    gawk
  ];
in
stdenvNoCC.mkDerivation {
  pname = "jjj";
  version = "0-unstable-2026-11-30";

  src = lib.fileset.toSource {
    root = ./.;
    fileset = lib.fileset.unions [
      ./bin
      ./libexec
      ./completions
    ];
  };

  # Shebangs are patched to this bash: the scripts need bash >= 4 (mapfile) and
  # must run under launchd and hooks, where PATH has only macOS's bash 3.2.
  buildInputs = [ bash ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 -t $out/bin bin/jjj
    install -Dm755 -t $out/libexec libexec/*
    install -Dm644 -t $out/share/zsh/site-functions completions/_jjj
    for f in $out/bin/jjj $out/libexec/*; do
      sed -i '1a PATH="''${PATH:+$PATH:}${runtimePath}"' "$f"
    done
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    for f in $out/bin/jjj $out/libexec/*; do
      ${lib.getExe bash} -n "$f"
    done
    $out/bin/jjj help | grep -c "workspace add" >/dev/null
    $out/bin/jjj commands | grep -xc "workspace add" >/dev/null
    { $out/bin/jjj clone 2>&1 || true; } | grep -c Usage >/dev/null
    $out/bin/jjj recover --help | grep -c "jjj recover" >/dev/null
    runHook postInstallCheck
  '';

  meta = {
    description = "Workflow commands on top of jj (Jujutsu)";
    mainProgram = "jjj";
    platforms = lib.platforms.unix;
  };
}
