"""Aplica la marca Nexcera (nombre, icono, servidor y clave) antes de compilar.
Se ejecuta en el flujo de GitHub Actions 'Nexcera - Windows'. Los datos están en nexcera/marca.json."""
import json, re, shutil, sys
from pathlib import Path

root = Path(__file__).resolve().parent.parent
m = json.loads((root / "nexcera/marca.json").read_text(encoding="utf-8"))

def patch(path, pattern, repl):
    p = root / path
    text = p.read_text(encoding="utf-8")
    new, n = re.subn(pattern, repl, text)
    if n == 0:
        sys.exit(f"ERROR: no encontré el patrón en {path}: {pattern}")
    p.write_text(new, encoding="utf-8")
    print(f"ok  {path}  ({n} cambio/s)")

def q(s):  # texto seguro dentro de comillas de Rust/RC
    return s.replace("\\", "\\\\").replace('"', '\\"')

cfg = "libs/hbb_common/src/config.rs"
patch(cfg, r'(APP_NAME: RwLock<String> = RwLock::new\(")RustDesk(")', rf'\g<1>{q(m["nombre"])}\g<2>')
patch(cfg, r'pub const RENDEZVOUS_SERVERS: &\[&str\] = &\[[^\]]*\];',
      f'pub const RENDEZVOUS_SERVERS: &[&str] = &["{q(m["servidor"])}"];')
patch(cfg, r'pub const RS_PUB_KEY: &str = "[^"]*";', f'pub const RS_PUB_KEY: &str = "{q(m["clave"])}";')

rc = "flutter/windows/runner/Runner.rc"
patch(rc, r'(VALUE "CompanyName", )"[^"]*"', rf'\g<1>"{q(m["empresa"])}"')
patch(rc, r'(VALUE "FileDescription", )"[^"]*"', rf'\g<1>"{q(m["descripcion"])}"')
patch(rc, r'(VALUE "ProductName", )"[^"]*"', rf'\g<1>"{q(m["nombre"])}"')
patch(rc, r'(VALUE "LegalCopyright", )"[^"]*"', rf'\g<1>"Basado en RustDesk (AGPL-3.0). {q(m["empresa"])}"')

port = "libs/portable/Cargo.toml"  # propiedades del instalador (.exe que se descarga)
patch(port, r'(\nLegalCopyright = )"[^"]*"', rf'\g<1>"Basado en RustDesk (AGPL-3.0). {q(m["empresa"])}"')
patch(port, r'(\nProductName = )"[^"]*"', rf'\g<1>"{q(m["nombre"])}"')
patch(port, r'(\nFileDescription = )"[^"]*"', rf'\g<1>"{q(m["descripcion"])}"')

# El servidor propio va incluido en el programa: no mostrar "configure su propio servidor"
patch("src/common.rs", r'(pub fn using_public_server\(\) -> bool \{\n)\s*crate::get_custom_rendezvous_server\(get_option\("custom-rendezvous-server"\)\)\.is_empty\(\)',
      r'\g<1>    false')

ico = root / "nexcera/iconos"
copias = {
    "icon.png": ["res/icon.png", "res/mac-icon.png"],
    "32x32.png": ["res/32x32.png"], "64x64.png": ["res/64x64.png"],
    "128x128.png": ["res/128x128.png"], "128x128@2x.png": ["res/128x128@2x.png"],
    "icon.ico": ["res/icon.ico", "flutter/windows/runner/resources/app_icon.ico"],
    "tray-icon.ico": ["res/tray-icon.ico"],
    "icon.svg": ["flutter/assets/icon.svg"],
}
for src, dests in copias.items():
    for d in dests:
        shutil.copyfile(ico / src, root / d)
        print(f"ok  {d}")
print("Marca aplicada:", m["nombre"])
