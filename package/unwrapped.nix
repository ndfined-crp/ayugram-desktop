{
  lib,
  stdenv,
  fetchFromGitHub,
  pkg-config,
  cmake,
  ninja,
  python3,
  qtsvg,
  qtwayland,
  kcoreaddons,
  lz4,
  xxhash,
  ffmpeg,
  protobuf,
  openal-soft,
  minizip-ng-compat,
  range-v3,
  tl-expected,
  tlottie,
  hunspell,
  gobject-introspection,
  rnnoise,
  microsoft-gsl,
  boost,
  pango,
  qtbase,
  tdlib,
  tg_owt,
  swiftPackages,
  ada,
  cmark-gfm,
  libfido2,
  apple-sdk_15,
  libicns,
  libavif,
  libheif,
  libjxl,
  qtshadertools,
  isDebug ? false,
}: let
  isLinux = stdenv.hostPlatform.isLinux;
  isDarwin = stdenv.hostPlatform.isDarwin;
in
  stdenv.mkDerivation (finalAttrs: {
    pname = "ayugram-desktop-unwrapped";
    version = "7.2.9";
    src = fetchFromGitHub {
      owner = "AyuGram";
      repo = "AyuGramDesktop";
      rev = "v${finalAttrs.version}";

      fetchSubmodules = true;
      hash = "sha256-JlZWJ+fWdJqgDMpPFLfkfFp/O65eQaA8GQD6ZY/SI/k=";
    };

    nativeBuildInputs =
      [
        pkg-config
        cmake
        ninja
        python3
        qtshadertools
      ]
      ++ lib.optionals isLinux [gobject-introspection]
      ++ lib.optionals isDarwin [swiftPackages.swift];

    buildInputs =
      [
        qtbase
        qtsvg
        lz4
        xxhash
        ffmpeg
        openal-soft
        minizip-ng-compat
        range-v3
        tl-expected
        rnnoise
        tg_owt
        microsoft-gsl
        boost
        ada
        cmark-gfm
        libfido2
        tlottie
        (tdlib.override {tde2eOnly = true;})
      ]
      ++ lib.optionals isLinux [
        protobuf
        qtwayland
        kcoreaddons
        hunspell
        pango
      ]
      ++ lib.optionals isDarwin [
        apple-sdk_15
        libicns
        libavif
        libheif
        libjxl
        swiftPackages.stdlib
      ];

    dontWrapQtApps = true;

    env.NIX_LDFLAGS = lib.optionalString isDarwin "-L${swiftPackages.stdlib}/lib/swift/macosx -lswiftCore";

    cmakeFlags =
      [
        (lib.cmakeBool "DESKTOP_APP_DISABLE_AUTOUPDATE" true)
        (lib.cmakeFeature "TDESKTOP_API_ID" "611335")
        (lib.cmakeFeature "TDESKTOP_API_HASH" "d524b414d21f4d37f08684c1df41ac9c")
        (lib.cmakeFeature "CMAKE_BUILD_TYPE" (
          if isDebug
          then "Debug"
          else "Release"
        ))
      ]
      ++ lib.optionals isDarwin [
        (lib.cmakeFeature "CMAKE_Swift_COMPILER_TARGET" stdenv.hostPlatform.swift.triple)
      ];

    installPhase = lib.optionalString isDarwin ''
      runHook preInstall

      mkdir -p $out/Applications
      cp -r ${finalAttrs.meta.mainProgram}.app $out/Applications
      ln -sr $out/{Applications/${finalAttrs.meta.mainProgram}.app/Contents/MacOS,bin}

      runHook postInstall
    '';

    meta = with lib; {
      mainProgram = "AyuGram";
      maintainers = with maintainers; [fractal-l s0me1newithhand7s];
      platforms = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      description = "Desktop Telegram client with good customization and Ghost mode.";
      license = licenses.gpl3Only;
      homepage = "https://ayugram.one";
      downloadPage = "https://github.com/Ayugram/AyuGramDesktop/releases/tag/v${version}";
      changelog = "https://github.com/Ayugram/AyuGramDesktop/releases/tag/v${version}";
      longDescription = ''
        AyuGram is a fork of Telegram Desktop with a focus on
        customization. It includes features like a customizable
        interface, Ghost mode, and more.
      '';
    };
  })
