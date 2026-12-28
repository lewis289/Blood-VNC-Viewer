# Blood VNC Viewer

A fast, portable, **pure-Blood** VNC (RFB 3.3 / 3.7 / 3.8) viewer with native GPU rendering (Direct3D 12 on Windows, Metal on macOS via Blood's `pkg/ui`), full compressed framebuffer decoding, saved connection management, a multi-connection snapshot gallery, and OpenSSH tunneling.

> **Important Cryptography Callout**
>
> **Blood (pre-alpha `0.x`) does NOT support audited production cryptography or native SSH/TLS.**
>
> - **SSH Tunneling:** Rather than rolling unaudited SSH cryptography in Blood, Blood VNC Viewer delegates encrypted `-L` port forwarding to your operating system's OpenSSH client (`ssh.exe` on Windows 10/11, `ssh` on macOS/Linux) with an explicit in-app warning banner.
> - **VNC Authentication (RFB Type 2):** Pure-Blood legacy 56-bit DES challenge-response is included solely for compatibility with existing VNC servers. DES is weak by modern standards — **always wrap VNC inside an OpenSSH tunnel over untrusted networks**.
> - **Portable Profiles:** Saved passwords in `blood_vnc_data/connections.json` are stored in plaintext because Blood lacks an audited crypto vault; leave the password blank if you prefer not to store it on disk.

---

## Features

- **100% Pure-Blood RFB Protocol & Compression Decoders** (zero third-party C VNC libraries):
  - **Tight (7):** Solid fill, pure-Blood SIMD JPEG decoding (`pkg/image`), Copy / Palette (1-bit & 8-bit) / Gradient filters, and 4 independent persistent Zlib streams.
  - **ZRLE (16):** RFC 6143 64×64 tiled Zlib with CPIXELs, solid tiles, packed palettes (1/2/4-bit), plain RLE, and palette RLE.
  - **Zlib (6):** Full persistent 32 KiB sliding-window streaming RFC 1950/1951 inflater across `Z_SYNC_FLUSH` boundaries (`src/zlib_stream.blood`).
  - **Hextile (5), RRE (2), CopyRect (1), Raw (0)** + **DesktopSize (-223)**, **LastRect (-224)**, **Cursor (-239)**, **CompressionLevel**, and **QualityLevel** pseudo-encodings.
  - Live compression ratio, active encoding, and wire bandwidth telemetry in the viewer toolbar.
- **Multi-Connection Snapshot Gallery:**
  - Save unlimited connection profiles with per-server compression presets (`Balanced`, `High`, `Fast`, `Raw`) and SSH tunnel configs.
  - Displays GPU-rendered PNG thumbnails of all saved connections in a gallery grid.
  - Automatically updates snapshots when viewing/disconnecting, on manual **Snapshot**, or across all servers at once via **Refresh All Snapshots** (background peeker).
- **True Portable Mode:**
  - Stores `connections.json` and `snapshots/*.png` in `<exe_dir>/blood_vnc_data/` right next to `blood-vnc.exe` / `blood-vnc` — drop it on a USB drive or folder with zero registry or `%APPDATA%` writes.
  - Override data directory anytime with `--data-dir <path>` or `BLOOD_VNC_DATA_DIR`.
- **OpenSSH Tunneling:**
  - Spawns `ssh.exe` (Windows) or `ssh` (macOS/Linux) with automatic free ephemeral localhost port allocation (`127.0.0.1:0`), readiness probing, stderr error surfacing, live command preview, and guaranteed tunnel cleanup on disconnect.

---

## Project Layout

| File | Responsibility |
|---|---|
| `package.blood` | Manifest, Windows `VERSIONINFO` metadata, and Blood first-party deps (`ui`, `ui.app`, `image`) |
| `src/zlib_stream.blood` | Pure-Blood stateful streaming RFC 1950/1951 Zlib inflater (32 KiB persistent window across `Z_SYNC_FLUSH`) |
| `src/des_vnc.blood` | Pure-Blood RFB Security Type 2 legacy DES challenge-response (with crypto disclaimer) |
| `src/rfb.blood` | Pure-Blood RFB 3.3/3.7/3.8 client, buffered TCP reader, and all 7 framebuffer compression decoders |
| `src/keysym.blood` | `ui.KeyIn` + UTF-8 -> X11 RFB keysym mapper |
| `src/ssh_tunnel.blood` | Cross-platform OpenSSH `-L` tunnel manager & Blood cryptography notice constants |
| `src/storage.blood` | Portable data directory resolver, JSON profile persistence, and PNG thumbnail resize/encode/decode |
| `src/worker.blood` | Background VNC live session worker & multi-connection snapshot peeker (`std.tasks.PoolTasks`) |
| `src/main.blood` | Native GPU UI (`ui.app.Runner`): Snapshot Gallery, Profile/SSH Editor, and 60 FPS VNC Viewport |
| `src/blood_vnc_tests.blood` | Unit tests (DES FIPS-46, streaming Zlib, ZRLE, CopyRect, portable PNG/JSON) & loopback RFB 3.8 test |

---

## Building & Running

### macOS (Apple Silicon — Native Metal UI)

```bash
chmod +x scripts/build-macos.sh
./scripts/build-macos.sh
./dist/macos-arm64/blood-vnc
```

### Windows 10/11 x86-64 (Native Direct3D 12 UI)

Requires the Windows Blood toolchain (`0.0.25+`), Clang 16+, `lld-link`, MSVC C++ Build Tools, and Windows SDK (needed by `pkg/ui`'s native `d3d12_win.c` backend):

```powershell
.\scripts\build-windows.ps1
.\dist\windows-x86_64\blood-vnc.exe
```

You can also push this repo to GitHub to automatically build both portable bundles (`blood-vnc-windows-x86_64-portable.zip` and `blood-vnc-macos-arm64-portable.tar.gz`) via `.github/workflows/release.yml`.

### Running Tests & Checks

```bash
blood check --all-errors
blood lint
blood test
```
