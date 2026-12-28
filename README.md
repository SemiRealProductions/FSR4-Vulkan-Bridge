# FSR4-Vulkan-Bridge

This experimental bridge routes Deadlock’s FSR3 calls to AMD FSR 4.1.2 FP8 over native Vulkan on Linux.

Tested with Deadlock build 27678042 on an RX 9070 XT using RADV 26.3.2 and GE-Proton11-19.

## Deadlock

1. Close Deadlock. In Steam, select **Properties → Compatibility** and choose Proton to run the Windows version.
2. Run `bash ./build.sh` from this repository. See [Linux build dependencies](#linux-build-dependencies) for the required tools.
3. Open **Manage → Browse local files** in Steam. In `game/bin/win64/`, back up the original `amd_fidelityfx_vk.dll` and any other files you plan to replace.
4. Copy these four DLLs beside `deadlock.exe`, keeping their filenames.

   | Source | Files |
   | --- | --- |
   | This repository’s `build/` directory | `amd_fidelityfx_vk.dll` |
   | [AMD FSR SDK 2.4.0](https://gpuopen.com/amd-fsr-sdk/) → `Kits/FidelityFX/signedbin/` | `amd_fidelityfx_loader_vk.dll` and `amd_fidelityfx_upscaler_vk.dll` |
   | [AMD Adrenalin 26.10.1 for Windows 11](https://www.amd.com/en/support/downloads/drivers.html/graphics/radeon-rx/radeon-rx-9000-series/amd-radeon-rx-9070-xt.html) | `amdvkffx64.dll` |

   The SDK includes native Vulkan FSR4 support. This bridge also calls `UpdateFfxApiProviderEx` from `amdvkffx64.dll`, which is absent from SDK 2.4.0.

   If you already have the provider, check it with `sha256sum amdvkffx64.dll`. Reuse it if the hash matches the tested copy below. Otherwise, extract the driver package with 7-Zip and copy the DLL from `Packages/Drivers/Display/WT6A_INF/B026676/`.

   ```text
   80e761f7c8c0ec8ead7b321df01911baaf917defae51388d29eaecb1d6bc58bd
   ```

5. For a local test, set the Steam launch options to `%command% -insecure -vulkan`. Select **FSR3** in Deadlock’s upscaling settings and enter the Hero Sandbox.

### Verify FSR4

For a fresh log, rename any existing `native-fsr4-bridge.log` beside `deadlock.exe` before launching. After entering the sandbox, look for these lines in the new log.

```text
native-fsr4-bridge: FSR 4.1.2 FP8 native Vulkan context active
Native Vulkan FSR4 dispatch result=0x0000000000000000
```

The second line confirms a successful dispatch. The bridge also logs any later dispatch errors.

## Enshrouded

[OptiScaler 0.9.5](https://github.com/optiscaler/OptiScaler/releases/tag/v0.9.5) introduced native Vulkan FSR4 upscaling and fixed Enshrouded’s motion vectors. Use OptiScaler 0.9.5 or newer for Enshrouded.

## Linux build dependencies

- Bash, Python 3, GCC and Linux development headers for pthreads and libdl.
- Vulkan headers in `/usr/include/vulkan/`, including `vulkan.h`, `vulkan_core.h` and `vk_layer.h`.
- Vulkan Utility Libraries header `/usr/include/vulkan/utility/vk_struct_helper.hpp`.
- Clang and lld-link with Windows x64 target support, plus a Windows x64 Kernel32 import library from Wine or MinGW-w64.

The script uses the following paths by default. If your tools are elsewhere, adjust the paths in this command.

```bash
FSR_PROBE_CLANG=/usr/lib64/rocm/llvm/bin/clang \
FSR_PROBE_LINKER=/usr/lib64/rocm/llvm/bin/lld-link \
FSR_PROBE_KERNEL32_IMPORT=/opt/wine-staging/lib64/wine/x86_64-windows/libkernel32.a \
bash ./build.sh
```
