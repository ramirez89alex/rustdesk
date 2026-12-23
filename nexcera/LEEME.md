# Nexcera (basado en RustDesk)

Versión personalizada de RustDesk para Grupo Puro.

- `marca.json`: nombre, empresa, servidor y clave pública del servidor.
- `iconos/`: iconos del programa.
- `aplicar_marca.py`: aplica lo anterior al código antes de compilar.
- `.github/workflows/nexcera-windows.yml`: compila el instalador de Windows.

Se compila solo al subir cambios a la rama `nexcera`. También a mano: pestaña **Actions** → **Nexcera - Windows** → **Run workflow**.
El instalador queda en **Releases** (y como artefacto de la ejecución).

Licencia: AGPL-3.0, igual que RustDesk. Este código debe permanecer público.
