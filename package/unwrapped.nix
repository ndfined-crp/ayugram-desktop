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
  ffmpeg_6,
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
  ada,
  cmark-gfm,
  pango,
  qtbase,
  tdlib,
  tg_owt,
  rustPlatform,
  cargo,
  rustc,
  swift,
  darwin,
  libpulseaudio,
  tinyasr,
  tinylid,
  tmath,
  tmarkdown,
  wallet-engine,
  apple-sdk_15,
  libicns,
  libavif,
  libheif,
  libjxl,
  qtshadertools,
  isDebug ? false,
}:
let
  isLinux = stdenv.hostPlatform.isLinux;
  isDarwin = stdenv.hostPlatform.isDarwin;

  # AyuGram 7.6.0 needs the tinyasr C API v8 (tinyasr_set_para, 6-argument
  # tinyasr_session_new), while nixpkgs still packages API v6.
  tinyasrV8 = tinyasr.overrideAttrs (previousAttrs: {
    version = "0-unstable-2026-12-17";
    src = fetchFromGitHub {
      owner = "dkaraush";
      repo = "tinyasr";
      rev = "fcb04d3b46fde69a6f73461a75567f94d613f0f9";
      hash = "sha256-hdVixkPwWCLQuJZVRfyW9EDwgVAcxtDz7oiiwrKzIko=";
    };
  });
in
stdenv.mkDerivation (
  finalAttrs:
  {
    pname = "ayugram-desktop-unwrapped";
    version = "7.6.0";
    src = fetchFromGitHub {
      owner = "AyuGram";
      repo = "AyuGramDesktop";
      rev = "v${finalAttrs.version}";

      fetchSubmodules = true;
      hash = "sha256-9KO7ZuiBks1tSuDL1pIH5qEkr5jIF5kxcvt4yTGudGo=";
    };

    cargoRoot = "Telegram/ThirdParty/twidget/rust";

    cargoDeps = rustPlatform.fetchCargoVendor {
      inherit (finalAttrs)
        pname
        version
        src
        cargoRoot
        ;
      hash = "sha256-LTUfEx0W4Zse7n8Yuvo6M8xz1qaw138JEifl5MsBbfI=";
    };

    patches = lib.optionals isDarwin [
      ./telegram-desktop-macos-widget-helper.patch
    ];

    nativeBuildInputs = [
      pkg-config
      cmake
      ninja
      python3
    ]
    ++ lib.optionals isLinux [ gobject-introspection ]
    ++ [
      cargo
      rustc
      rustPlatform.cargoSetupHook
    ]
    ++ lib.optionals isDarwin [
      swift
      darwin.sigtool
    ];

    buildInputs = [
      qtbase
      qtsvg
      lz4
      xxhash
    ]
    ++ lib.optionals isLinux [ ffmpeg_6 ]
    ++ lib.optionals isDarwin [ ffmpeg ]
    ++ [
      openal-soft
      minizip-ng-compat
      range-v3
      tl-expected
      tlottie
      rnnoise
      tg_owt
      # clang 23 on Darwin rejects microsoft-gsl's own tests with -Werror
      # (-Wlifetime-safety-intra-tu-* suggestions).
      (
        if isDarwin then
          microsoft-gsl.overrideAttrs (_: {
            doCheck = false;
          })
        else
          microsoft-gsl
      )
      boost
      ada
    ]
    ++ lib.optionals isLinux [ pango ]
    ++ [
      (tdlib.override { tde2eOnly = true; })
    ]
    ++ lib.optionals isLinux [
      protobuf
      qtwayland
      kcoreaddons
      hunspell
    ]
    ++ [
      qtshadertools
      cmark-gfm
    ]
    ++ lib.optionals isLinux [ libpulseaudio ]
    ++ [
      tinyasrV8
      tinylid
      tmath
      tmarkdown
      wallet-engine
    ]
    ++ lib.optionals isDarwin [
      apple-sdk_15
      libicns
      libavif
      libheif
      libjxl
    ];

    dontWrapQtApps = true;

    cmakeFlags = [
      (lib.cmakeBool "DESKTOP_APP_DISABLE_AUTOUPDATE" true)
      (lib.cmakeFeature "TDESKTOP_API_ID" "611335")
      (lib.cmakeFeature "TDESKTOP_API_HASH" "d524b414d21f4d37f08684c1df41ac9c")
      (lib.cmakeFeature "CMAKE_BUILD_TYPE" (if isDebug then "Debug" else "Release"))
    ]
    ++ lib.optionals isDarwin [
      (lib.cmakeFeature "CMAKE_Swift_COMPILER_TARGET" stdenv.hostPlatform.swift.triple)
    ];

    meta = with lib; {
      mainProgram = "AyuGram";
      maintainers = with maintainers; [
        fractal-l
        s0me1newithhand7s
      ];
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
  }
  // lib.optionalAttrs isDarwin {
    postPatch = ''
      substituteInPlace Telegram/cmake/telegram_apple_swift_runtime.cmake \
        --replace-warn 'COMMAND "''${swift_bin_dir}/swift-stdlib-tool"' 'COMMAND true' \
        --replace-warn 'COMMAND xcrun swift-stdlib-tool'                'COMMAND true'
    '';

    installPhase = ''
      runHook preInstall

      mkdir -p $out/Applications
      cp -r AyuGram.app $out/Applications
      ln -sr $out/{Applications/AyuGram.app/Contents/MacOS,bin}

      runHook postInstall
    '';

    stripExclude = [
      "TelegramWidgetHelper"
    ];
  }
)
