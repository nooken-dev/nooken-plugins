extends RefCounted
## Run the same static Builder contribution in the native game and Web preview.

const MODULE := "res://plugins/external/christmas/builder.wasm"

static func describe(event: String) -> String:
    var module := FileAccess.get_file_as_bytes(MODULE)
    if module.is_empty(): return ""
    if OS.has_feature("web"):
        var output: Variant = JavaScriptBridge.eval("""
            (() => {
                try {
                    const bytes = Uint8Array.from(atob(%s), byte => byte.charCodeAt(0));
                    const guest = new WebAssembly.Instance(new WebAssembly.Module(bytes)).exports;
                    const input = new TextEncoder().encode(%s);
                    const address = guest.nooken_alloc(input.length);
                    new Uint8Array(guest.memory.buffer, address, input.length).set(input);
                    const result = guest.nooken_event(address, input.length);
                    const length = Number(result & 0xffffffffn);
                    const offset = Number(result >> 32n);
                    return new TextDecoder().decode(new Uint8Array(guest.memory.buffer, offset, length));
                } catch (error) {
                    console.error("Christmas Builder contribution", error);
                    return "";
                }
            })()
        """ % [JSON.stringify(Marshalls.raw_to_base64(module)), JSON.stringify(event)])
        return output if output is String else ""
    if not ClassDB.class_exists("NookenPluginRuntime"): return ""
    var runtime: RefCounted = ClassDB.instantiate("NookenPluginRuntime")
    return runtime.describe_bundled(module, event)
