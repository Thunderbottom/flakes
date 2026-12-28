{ nixos, ... }:
{
  configurations.nixos.zippyrus.module =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      # The same lock screen on every display: date, time and a compact login box
      # around the centre. Sizes are logical pixels.
      lockscreenWidgets =
        lib.concatMapAttrs
          (
            output:
            { width, height }:
            let
              place = offset: {
                inherit output;
                cx = width / 2.0;
                cy = height / 2.0 + offset;
                rotation = 0.0;
                placement_width = width;
                placement_height = height;
              };
              clock =
                offset: format:
                place offset
                // {
                  type = "clock";
                  box_width = 704.0;
                  box_height = 128.0;
                  settings = {
                    inherit format;
                    color = "on_surface";
                    background_opacity = 0.0;
                    background_padding = 8;
                  };
                };
            in
            {
              "lockscreen-date@${output}" = clock (-144) "{:%a %d %b}";
              "lockscreen-time@${output}" = clock (-64) "{:%H:%M}";
              "lockscreen-login-box@${output}" = place 83 // {
                type = "login_box";
                box_width = 400.0;
                box_height = 70.0;
                settings = {
                  layout = "compact";
                  background_opacity = 0.0;
                  background_radius = 12.0;
                  input_opacity = 1.0;
                  input_radius = 6.0;
                  center_password_text = false;
                  show_caps_lock = true;
                  show_keyboard_layout = false;
                  show_login_button = true;
                  show_media = false;
                  show_password_reveal = true;
                  show_session_buttons = false;
                  show_unlock_hint = false;
                  show_weather = false;
                };
              };
            }
          )
          {
            "eDP-1" = {
              width = 2304.0;
              height = 1440.0;
            };
            "DP-2" = {
              width = 3840.0;
              height = 2160.0;
            };
          };
    in
    {
      imports = [
        nixos.laptop
        nixos.lanzaboote
        nixos.plymouth
        nixos.docker
        nixos.niri # Keep a known-good session available during the Umbriel cutover.
        nixos.umbriel
        nixos.luciole
        nixos.noctalia-greeter
        nixos.noctalia-graphite
        nixos.proton
        nixos.autofirma
        nixos.yubico
        nixos.amd-graphics
        nixos.nvidia-graphics
        nixos.wifi-profiles
        nixos.asus
        nixos.btrfs-standard-layout
        ./_hardware.nix
      ];

      services.displayManager.noctalia-greeter.settings.session.default = "Umbriel";
      services.speechd.enable = false;
      umbriel.settings.output."eDP-1" = {
        scale = 1.25;
        # Explicit, or it is placed to the right of the monitor positioned below.
        position = [
          0
          0
        ];
        # A first window has room for browser/editor chrome on the laptop;
        # external displays still default to two equal side-by-side columns.
        layout.scrolling.default_extent_fraction = 0.66667;
      };
      # Its preferred mode is 60 Hz, so ask for the fastest one (4K at 240 Hz).
      # Centred above the laptop, in logical pixels.
      umbriel.settings.output."GIGA-BYTE TECHNOLOGY CO., LTD. AORUS FO32U2P 25470B000839" = {
        mode = "highest_resolution";
        position = [
          (-768)
          (-2160)
        ];
      };

      # Both GPUs expose backlights; eDP-1 is physically attached to the AMD GPU.
      home-manager.users.${config.profile.username}.programs.noctalia.settings = {
        brightness = {
          minimum_brightness = 0.02;
          monitor."eDP-1" = {
            backend = "backlight";
            backlight_device = "amdgpu_bl1";
          };
        };
        battery.warning_threshold = 15;
        lockscreen_widgets = {
          enabled = true;
          schema_version = 2;
          widget_order = lib.attrNames lockscreenWidgets;
          widget = lockscreenWidgets;
        };
      };

      # Grayscale photo of trees and clouds — Stone Hood.
      # https://unsplash.com/photos/FbzHP_oM9fI
      stylix.image = pkgs.fetchurl {
        name = "stone-hood-trees-and-clouds.jpg";
        url = "https://images.unsplash.com/photo-1614626477463-9ed76db5618e?w=3840&q=88&fm=jpg";
        hash = "sha256-RVfauBCMbac+mFqzTIMVRhm9yZEutOE/Vb1WKqr85P0=";
      };

      hardware = {
        facter = {
          enable = true;
          reportPath = ./facter.json;
          detected.graphics.enable = false;
        };
      };

      # Keep older boot generations accessible if the graphical prompt fails.
      boot.loader.timeout = lib.mkForce 5;

      boot.extraModprobeConfig = ''
        options cfg80211 ieee80211_regdom="ES"
      '';

      systemd.settings.Manager = {
        DefaultTimeoutStopSec = "10s";
      };

      services.ollama = {
        enable = true;
        package = pkgs.ollama-cuda;
      };

      # Let power-profiles-daemon own profile selection and EPP; keep ASUS hardware controls.
      services.asusd.asusdConfig.source = ./_asusd.ron;
      # powertop --auto-tune autosuspends USB input devices and the audio codec.
      powerManagement.powertop.enable = false;

      # Start Docker on first use of its socket instead of on the boot path.
      virtualisation.docker.enableOnBoot = false;
      # The weekly prune would start the daemon and leave it running.
      virtualisation.docker.autoPrune.enable = lib.mkForce false;

      # boltd hits its watchdog and dumps core after every resume. It only
      # authorises Thunderbolt/USB4 PCIe tunnels; re-enable for a TB dock.
      services.hardware.bolt.enable = false;

      # The OLED panel's subpixel layout isn't RGB stripe, and at ~240 PPI
      # greyscale antialiasing with light hinting renders cleanest.
      fonts.fontconfig = {
        subpixel.rgba = "none";
        hinting.style = "slight";
      };

      # Leftover from supergfxd; nothing manages it any more.
      systemd.tmpfiles.rules = [ "r /etc/modprobe.d/supergfxd.conf" ];

      environment.systemPackages = with pkgs; [
        obsidian
        pi-coding-agent
        discord
      ];

      hardware.nvidia.prime = {
        amdgpuBusId = "PCI:101:0:0";
        nvidiaBusId = "PCI:1:0:0";
      };
    };
}
