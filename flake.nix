{
  description = "Some shell scripts";
  inputs.nixpkgs.url = "https://channels.nixos.org/nixpkgs-unstable/nixexprs.tar.zst";
  outputs = {
    self,
    nixpkgs,
  }: let
    system = "x86_64-linux";
    scripts = [
      "diff-wrapper.bash"
      "file+"
      "git/git-credential-pass"
      "git/git-imgdiff"
      "git/git-is-clean"
      "git/git-is-dirty"
      "git/git-multi-rebase"
      "git/git-retry-rebase"
      "git/git-tag-stats"
      "git/git-wc-statistics"
      "linux/bluetooth-headset.sh"
      "term"
    ];
    pkgs = import nixpkgs {
      inherit system;
      config.allowUnfreePredicate = pkg:
        builtins.elem (nixpkgs.lib.getName pkg) [
          "android-sdk-platform-tools"
          "platform-tools"
        ];
    };
    inherit (pkgs.lib.meta) getExe;
    concat = pkgs.lib.strings.concatMapStrings (s: " ${self}/${s}");
    build = name: buildInputs: command:
      pkgs.runCommandLocal name {inherit buildInputs;} ''
        ${command}
        patchShebangs "$out/bin"
      '';
    # TODO check out resholve
    qb-curl = build "qb-curl.sh" [] ''
      install -D -t "$out/bin" ${self}/qb-curl.sh
      substituteInPlace "$out/bin/qb-curl.sh" \
        --replace-fail sqlite3 ${getExe pkgs.sqlite}
    '';
    ticket = build "ticket" [pkgs.python3 pkgs.ty] ''
      ty check ${self}/ticket.py
      python3 -m doctest ${self}/ticket.py
      install -D ${self}/ticket.py "$out/bin/ticket"
      substituteInPlace "$out/bin/ticket" \
        --replace-fail '"adbsync"' '"${pkgs.better-adb-sync}/bin/adbsync"' \
        --replace-fail '"ebook-convert"' '"${pkgs.calibre}/bin/ebook-convert"' \
        --replace-fail '"kitinerary-extractor"' '"${pkgs.kdePackages.kitinerary}/libexec/kf6/kitinerary-extractor"' \
        --replace-fail '"pdfcrop"' '"${pkgs.texlivePackages.pdfcrop}/bin/pdfcrop"' \
        --replace-fail '"pdftohtml"' '"${pkgs.poppler-utils}/bin/pdftohtml"' \
        --replace-fail '"pdftotext"' '"${pkgs.poppler-utils}/bin/pdftotext"'
    '';
    # it seems that youtube-dl in nixpkgs is not updated, use a replacement
    tmux-youtube-dl = build "tmux-youtube-dl" [] ''
      install -D -t "$out/bin" ${self}/tmux-youtube-dl.sh
      substituteInPlace "$out/bin/tmux-youtube-dl.sh" \
        --replace-fail "command youtube-dl" ${getExe pkgs.yt-dlp}
    '';

    simple-scripts = build "simple-scripts" [pkgs.zsh] ''
      install -D -t "$out/bin" ${concat scripts}
    '';

    auto-xrandr = pkgs.runCommandLocal "auto-xrandr" {
      buildInputs = [ pkgs.patsh pkgs.xrandr ];
    } ''
      install -D ${linux/auto-xrandr} $out/bin/auto-xrandr
      patsh --force $out/bin/auto-xrandr
      patchShebangs $out/bin
    '';

    all = {inherit auto-xrandr qb-curl simple-scripts ticket tmux-youtube-dl;};
  in {
    packages.${system} = {
      default = pkgs.buildEnv {
        name = "luccs-scripts";
        paths = builtins.attrValues all;
      };
    } // all;
    checks.${system} = all;
  };
}
