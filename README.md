# Performance for Omarchy

An Omarchy bar plugin that shows live **CPU, memory, and NVIDIA GPU** stats on the bottom bar.

Click the bar chip (`CPU 24  MEM 85  GPU 34`) to open a panel with:

- **PRESSURE** / **MEMORY** rings (PSI pressure and used RAM segments)
- **TOP PROCESSES** — app icon, name, instance count, CPU %, and RAM
- CPU percent, frequency, temperature, per-core bars, and load
- Memory and swap
- GPU util, VRAM, power, and temperature (via `nvidia-smi`)
- Disk and network rates

No extra Python packages. AMD CPU temps come from `k10temp`; GPU needs NVIDIA drivers.

## Install

```bash
omarchy plugin add https://github.com/CalicoX/omarchy-perf.git --enable
```

`--enable` asks which bar section to use; pick **right** for the bottom-right corner (the plugin default).

Then restart the shell if the chip does not appear:

```bash
omarchy restart shell
```

### Update

```bash
omarchy plugin update stillpilot.perf
```

### Uninstall

```bash
omarchy plugin remove stillpilot.perf
```

## Usage

Left-click the bar widget to open or close the panel. Esc also closes it.

IPC:

```bash
omarchy-shell stillpilot.perf toggle
omarchy-shell stillpilot.perf open
omarchy-shell stillpilot.perf close
```

## Tests

```bash
cd ~/.config/omarchy/plugins/stillpilot.perf
node tests/test_model.js
node tests/test_plugin.js
```
