#!/usr/bin/env bash
# Build the bridge and optional Linux helper, or use --bridge-only for Deadlock.
# Override the three FSR_PROBE_* paths below for a different toolchain layout.
set -euo pipefail
cd -- "$(dirname -- "$0")"
compiler=${FSR_PROBE_CLANG:-/usr/lib64/rocm/llvm/bin/clang}
linker=${FSR_PROBE_LINKER:-/usr/lib64/rocm/llvm/bin/lld-link}
kernel32_import=${FSR_PROBE_KERNEL32_IMPORT:-/opt/wine-staging/lib64/wine/x86_64-windows/libkernel32.a}

case "${1:-}" in
  ""|--bridge-only) ;;
  *) printf 'Usage: %s [--bridge-only]\n' "$0" >&2; exit 1 ;;
esac

tools=("$compiler" "$linker")
dependencies=("$kernel32_import" /usr/include/vulkan/vulkan_core.h)
if [[ ${1:-} != --bridge-only ]]; then
  tools+=(gcc python3)
  dependencies+=(/usr/include/vulkan/vk_layer.h /usr/include/vulkan/utility/vk_struct_helper.hpp)
fi

for tool in "${tools[@]}"; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    printf 'Required build tool not found: %s\n' "$tool" >&2
    exit 1
  fi
done
for dependency in "${dependencies[@]}"; do
  if [ ! -r "$dependency" ]; then
    printf 'Required development file not found: %s\n' "$dependency" >&2
    exit 1
  fi
done

mkdir -p build

# Windows x64 bridge for Wine and Proton.
"$compiler" --target=x86_64-w64-windows-gnu -std=c11 -O1 -ffreestanding \
  -fno-builtin -fno-stack-protector -mno-stack-arg-probe -Wall -Wextra \
  -Werror -Wno-missing-field-initializers -idirafter /usr/include \
  -c bridge.c -o build/ffx_native_bridge.obj
"$linker" /machine:x64 /dll /noentry /nodefaultlib \
  /out:build/amd_fidelityfx_vk.dll build/ffx_native_bridge.obj \
  "$kernel32_import"

printf 'Built build/amd_fidelityfx_vk.dll\n'
printf 'For Deadlock, copy the bridge and the two SDK 2.4.0 Vulkan DLLs listed in README.md beside deadlock.exe.\n'
if [[ ${1:-} == --bridge-only ]]; then
  exit 0
fi

# Generate exact Vulkan pNext structure sizes from the installed headers.
# This is a generated build file, not another source file to maintain.
python3 - <<'PY'
import re
import subprocess
from pathlib import Path

core = Path('/usr/include/vulkan/vulkan_core.h').read_text()
helper = Path('/usr/include/vulkan/utility/vk_struct_helper.hpp').read_text()
structs = set(re.findall(
    r'typedef struct (\w+)\s*\{\s*VkStructureType\s+sType;\s*(?:const\s+)?void\s*\*\s*pNext;', core))
preprocessed = subprocess.check_output(
    ['gcc', '-E', '-P', '-x', 'c', '-include', 'vulkan/vulkan.h', '/dev/null'], text=True)
enum_tags = set(re.findall(r'\b(VK_STRUCTURE_TYPE_\w+)\s*=', preprocessed))
mapping = re.findall(
    r'GetSType<(\w+)>\(\)\s*\{\s*return\s+(VK_STRUCTURE_TYPE_\w+);', helper)
seen = set()
lines = [
    '/* Generated from Khronos vulkan_core.h and vk_struct_helper.hpp. */',
    'static size_t chain_node_size(VkStructureType type) {',
    '    switch(type) {',
    '    case VK_STRUCTURE_TYPE_LOADER_DEVICE_CREATE_INFO: return sizeof(VkLayerDeviceCreateInfo);',
]
for name, tag in mapping:
    if name in structs and tag not in seen and tag in enum_tags:
        seen.add(tag)
        lines.append(f'    case {tag}: return sizeof({name});')
lines += ['    default: return 0;', '    }', '}']
Path('build/vk_chain_sizes.h').write_text('\n'.join(lines) + '\n')
print('Generated exact sizes for', len(seen), 'core pNext structure tags')
PY

# Native Linux helper with an embedded manifest and LD_PRELOAD bootstrap.
# Hidden hooks prevent accidental Vulkan interposition before the loader runs.
gcc -std=c11 -shared -fPIC -fvisibility=hidden -O2 -Wall -Wextra -Werror -Wno-misleading-indentation \
  -Ibuild layer.c -o build/libnative_fsr4_layer.so -lpthread -ldl -Wl,-Bsymbolic
printf 'Built build/libnative_fsr4_layer.so\n'
