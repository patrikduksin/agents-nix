{
  lib,
  stdenv,
  fetchurl,
  makeWrapper,
}:
let
  sources = lib.importJSON ./sources.json;
  platform =
    sources.platforms.${stdenv.hostPlatform.system}
      or (throw "antigravity-cli: no release binary for ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "antigravity-cli";
  inherit (sources) version;

  # The URL carries a build id after the version, so sources.json pins it whole.
  src = fetchurl {
    inherit (platform) url hash;
  };

  # The archive contains a single binary, `antigravity`.
  sourceRoot = ".";
  nativeBuildInputs = [ makeWrapper ];
  dontStrip = true;
  dontPatchELF = true;

  # Nix owns updates: the CLI otherwise replaces itself in the background.
  installPhase = ''
    runHook preInstall
    install -Dm755 antigravity $out/libexec/agy
    ${lib.optionalString stdenv.hostPlatform.isLinux ''
      patchelf --set-interpreter "$(cat $NIX_CC/nix-support/dynamic-linker)" $out/libexec/agy
    ''}
    makeWrapper $out/libexec/agy $out/bin/agy \
      --argv0 agy \
      --set AGY_CLI_DISABLE_AUTO_UPDATE 1
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME=$TMPDIR $out/bin/agy --version
    runHook postInstallCheck
  '';

  meta = {
    description = "Antigravity CLI (agy), Google's terminal coding agent (official release build)";
    homepage = "https://antigravity.google";
    changelog = "https://antigravity.google/changelog";
    license = lib.licenses.unfree;
    mainProgram = "agy";
    platforms = builtins.attrNames sources.platforms;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
