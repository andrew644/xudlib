# xudlib design · §8 Door 2 — the Vulkan 1.3 backend: floor and entry points

> Split design document. Index, rulings and the §-map: [DESIGN.md](../DESIGN.md). This file holds **§8 – §8.2b**.

## 8. Door 2 — the Vulkan 1.3 backend

### 8.1 Floor and required pieces

`VK_API_VERSION_1_3` and nothing lower. Required device extensions: `VK_KHR_swapchain`.
Required instance extensions: whatever the surface demands (`glfwGetRequiredInstanceExtensions`).
Assumed-present 1.3 core and used unconditionally: **dynamic rendering**, **synchronization2**,
`VK_KHR_maintenance4/5`, `VK_KHR_copy_commands2`, subgroup operations, `shaderInt16`.
Optionally enabled when advertised: `VK_KHR_present_wait`, `VK_EXT_swapchain_maintenance1`,
`VK_EXT_private_data`, `VK_KHR_descriptor_buffer` (much later, `[Q-14]`).

### 8.2 Entry points: loaded tables, from the first commit

Under R2 the function-pointer item (L-3) lands in M0, so there is no reason to call through the
loader's trampolines and no reason to write a shim farm either. The design is the boring, correct
one:

- `src/vk/fns.dux` declares one Dux `fn` type per entry point the engine uses, and a
  `InstanceFns` / `DeviceFns` record holding them.
- `vkGetInstanceProcAddr` is the only symbol the program links against (`#[c_link("vulkan")]`),
  plus `vkCreateInstance` and the four enumeration/instance calls needed before it can be called —
  the same bootstrap volk performs, in about thirty lines.
- Instance-level functions are loaded after `vkCreateInstance`; device-level ones after
  `vkCreateDevice`, from `vkGetDeviceProcAddr`, which is what removes the loader's per-call
  dispatch through the instance.
- Every door-2 call takes the table (or the `Gfx` that owns it) explicitly, so a second device in
  one process — which the test harness wants for the multi-adapter case — is a second table and not
  a refactor.
- A missing entry point is `Error::Unsupported(name)` at load time, never a null dereference at
  draw time: the table constructor is the one place that decides what the engine can do.

`§15 L-13` is the one thing that still bites here: the handle typedefs cross as values, not types,
so the table's fields are typed with Dux signatures written by hand rather than spelled from the
header. That is a maintenance burden with a known end — it is the same list of names, and a
test (§13.2) diffs it against `cimports`' output so a renamed entry point is a failing build rather
than a segfault.

### 8.2b The Dux ↔ Vulkan spelling that works today

The instance probe is the first program anyone will write, so the spelling is recorded here. It
compiles and runs against llvmpipe on this box:

```dux
#[c_include("vulkan/vulkan.h")]
#[c_link("vulkan")]
mod vk;
import "std/c";

fn probe() {
    app := vk.VkApplicationInfo { sType: 1,                 // VK_STRUCTURE_TYPE_APPLICATION_INFO
        pApplicationName: c"xudlib",
        apiVersion: 4206592,                                // VK_API_VERSION_1_3; see L-13
    }
    pa := &app                                              // bind, then cast: `&x as T` is &(x as T)
    info := vk.VkInstanceCreateInfo { sType: 1,
        pNext: 0 as rawptr,                                 // a `const void*` field is a plain rawptr
        pApplicationInfo: Some(pa as rawptr),                // a `const T*` field is Option<rawptr>
    }
    pi := &info
    inst: rawptr = 0 as rawptr                    // handles cross as plain `rawptr` values (L-13)
    pin := &inst
    r := vk.vkCreateInstance(Some(pi), None, pin)  // in-params Option<*T>, NULL is None
    count: u32 = 0
    pc := &count
    vk.vkEnumeratePhysicalDevices(inst, pc, None)            // two-call enumerate, second call fills
    dev0: rawptr = 0
    vk.vkEnumeratePhysicalDevices(inst, pc, Some(&dev0))
    props := vk.VkPhysicalDeviceProperties {}
    vk.vkGetPhysicalDeviceProperties(dev0, &props)           // this one is *T, not Option<*T>
    match c.to_string(Some(&props.deviceName[0])) {          // a char[256] field: index 0, then std/c
        Some(name) => println($"device={name} type={props.deviceType} api={props.apiVersion}"),
        None => println("name unreadable"),
    }
    vk.vkDestroyInstance(inst, None)
}
```

Six rules fell out of it, and `src/vk/` encodes all six so no one rediscovers them:

| Situation | Spelling |
|---|---|
| `const void *pNext` field | `0 as rawptr`, or `Some(p as rawptr)` when there is a chain |
| `const VkXxx *pFoo` field | `Option<rawptr>` → `Some(&x as rawptr)` |
| `VkXxx *` out-parameter of a function | `Option<*VkXxx>` → `Some(&x)`; but check the header: some are plain `*T` |
| A handle (`VkInstance`, `VkDevice`, …) | `rawptr` — the typedef crosses as a *value*, so `new(vk.VkInstance)` and `make(vk.VkPhysicalDevice, 1)` are both errors (L-13); an out-parameter handle is `*rawptr` |
| A `char[N]` field (`deviceName`) | `&props.deviceName[0]` then `std/c.to_string` |
| A structure with a union anywhere in it | not available until M0 (L-2) — there is no Dux spelling for it today |

