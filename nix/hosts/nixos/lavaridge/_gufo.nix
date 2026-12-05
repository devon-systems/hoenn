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
  writeTextFile,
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
  }:
    writeTextFile {
      name = "gufo-lemond-shim";
      executable = true;
      destination = "/bin/llama-server";
      text = ''
        #!${python3}/bin/python3
        import argparse
        import json
        import os
        import sys

        GUFO = ${builtins.toJSON "${gufo}/bin/gufo"}
        SERVED_MODEL_NAMES = json.loads(${builtins.toJSON (builtins.toJSON servedModelNames)})
        EXTRA_ARGS = json.loads(${builtins.toJSON (builtins.toJSON extraArgs)})


        def main():
            p = argparse.ArgumentParser(allow_abbrev=False)
            p.add_argument("-m", "--model", required=True)
            p.add_argument("--mmproj")
            p.add_argument("-c", "--ctx-size", type=int)
            p.add_argument("--host", default="127.0.0.1")
            p.add_argument("-p", "--port", required=True)
            args, _unknown = p.parse_known_args()

            cmd = [
                GUFO,
                "serve",
                "llm",
                "-m",
                args.model,
                "-i",
                args.host,
                "-p",
                str(args.port),
            ]
            if args.mmproj:
                cmd += ["--mmproj", args.mmproj]
            if args.ctx_size and args.ctx_size > 0:
                cmd += ["-c", str(args.ctx_size)]
            names = list(SERVED_MODEL_NAMES)
            basename = os.path.basename(args.model)
            if basename and basename not in names:
                names.append(basename)
            for name in names:
                cmd += ["--served-model-name", name]
            cmd += EXTRA_ARGS

            env = {k: v for k, v in os.environ.items() if k != "LD_LIBRARY_PATH"}
            os.execve(GUFO, cmd, env)


        main()
      '';
    };
in {
  inherit gufo mkLemondShim;
}
