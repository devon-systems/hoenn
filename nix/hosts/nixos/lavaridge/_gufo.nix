{
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  addDriverRunpath,
  icu76,
  libopus,
  libwebp,
  util-linux,
  rocmPackages,
  python3,
  replaceVars,
  runCommand,
}: let
  version = "0.40.0";

  gufo = stdenv.mkDerivation {
    pname = "gufo";
    inherit version;

    src = fetchurl {
      url = "https://github.com/gufo-org/gufo/releases/download/v${version}/gufo_${version}-1_amd64.deb";
      hash = "sha256-Lxko6KH6dW0C7RgAsgZAdcR8N6EEZCmF3v1jXkvNVkE=";
    };

    nativeBuildInputs = [
      dpkg
      autoPatchelfHook
      addDriverRunpath
    ];

    buildInputs = [
      stdenv.cc.cc.lib
      icu76
      libopus
      libwebp
      util-linux.lib
      rocmPackages.clr
      rocmPackages.hipblas
      rocmPackages.rocblas
      rocmPackages.hipblaslt
    ];

    appendRunpaths = [
      "${placeholder "out"}/lib/gufo"
      "${placeholder "out"}/lib/gufo/xrt/lib"
    ];

    unpackPhase = ''
      runHook preUnpack
      dpkg-deb -x "$src" source
      runHook postUnpack
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/bin" "$out/lib" "$out/share"
      cp -a source/usr/bin/gufo "$out/bin/gufo"
      ln -s gufo "$out/bin/gufo-server"
      cp -a source/usr/lib/gufo "$out/lib/gufo"
      rm -rf "$out/lib/gufo/sdk"
      cp -a source/usr/share/gufo "$out/share/gufo"
      cp -a source/usr/share/licenses "$out/share/licenses"
      runHook postInstall
    '';

    preFixup = ''
      addAutoPatchelfSearchPath "$out/lib/gufo"
      addAutoPatchelfSearchPath "$out/lib/gufo/xrt/lib"
    '';

    postFixup = ''
      addDriverRunpath "$out/bin/gufo"
    '';

    meta = {
      description = "Gufo GPU/NPU LLM inference engine for AMD ROCm";
      homepage = "https://github.com/gufo-org/gufo";
      platforms = ["x86_64-linux"];
      mainProgram = "gufo";
    };
  };

  # Translates lemond's llama-server CLI flags into `gufo serve llm` and execs
  # gufo directly so lemond supervises its PID with no proxy in the data path.
  mkLemondShim = {
    servedModelNames ? [],
    extraArgs ? ["-j" "1" "--speculative" "mtp"],
  }: let
    shimScript = replaceVars ./_gufo-lemond-shim.py {
      inherit python3;
      gufo = "${gufo}/bin/gufo";
      servedModelNames = builtins.toJSON servedModelNames;
      extraArgs = builtins.toJSON extraArgs;
    };
  in
    runCommand "gufo-lemond-shim" {} ''
      mkdir -p "$out/bin"
      cp ${shimScript} "$out/bin/llama-server"
      chmod +x "$out/bin/llama-server"
    '';
in {
  inherit gufo mkLemondShim;
}
