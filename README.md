# YeetMouse for NixOS

YeetMouse adds configurable mouse acceleration (Linear, Power, Classic, Motivity,
Synchronous, Natural, Jump, LUT, and Custom Curve) via either a userspace
evdev/uinput daemon (`yeetmoused`) or an out-of-tree Linux kernel module. This
flake packages the
[Daaboulex fork](https://github.com/Daaboulex/YeetMouse/tree/daaboulex) of
[AndyFilter/YeetMouse](https://github.com/AndyFilter/YeetMouse) for NixOS, with
Raw Accel parity, profiles, per-device curves and a GUI. It suits someone who
wants an acceleration curve on NixOS, drawn in the GUI or carried over from
Raw Accel — including on signed or anti-cheat kernels via `userspace` mode.

It builds for `x86_64-linux` and `aarch64-linux`. The checks build the package
and the settings of a NixOS configuration seeded from a Raw Accel file. None of
them loads the driver or moves a pointer, so how it behaves on a real mouse is
not tested here.

## What you get

- `nixosModules.default` adds the `hardware.yeetmouse` options. By default
  (`backend = "userspace"`), it runs `yeetmoused` with no out-of-tree kernel
  module required. Set `backend = "kernel"` to build and load `yeetmouse.ko`
  for the kernel your system boots. Both modes install `yeetmouse` (GUI),
  `yeetmouse-tray` (optional SNI system tray companion via `hardware.yeetmouse.tray.enable`),
  `yeetmousectl`, and `/etc/yeetmouse` seeding.
- `packages.yeetmouse`, also the default package, holds `yeetmoused`,
  `yeetmousectl`, `yeetmouse-tray`, and the `yeetmouse` GUI.
- `packages.yeetmouse-driver` builds the optional out-of-tree kernel module
  against `linuxPackages`.
- `overlays.default` adds `pkgs.yeetmouse` and `pkgs.yeetmouse-driver` (built
  against `linuxPackages`).

## Install

Add the flake:

```nix
{
  inputs.yeetmouse = {
    url = "github:Daaboulex/yeetmouse-nix";
    inputs.nixpkgs.follows = "nixpkgs";
  };
}
```

Then import the module and switch it on:

```nix
{ inputs, ... }:
{
  imports = [ inputs.yeetmouse.nixosModules.default ];
  hardware.yeetmouse.enable = true;
}
```

With nothing else set, the driver runs the module's default, a linear curve at
sensitivity 1.

The module creates a `yeetmouse` group that owns the driver's device and
`/etc/yeetmouse`. Put your user in it to change settings without root.

## Use

`yeetmouse` opens the GUI. `yeetmousectl` is the command-line tool.

```bash
yeetmousectl run <profile> -- <command>
```

That starts a program on one profile, which is how a game gets its own.

To start from settings you already have, hand the module files. These options
sit under `hardware.yeetmouse`.

| Option | What it is for |
|---|---|
| `backend` | `"userspace"` (default, `yeetmoused` + uinput mirrors) or `"kernel"` (`yeetmouse.ko` module) |
| `rawAccel` | A Raw Accel 1.7 `settings.json`, converted when the system is built |
| `defaultConfig` | A config file in `yeetmousectl`'s format, for every mouse `devices.conf` does not list |
| `profiles` | Named profiles, one file each |
| `devices` | A `devices.conf`, one line per mouse (with optional serial `uniq=` and `name=` across transports) |
| `tray.enable` | Auto-start `yeetmouse-tray` (`StatusNotifierItem`) as a graphical user systemd service |
| `mode`, `sensitivity` | The curve and the base sensitivity written as Nix options, used when no file gives the default config |

From a Raw Accel export:

```nix
{
  hardware.yeetmouse = {
    enable = true;
    rawAccel = ./settings.json;
  };
}
```

Each file is copied into `/etc/yeetmouse` only where none exists yet, and
applied each time the driver loads. After that the GUI owns the files.

Every option, with its type and default: [docs/OPTIONS.md](docs/OPTIONS.md).

The fork's
[README](https://github.com/Daaboulex/YeetMouse/tree/daaboulex) and the option
descriptions in its `nix/module.nix` are the reference for the driver, the
profiles, per-device curves, Raw Accel import and export, and `yeetmousectl run`
for per-game profiles.

## Known limits

- A file already in `/etc/yeetmouse` is never replaced. Changing an option
  later does not change a machine that was already seeded.
- `rawAccel` fails the build when the file holds a setting YeetMouse cannot
  reproduce exactly.
- `yeetmousectl export-libinput` provides a zero-virtual-device 64-point
  libinput/KWin export fallback for environments where `/dev/uinput` mirrors
  are blocked by strict anti-cheats (requires KWin 6.9 or the MR 6937 patch).
- The overlay and `packages.yeetmouse-driver` build against nixpkgs' default
  `linuxPackages`. Only the NixOS module with `backend = "kernel"` builds the
  module for the exact kernel your system boots.
- Touchpad curves require KWin 6.9 or KWin MR 6937 (`pointerAccelerationCustomPointsMotion`).

## When something does not work

The build runs `yeetmousectl check` over the files you give it. A file it
rejects fails the build.

On a running machine the settings are applied by one service:

```bash
systemctl status yeetmouse.service
```

The fork's
[NixOS notes](https://github.com/Daaboulex/YeetMouse/blob/daaboulex/nix/README.md)
say how to make a changed option take effect and how to load a new driver
without a reboot.

## More

- [docs/DESIGN.md](docs/DESIGN.md): why this flake is only a pin, what the
  module does on a machine, why KWin is watched
- [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md): building, the checks, how the pin
  moves, what is tracked upstream
- [SECURITY.md](SECURITY.md): how to report a vulnerability

## License

This packaging flake is [GPL-2.0](./LICENSE) licensed, matching YeetMouse, whose kernel module
licence propagates. The `yeetmouse` package declares no `meta.license`.
