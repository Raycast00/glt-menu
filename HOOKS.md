# How `laserx` hooks the game

This is an analysis of the original `laserx` Mach-O only. `libn7q4.dylib`,
`GameAssembly.dll`, and `Synapse.dylib` were not analyzed.

## TL;DR

`laserx` is **not** a Theos/Substrate tweak and it does **not** use
`MSHookFunction`, Dobby, or fishhook. It statically embeds **Frida Gum +
QuickJS** and performs Frida-style **inline hooks** from JavaScript:

```js
Interceptor.attach(target, { onEnter(args) { ... }, onLeave(retval) { ... } });
```

The UIKit classes (`GLTMenuWindow`, `GLTMenuButton`, ...) are only the menu.
`GLTBridge` is the message bridge between that menu and the embedded script.
The actual game hooks live in the script, not in the Objective-C menu code.

On iOS 26 the important distinction is:

- **Cross-process** hooking of a stock App Store app: not possible without a
  jailbreak or a debugger.
- **In-process** hooking after the dylib/framework is injected into a re-signed
  IPA (Sideloadly): possible, subject to the kernel's code-signing policy.
  This is the same model as Frida Gadget on a non-jailbroken device.

The `laserx` binary contains both the jailbreak and non-jailbreak code paths,
so "iOS 26 cannot hook" is too absolute. It can fail, but it is not impossible.

## Evidence in the binary

All addresses are IDA image offsets (the database has image base `0`).

| Address | Symbol / string | Meaning |
| --- | --- | --- |
| `0x6980a4` | `gumjs_interceptor_attach` | JS `Interceptor.attach()` binding |
| `0x6b354c` | `gum_interceptor_attach` | Gum inline-hook entry point |
| `0x6b37d8` | `gum_interceptor_instrument` | Creates the function context; checks code-signing policy |
| `0x6df2a0` | `_gum_interceptor_backend_create_trampoline` | Builds the ARM64 trampoline |
| `0x6a15dc` | `gum_arm64_writer_put_b_imm` | Emits `B <offset>` |
| `0x6a17c0` | `gum_arm64_writer_put_br_reg` | Emits `BR Xn` |
| `0x6a1940` | `gum_arm64_writer_put_blr_reg` | Emits `BLR Xn` |
| `0x6a1edc` | `gum_arm64_writer_put_push_all_x_registers` | Saves x0-x30 |
| `0x6a1f28` | `gum_arm64_writer_put_pop_all_x_registers` | Restores x0-x30 |
| `0x6bc438` | `gum_memory_patch_code_pages` | Writes patches into executable pages |
| `0x6d5d30` | `gum_darwin_is_debugger_mapping_enforced` | Probes whether executable remaps are allowed |
| `0x6dd9bc` | `gum_code_segment_try_realize` | Builds a signed `frida-XXXXXX.dylib` code segment |
| `0x6ddf88` | `gum_code_segment_map` | Maps the code segment over the target page |
| `0x6d4608` | `_gum_page_plan_builder_post` | Emits `BRK #0x539` for Dopamine's memory hooks |
| `0x13f1b80` | `_sys_icache_invalidate` | Instruction-cache flush |
| `0x13f1630` | `_mach_vm_remap` | Page remapping |
| `0x13f1618` | `_mach_vm_protect` | Page protection changes |
| `0x13f1608` | `_mach_vm_write` | Code writes |

Relevant strings:

- `GumQuickScriptBackend`, `GumQuickScript`, `GumScript`, `NativeFunction`
- `unable to intercept %s at %p; no instruction could be decoded there`
- `already attached to this function`
- `not permitted by code-signing policy`
- `frida-XXXXXX.dylib`
- `jb_get_memory_hooks`
- `cy:com.saurik.substrated`
- `Unable to mark code (substrated returned %d)`

That is a complete Frida runtime: parser, QuickJS, JS bindings, ARM64 code
writer, trampoline allocator, code-page patching, and iOS code-signing
workarounds.

## The layers

```
┌─────────────────────────────────────────────────────────────┐
│ Game process (re-signed IPA + injected laserx.framework)    │
│                                                             │
│  ┌───────────────────────┐                                  │
│  │ GLT UIKit menu        │  GLTMenuWindow, GLTMenuButton,   │
│  │                       │  GLTMenuSection, GLTSlider, ...   │
│  └──────────┬────────────┘                                  │
│             │ JSON messages                                 │
│  ┌──────────▼────────────┐                                  │
│  │ GLTBridge             │  receiveMenu:, receiveState:,    │
│  │                       │  receiveGate:, receiveToast:,    │
│  │                       │  receiveHudButton:, sendEvent...  │
│  └──────────┬────────────┘                                  │
│             │ Frida send()/recv()                           │
│  ┌──────────▼────────────┐                                  │
│  │ GumJS / QuickJS       │  user script: menu schema,       │
│  │                       │  Interceptor.attach(...)         │
│  └──────────┬────────────┘                                  │
│             │ inline hook                                   │
│  ┌──────────▼────────────┐                                  │
│  │ Game code             │  Unity / IL2CPP native functions │
│  └───────────────────────┘                                  │
└─────────────────────────────────────────────────────────────┘
```

`GLTBridge` exposes `applyScriptConfig:`, `scriptConfigValues`,
`scriptTitles`, `scriptValueForKey:`, `userChangedKey:value:continuous:`,
`receiveMenu:`, `receiveState:`, `receiveGate:`, `receiveToast:`,
`receiveHudButton:`, `receiveFilePick:`, `receivePhotoPick:`, and
`sendEventKey:value:`. `GLTMenuWindow` also has
`glt_loadScriptContentForCategory:inScrollView:` and
`glt_reloadScriptMenu`, which is why the menu rows look script-defined.

## What `Interceptor.attach` does

1. **Resolve the target.** `gum_interceptor_resolve` normalizes the address
   (skips import stubs / jumps).
2. **Decode the prologue.** Gum disassembles enough ARM64 instructions at the
   function entry to cover the patch. If it cannot decode them, the hook fails
   with `unable to intercept ...; no instruction could be decoded there`.
3. **Allocate a trampoline.** A small executable code slice is allocated near
   the target (so a direct branch can reach it).
4. **Relocate the prologue.** The original instructions are copied into the
   trampoline and fixed up (PC-relative instructions are rewritten).
5. **Write the entry branch.** The target's first instruction(s) are replaced
   with a branch to the trampoline (`B` or `LDR X16; BR X16` when out of
   range). The trampoline:
   - saves the argument/vector registers (`stp`/`str`, `push_all_x_registers`),
   - calls the JS `onEnter` callback through QuickJS/FFI,
   - restores the registers,
   - executes the relocated original prologue,
   - branches back to `target + patch_size`.
6. **Handle returns.** For `onLeave`, Gum also installs a return trampoline and
   tracks the invocation stack, so nested/re-entrant calls are handled.
7. **Flush caches.** `sys_icache_invalidate` + `sys_dcache_flush` make the new
   instructions visible to the CPU.

This is exactly the classic Frida Interceptor design; the symbols above match
Frida Gum's source.

## The iOS code-signing problem

On iOS you cannot normally make a `__TEXT` page writable and patch it: the
page is code-signed. Frida has several strategies, and `laserx` contains all of
them:

### 1. Jailbroken: Substrate / ElleKit

`gum_code_segment_map` first tries `substrated_mark` on the
`cy:com.saurik.substrated` Mach service. That asks the jailbreak's code-signing
daemon to bless the page.

### 2. Jailbroken: Dopamine memory hooks

`gum_memory_patch_code_pages` can call `_gum_page_plan_builder_post`, which
executes:

```asm
mov x0, #0
mov x1, #0x539
mov x2, #0x539
mov x3, #3
mov x4, <plan pointer>
mov x5, <plan length>
brk #0x539
```

`BRK #0x539` is Dopamine's `jb_get_memory_hooks` ABI. The kernel-side hook
patches/protects the listed pages and returns `0x1337`. The binary contains
both the `jb_get_memory_hooks` string and the `BRK #0x539` sequence.

### 3. Non-jailbroken: signed code segment + remap

`GumCodeSegment` (`gumcodesegment-darwin.c` in Frida) creates a temporary
`frida-XXXXXX.dylib` in `/tmp` or `/Library/Caches`, writes a valid Mach-O
with an embedded **SHA-256 code signature**, calls `F_ADDFILESIGS`, maps it
`PROT_READ|PROT_EXEC`, and then `mach_vm_remap`s it over the target page. If
the kernel returns `KERN_NO_SPACE`, it retries with
`VM_PROT_READ|VM_PROT_WRITE|VM_PROT_COPY`. This is the path intended for
stock iOS / Frida Gadget-style injection.

### 4. Strict policy: AOT-grafted trampolines

If `Process.codeSigningPolicy` is set to `required`, Gum refuses to create
runtime trampolines and requires a trampoline pre-grafted into the Mach-O with
`gum-graft`. `Interceptor.attach` then returns
`GUM_ATTACH_POLICY_VIOLATION` (the JS error is
`not permitted by code-signing policy`). In `laserx` the policy variable is
`0` (`GUM_CODE_SIGNING_OPTIONAL`) by default, so runtime trampolines are
allowed if the OS permits the memory operations.

## iOS 26: what actually works

- **Injecting into your own re-signed app works.** Sideloadly signs the whole
  IPA with your development certificate. Development profiles normally include
  `get-task-allow`, which is the same relaxation Frida Gadget relies on. The
  hook code is inside the process, not attaching from outside.
- **It is not the same as `frida -U -f com.supercell...`.** That requires a
  debugger server or jailbreak. A stock App Store app cannot be hooked from
  another process.
- **The kernel still decides.** `gum_darwin_is_debugger_mapping_enforced`
  probes whether executable remaps are allowed. If the OS denies the mapping
  and there is no jailbreak memory hook, `Interceptor.attach` fails. This is
  the real failure mode, not "hooks are impossible".
- **Pointer authentication is handled.** The ARM64 writer has `no_auth`
  variants (`put_br_reg_no_auth`, `put_jmp_reg_no_auth`,
  `put_blr_reg_no_auth`) for arm64e. App/game code is normally arm64, so the
  plain `BR` form is used.
- **Anti-cheat is separate.** Inline hooks change code pages; integrity checks
  and server-side validation can still detect or reject them.

So the correct statement is: **you cannot hook a stock app from outside on iOS
26, but you can hook in-process after injecting a re-signed build, if the
code-signing policy allows the page remap.** The original binary is built to
try the jailbreak path first and fall back to the signed-code-segment path.

## What this means for this reconstruction

The current `GLTMenu.dylib` reproduces the **menu UI only**. It does not embed
Frida Gum and does not contain the original JS script or game offsets, so it
will show the menu but cannot hook anything.

To get closer to 1:1 you need three separate pieces:

1. **UI** — already reconstructed (`GLTMenuWindow`, buttons, sections, slider,
   theme, etc.).
2. **Bridge protocol** — port `GLTBridge`'s message types and make the menu
   render rows from JSON (`receiveMenu:`, `receiveState:`, `receiveHudButton:`,
   ...). This is doable with the extracted selector/property names.
3. **Hook engine + script** — link Frida Gum (or a smaller ARM64 hook engine)
   and supply the actual script/offsets. The script is not present as plaintext
   in `laserx`, and the binary you told me to leave alone (`libn7q4.dylib` /
   `GameAssembly.dll`) is where the game-specific side likely lives.

A UI-only dylib is safe to sideload and will not affect gameplay. A dylib that
actually hooks the game needs the Gum layer and a script, and will be subject
to the iOS 26 code-signing behavior above.

## Illustrative script (offsets omitted)

This is the shape the original engine executes, not a recovered cheat script:

```js
const mod = Process.getModuleByName('UnityFramework'); // or the game module
const target = mod.base.add(0x123456);                 // version-specific

Interceptor.attach(target, {
  onEnter(args) {
    this.self = args[0];
    // read/write IL2CPP objects here
  },
  onLeave(retval) {
    // optionally change retval
  }
});
```

Menu messages use the same Frida channel:

```js
send({ type: 'menu', payload: { tabs: [ /* ... */ ] } });
recv('event', msg => { /* apply config change */ });
```

`GLTBridge` receives those messages, builds the UIKit rows, and sends user
changes back with `sendEventKey:value:`.
