# FSR4-Vulkan-Bridge

This experimental bridge routes Deadlock’s FSR3 calls to AMD FSR 4.1.2 FP8 over native Vulkan on Linux.

Tested with Deadlock build 27678042 on an RX 9070 XT using RADV 26.3.2 and GE-Proton11-19.

## Deadlock

1. Close Deadlock. In Steam, select **Properties → Compatibility** and choose Proton to run the Windows version.
2. Run `bash ./build.sh --bridge-only` from this repository. See [build dependencies](#build-dependencies) for the required tools.
3. Open **Manage → Browse local files** in Steam. In `game/bin/win64/`, back up the original `amd_fidelityfx_vk.dll` and any other files you plan to replace.
4. Copy these three files beside `deadlock.exe` with their original names.

   - From `build/` in this repository, copy `amd_fidelityfx_vk.dll`.
   - From [AMD FSR SDK 2.4.0](https://github.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/releases) under `Kits/FidelityFX/signedbin/`, copy `amd_fidelityfx_loader_vk.dll` and `amd_fidelityfx_upscaler_vk.dll`.

5. For a local test, set Steam launch options to `%command% -insecure -vulkan`. Select **FSR3** in Deadlock’s upscaling settings and enter the Hero Sandbox.

### Verify FSR4

Rename any previous `native-fsr4-bridge.log` beside `deadlock.exe` before launching. After entering the sandbox, check the new log for these lines.

```text
Active SDK provider: 4.1.2
native-fsr4-bridge compute: fsr4_model_v07_fp8_no_scale_prepass
Native Vulkan FSR4 dispatch result=0x0000000000000000
```

The last line confirms a successful dispatch. The bridge also logs any later dispatch errors.

## Enshrouded

[OptiScaler 0.9.5](https://github.com/optiscaler/OptiScaler/releases/tag/v0.9.5) introduced native Vulkan FSR4 upscaling and fixed Enshrouded’s motion vectors. Use OptiScaler 0.9.5 or newer for Enshrouded.

## Build dependencies

The bridge needs Bash, Clang and lld-link with Windows x64 target support, a Windows x64 Kernel32 import library from Wine or MinGW-w64, and Vulkan headers under `/usr/include/vulkan/`.

If your tools are elsewhere, adjust these default paths.

```bash
FSR_PROBE_CLANG=/usr/lib64/rocm/llvm/bin/clang \
FSR_PROBE_LINKER=/usr/lib64/rocm/llvm/bin/lld-link \
FSR_PROBE_KERNEL32_IMPORT=/opt/wine-staging/lib64/wine/x86_64-windows/libkernel32.a \
bash ./build.sh --bridge-only
```

Running `bash ./build.sh` also builds the optional Linux layer. This requires Python 3, GCC, pthreads, libdl, `vulkan/vk_layer.h` and `vulkan/utility/vk_struct_helper.hpp`.
