# nix build .#checks.x86_64-linux.session
{ pkgs, ... }:

{
  name = "deckmind-session";

  nodes.machine = { config, pkgs, ... }: {
    imports = [ ./module.nix ];

    programs.deckmind.enable = true;

    users.users.deck = { isNormalUser = true; };
    services.displayManager = {
      sddm = { enable = true; wayland.enable = true; };
      autoLogin = { enable = true; user = "deck"; };
      defaultSession = "deckmind";
    };

    # The virtual machine has no GPU: draw with the CPU, and let gamescope
    # draw off screen. A screenshot comes from cage below.
    hardware.graphics.enable = true;
    environment.sessionVariables.DECKMIND_GAMESCOPE_ARGS = "--backend headless";
    environment.systemPackages = [ pkgs.cage pkgs.grim ];
    virtualisation = { memorySize = 3072; cores = 2; qemu.options = [ "-vga none -device virtio-gpu-pci" ]; };
  };

  testScript = ''
    app = "pgrep -u deck -x .deckmind-wrapp"  # the kernel keeps 15 letters of a name

    start_all()
    machine.wait_for_unit("display-manager.service")

    with subtest("the login screen offers the session, and it runs DeckMind in gamescope"):
        machine.succeed("journalctl -b -u display-manager.service | grep 'Session .*/wayland-sessions/deckmind.desktop. selected'")
        machine.wait_until_succeeds("pgrep -u deck -x '.*gamescope.*'", timeout=120)
        machine.wait_until_succeeds(app, timeout=120)
        machine.wait_until_succeeds("pgrep -u deck -f WebKitWebProcess", timeout=120)
        machine.sleep(10)
        machine.succeed(app, "pgrep -u deck -f WebKitWebProcess")
        machine.succeed("test -d /home/deck/.deckmind/models")

    with subtest("the session ends with DeckMind"):
        machine.succeed("pkill -u deck -x .deckmind-wrapp")
        machine.wait_until_fails("pgrep -u deck -x '.*gamescope.*'", timeout=60)
        machine.succeed("systemctl stop display-manager.service")

    with subtest("the window shows the app"):
        machine.succeed(
            "install -d -m 700 -o deck /run/deck",
            "systemd-run --unit=cage --uid=deck --setenv=HOME=/home/deck --setenv=XDG_RUNTIME_DIR=/run/deck "
            "--setenv=WLR_BACKENDS=headless --setenv=WLR_RENDERER=pixman --setenv=WLR_LIBINPUT_NO_DEVICES=1 "
            "--setenv=PATH=/run/current-system/sw/bin cage -- deckmind",
        )
        machine.wait_until_succeeds("pgrep -u deck -f WebKitWebProcess", timeout=120)
        machine.sleep(20)
        machine.succeed("cd /run/deck && s=$(ls | grep -x 'wayland-[0-9]*') && "
                        "runuser -u deck -- env XDG_RUNTIME_DIR=/run/deck WAYLAND_DISPLAY=$s grim /run/deck/app.png")
        machine.copy_from_machine("/run/deck/app.png")
  '';
}
