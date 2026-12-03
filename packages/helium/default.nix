{
  pkgs,
  commandLineArgs ? "",
  ...
}:
let
  inherit (pkgs)
    stdenv
    lib
    fetchurl
    makeDesktopItem
    ;
  inherit (stdenv.hostPlatform) isDarwin isLinux system;
  inherit (lib.lists) optionals;
  inherit (lib.strings) optionalString makeLibraryPath escapeShellArg;

  versions = {
    linux = "0.22.7.1";
    darwin = "0.22.7.1";
  };
  version = if isDarwin then versions.darwin else versions.linux;

  srcs = {
    x86_64-linux = {
      url = "https://github.com/imputnet/helium-linux/releases/download/${versions.linux}/helium-${versions.linux}-x86_64_linux.tar.xz";
      hash = "sha256-eTzO/hwYkCMK3Njaf3styZPrs61gzRdZIc3Fd4IH3M0=";
    };
    aarch64-linux = {
      url = "https://github.com/imputnet/helium-linux/releases/download/${versions.linux}/helium-${versions.linux}-arm64_linux.tar.xz";
      hash = "sha256-BYxize9KlsRrbX3sJZTOg015yk+Wagxh2Ltyc20msMs=";
    };
    x86_64-darwin = {
      url = "https://github.com/imputnet/helium-macos/releases/download/${versions.darwin}/helium_${versions.darwin}_x86_64-macos.dmg";
      hash = "sha256-lQNHZ0g0GzNv6WvongLLyePvwYyz9U0sR7G90sPBYZQ=";
    };
    aarch64-darwin = {
      url = "https://github.com/imputnet/helium-macos/releases/download/${versions.darwin}/helium_${versions.darwin}_arm64-macos.dmg";
      hash = "sha256-pDy7HP1OiicCqQ/O826jcVn47X5FCg+Hcjuu5wHZ+YM=";
    };
  };
in
stdenv.mkDerivation {
  pname = "helium";
  inherit version;

  src = fetchurl (srcs.${system} or (throw "Unsupported system: ${system}"));

  nativeBuildInputs =
    with pkgs;
    [
      makeWrapper
    ]
    ++ optionals isLinux [
      autoPatchelfHook
      copyDesktopItems
    ]
    ++ optionals isDarwin [
      _7zz
    ];

  unpackCmd = optionalString isDarwin ''
    7zz x $src
  '';

  buildInputs =
    with pkgs;
    optionals isLinux [
      alsa-lib
      at-spi2-atk
      at-spi2-core
      atk
      cairo
      cups
      dbus
      expat
      fontconfig
      freetype
      gdk-pixbuf
      glib
      gtk3
      libGL
      libx11
      libxscrnsaver
      libxcomposite
      libxcursor
      libxdamage
      libxext
      libxfixes
      libxi
      libxrandr
      libxrender
      libxtst
      libdrm
      libgbm
      libpulseaudio
      libxcb
      libxkbcommon
      mesa
      nspr
      nss
      pango
      pipewire
      systemd
      vulkan-loader
      wayland
      libxshmfence
      libuuid
      kdePackages.qtbase
    ];

  autoPatchelfIgnoreMissingDeps = optionals isLinux [
    "libQt6Core.so.6"
    "libQt6Gui.so.6"
    "libQt6Widgets.so.6"
    "libQt5Core.so.5"
    "libQt5Gui.so.5"
    "libQt5Widgets.so.5"
  ];

  dontWrapQtApps = isLinux;

  installPhase =
    if isDarwin then
      ''
        runHook preInstall

        mkdir -p $out/Applications/Helium.app
        cp -r . $out/Applications/Helium.app

        mkdir -p $out/bin
        makeWrapper $out/Applications/Helium.app/Contents/MacOS/Helium $out/bin/helium \
          --add-flags "--disable-component-update" \
          --add-flags "--simulate-outdated-no-au='Tue, 31 Dec 2099 23:59:59 GMT'" \
          --add-flags "--check-for-update-interval=0" \
          --add-flags "--disable-background-networking"

        runHook postInstall
      ''
    else
      ''
        runHook preInstall

        mkdir -p $out/bin $out/opt/helium
        cp -r * $out/opt/helium

        # The binary is named 'helium' as of version 0.8.3.1
        makeWrapper $out/opt/helium/helium $out/bin/helium \
          --prefix LD_LIBRARY_PATH : "${
            makeLibraryPath (
              with pkgs;
              [
                libGL
                vulkan-loader
                libvdpau
                libva
                pipewire
                alsa-lib
                libpulseaudio
              ]
            )
          }" \
          --add-flags "\''${NIXOS_OZONE_WL:+\''${WAYLAND_DISPLAY:+--ozone-platform-hint=auto --enable-features=WaylandWindowDecorations --enable-wayland-ime=true}}" \
          --add-flags ${escapeShellArg commandLineArgs}

        # Install icon
        mkdir -p $out/share/icons/hicolor/256x256/apps
        cp $out/opt/helium/product_logo_256.png $out/share/icons/hicolor/256x256/apps/helium.png

        runHook postInstall
      '';

  desktopItems = optionals isLinux [
    (makeDesktopItem {
      name = "helium";
      exec = "helium %U";
      icon = "helium";
      desktopName = "Helium";
      genericName = "Web Browser";
      categories = [
        "Network"
        "WebBrowser"
      ];
      terminal = false;
      mimeTypes = [
        "text/html"
        "text/xml"
        "application/xhtml+xml"
        "x-scheme-handler/http"
        "x-scheme-handler/https"
      ];
    })
  ];

  meta = {
    description = "Private, fast, and honest web browser based on ungoogled-chromium";
    homepage = "https://helium.computer/";
    license = lib.licenses.gpl3Only;
    platforms = lib.attrsets.attrNames srcs;
    mainProgram = "helium";
  };
}
