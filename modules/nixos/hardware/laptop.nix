{config, ...}: let
  inherit (config.boot) kernelPackages;

  # Upstream nixpkgs `acer-wmi-battery` installs raw `*.ko` with `install -Dm444`
  # instead of Kbuild `modules_install`, skipping `cmd_sign` (`kmodigest`) and
  # failing NixOS 26.11 module aggregation (`acer-wmi-battery.ko.cer` missing).
  acerWmiBattery = kernelPackages.acer-wmi-battery.overrideAttrs (_: {
    __structuredAttrs = true;
    nativeBuildInputs = kernelPackages.kernel.moduleBuildDependencies;
    makeFlags =
      kernelPackages.kernelModuleMakeFlags
      ++ ["KERNELRELEASE=${kernelPackages.kernel.modDirVersion}"];
    installFlags = ["INSTALL_MOD_PATH=${placeholder "out"}"];
    buildPhase = ''
      runHook preBuild
      make -C ${kernelPackages.kernel.dev}/lib/modules/${kernelPackages.kernel.modDirVersion}/build \
        M="$PWD" "''${makeFlags[@]}" modules
      runHook postBuild
    '';
    installPhase = ''
      runHook preInstall
      make -C ${kernelPackages.kernel.dev}/lib/modules/${kernelPackages.kernel.modDirVersion}/build \
        M="$PWD" "''${makeFlags[@]}" "''${installFlags[@]}" modules_install
      runHook postInstall
    '';
  });
in {
  # ============================================================
  # LAPTOP — Power, battery safety and disk health
  # ============================================================

  # Acer WMI Battery Health Mode (Aspire A715-42G):
  # Caps charging at ~80% in Embedded Controller firmware so continuous AC
  # power feeds the laptop directly without cooking the Li-Po battery at 100%.
  # Remains inert on non-Acer machines where WMI GUID 79772EC5-... is absent.
  boot = {
    extraModulePackages = [acerWmiBattery];
    kernelModules = ["acer-wmi-battery"];
    extraModprobeConfig = ''
      options acer_wmi_battery enable_health_mode=1
    '';
  };

  services = {
    logind.settings.Login = {
      HandlePowerKey = "suspend";
      HandlePowerKeyLongPress = "poweroff";
      HandleLidSwitch = "suspend";
      HandleLidSwitchExternalPower = "suspend";
      HandleLidSwitchDocked = "ignore";
    };

    auto-cpufreq = {
      enable = true;
      settings = {
        charger = {
          governor = "performance";
          turbo = "auto";
        };
        battery = {
          governor = "powersave";
          turbo = "never";
        };
      };
    };

    power-profiles-daemon.enable = false;

    upower = {
      enable = true;
      usePercentageForPolicy = true;
      percentageLow = 20;
      percentageCritical = 10;
      percentageAction = 5;
      criticalPowerAction = "PowerOff";
    };

    smartd = {
      enable = true;
      autodetect = true;
      notifications.systembus-notify.enable = true;
    };
  };
}
