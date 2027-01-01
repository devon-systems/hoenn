{
  stdenvNoCC,
  fetchurl,
  lib,
}: let
  version = "1.9.2";
in
  stdenvNoCC.mkDerivation {
    pname = "splash";
    inherit version;

    src = fetchurl {
      url = "https://github.com/incoai/splash/releases/download/${version}/splash-${version}-arm64-macos26.tar.gz";
      hash = "sha256-H9lvXk1bITk1VE9+Qq7+Mr0kvlfAzBp4ApJjjlMrQZw=";
    };

    dontBuild = true;
    # Preserve upstream Mach-O rpaths; llguidance's header has no room for rewriting.
    dontFixup = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/libexec/splash" "$out/bin" \
        "$out/share/zsh/site-functions" \
        "$out/share/bash-completion/completions" \
        "$out/share/fish/vendor_completions.d"

      cp -a . "$out/libexec/splash"

      cat > "$out/bin/splash" <<EOF
      #!/bin/sh
      exec "$out/libexec/splash/python/bin/python3" -s -u "$out/libexec/splash/install/launcher.py" "\$@"
      EOF
      chmod 0755 "$out/bin/splash"

      ln -s "$out/libexec/splash/install/completions/_splash" \
        "$out/share/zsh/site-functions/_splash"
      ln -s "$out/libexec/splash/install/completions/splash.bash" \
        "$out/share/bash-completion/completions/splash"
      ln -s "$out/libexec/splash/install/completions/splash.fish" \
        "$out/share/fish/vendor_completions.d/splash.fish"
      runHook postInstall
    '';

    meta = {
      description = "Local LLM inference engine for Apple Silicon with DFlash2 speculative decoding";
      homepage = "https://github.com/incoai/splash";
      license = lib.licenses.asl20;
      platforms = ["aarch64-darwin"];
      mainProgram = "splash";
    };
  }
