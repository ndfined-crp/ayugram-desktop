{
  callPackage,
  lib,
  stdenv,
  pname ? "ayugram-desktop",
  isDebug ? false,
  tg_owt,
  unwrapped ? callPackage ./unwrapped.nix {inherit stdenv isDebug tg_owt;},
  qtbase,
  qtimageformats,
  qtsvg,
  qtwayland,
  kimageformats,
  wrapGAppsHook3,
  wrapQtAppsHook,
  glib-networking,
  geoclue2,
  webkitgtk_4_1,
  withWebkit ? true,
}: let
  isLinux = stdenv.hostPlatform.isLinux;
  isDarwin = stdenv.hostPlatform.isDarwin;
in
  stdenv.mkDerivation (finalAttrs: {
    inherit pname;
    inherit (finalAttrs.unwrapped) version meta passthru;
    inherit unwrapped;

    nativeBuildInputs =
      [wrapQtAppsHook]
      ++ lib.optionals withWebkit [wrapGAppsHook3];
    buildInputs =
      [
        qtbase
        qtimageformats
        qtsvg
      ]
      ++ lib.optionals isLinux [
        kimageformats
        qtwayland
      ]
      ++ lib.optionals withWebkit [glib-networking];

    qtWrapperArgs = lib.optionals (isLinux && withWebkit) [
      "--prefix"
      "LD_LIBRARY_PATH"
      ":"
      (lib.makeLibraryPath [
        geoclue2
        webkitgtk_4_1
      ])
    ];

    installPhase = ''
      runHook preInstall
      cp -r "$unwrapped" "$out"
      runHook postInstall
    '';

    dontUnpack = true;
    dontWrapGApps = true;
    dontWrapQtApps = isDarwin;

    preFixup = lib.optionalString (isLinux && withWebkit) ''
      qtWrapperArgs+=("''${gappsWrapperArgs[@]}")
    '';
    postFixup =
      lib.optionalString isDarwin ''
        wrapQtApp "$out/Applications/${finalAttrs.meta.mainProgram}.app/Contents/MacOS/${finalAttrs.meta.mainProgram}"
      ''
      + lib.optionalString isLinux ''
        wrapQtApp "$out/bin/${finalAttrs.meta.mainProgram}"
        substituteInPlace $out/share/dbus-1/services/* \
          --replace-fail "$unwrapped" "$out"
      '';
  })
