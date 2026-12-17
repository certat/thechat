{
  lib,
  stdenvNoCC,
  mattermost,
  jq,
  librsvg,

  rebrand ? true,
  brandName ? "TheChat",
  # Must contain exactly one viewBox, one <g transform> and one <path d>; see rebrand-webapp.sh.
  brandMark ? ./thechat-mark.svg,
  # Bitmaps only: PNGs cannot inherit the theme's currentColor.
  brandColor ? "#0b7285",

  # Directory of *.html files replacing upstream server templates of the same name.
  templates ? null,

  removeUserLimit ? true,
  removeFreeBadge ? true,
}:

let
  base = mattermost.override { inherit removeUserLimit removeFreeBadge; };

  # Same name as upstream src: the webapp derivation uses sourceRoot = "${src.name}/webapp".
  rebrandedSrc = stdenvNoCC.mkDerivation {
    name = base.src.name;
    src = base.src;

    nativeBuildInputs = [
      jq
      librsvg
    ];

    dontConfigure = true;

    buildPhase = ''
      runHook preBuild

      bash ${./rebrand-server.sh} ${lib.escapeShellArg brandName}

      pushd webapp > /dev/null
      bash ${./rebrand-webapp.sh} \
        ${lib.escapeShellArg brandName} \
        ${brandMark} \
        ${lib.escapeShellArg brandColor} \
        ${./brand-wordmark.tsx} \
        ${./brand-mark.tsx}
      popd > /dev/null

      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp -a . "$out"
      runHook postInstall
    '';

    doCheck = true;
    checkPhase = ''
      runHook preCheck

      grep -q 'Mattermost, Inc\.' webapp/channels/src/i18n/en.json
      grep -q 'Mattermost, Inc\.' server/i18n/en.json
      grep -q 'Mattermost Inc\.' \
        webapp/channels/src/components/header_footer_route/footer.tsx

      runHook postCheck
    '';

    meta = {
      description = "Mattermost source rebranded as ${brandName}";
      inherit (base.meta) license;
    };
  };

  noticeFile = builtins.toFile "NOTICE.thechat.txt" ''
    ${brandName} is a derivative work of Mattermost software <https://mattermost.com>.
    Mattermost is a trademark of Mattermost, Inc. ${brandName} is not
    affiliated with, endorsed by, or sponsored by Mattermost, Inc.
    See LICENSE.txt and NOTICE.txt alongside this file.

    The ${brandName} mark is adapted from "Comments alt font awesome.svg" by
    Dave Gandy (Font Awesome), https://commons.wikimedia.org/wiki/File:Comments_alt_font_awesome.svg,
    licensed CC BY-SA 3.0 (https://creativecommons.org/licenses/by-sa/3.0/).
    Adaptations (recentred viewBox, recolouring, padding) are shared under the same licence.
  '';

  server = base.server.overrideAttrs (old: {
    pname = "thechat";
    src = rebrandedSrc;

    postInstall =
      (old.postInstall or "")
      + ''
        install -Dm444 ${rebrandedSrc}/NOTICE.txt $out/share/doc/thechat/NOTICE.txt
        install -Dm444 ${rebrandedSrc}/LICENSE.txt $out/share/doc/thechat/LICENSE.txt
        install -Dm444 ${noticeFile} $out/share/doc/thechat/NOTICE.thechat.txt
      ''
      + lib.optionalString (templates != null) ''

        for f in ${templates}/*.html; do
          test -e "$out/templates/''${f##*/}" || { echo "no upstream template ''${f##*/}" >&2; exit 1; }
          install -m444 "$f" "$out/templates/"
        done
      ''
      + ''

        # Real binaries keep upstream names: services.mattermost runs $package/bin/mattermost.
        ln -s mattermost $out/bin/thechat
        ln -s mmctl $out/bin/thechatctl
      '';

    postInstallCheck = (old.postInstallCheck or "") + ''
      ${lib.getExe jq} -e \
        --arg brand ${lib.escapeShellArg brandName} \
        '.TeamSettings.SiteName == $brand' \
        $out/config/config.json > /dev/null
      test -f $out/share/doc/thechat/NOTICE.txt
      $out/bin/thechat version > /dev/null
    '';
  });

  webapp = base.webapp.overrideAttrs (_: {
    pname = "thechat-webapp";
    src = rebrandedSrc;
  });

in
if !rebrand then
  base
else
  base.overrideAttrs (old: {
    pname = "thechat";
    inherit server webapp;

    passthru = old.passthru // {
      inherit
        brandName
        brandMark
        brandColor
        rebrandedSrc
        templates
        ;

      # Upstream's test attrs point at the unrebranded derivations.
      withTests = throw "thechat: use the flake's checks output, not passthru.withTests";
      withoutTests = throw "thechat: use the flake's checks output, not passthru.withoutTests";
      tests = { };
    };

    meta = old.meta // {
      description = "Self-hosted platform for secure team collaboration";
      longDescription = ''
        ${brandName} is a derivative work of Mattermost software with the
        unlicensed-server seat limit removed and the Mattermost branding
        replaced. It is not affiliated with, endorsed by, or sponsored by
        Mattermost, Inc.
      '';
      # Derivatives must keep the source licence; the brand mark adds CC BY-SA 3.0.
      license = old.meta.license ++ [ lib.licenses.cc-by-sa-30 ];
      mainProgram = "mattermost";
    };
  })
