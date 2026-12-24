<div align="center">

<h1><code>magic-mismatch</code></h1>
<p><strong>Detector local de discrepancias entre extension y firma real (magic bytes).</strong></p>
<p>Bash (Linux / Git Bash) · PowerShell nativo (Windows) · 100% local</p>

![Bash](https://img.shields.io/badge/Shell-Bash-4EAA25?style=flat-square&logo=gnubash&logoColor=white)
![PowerShell](https://img.shields.io/badge/Shell-PowerShell-5391FE?style=flat-square&logo=powershell&logoColor=white)
![Platform](https://img.shields.io/badge/OS-Linux%20%7C%20Windows%20%7C%20Git%20Bash-0078D6?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-181717?style=flat-square)

</div>

---

## Que hace `magic-mismatch`

Compara la extension declarada de un archivo con los primeros bytes de su cabecera en disco para localizar ficheros camuflados (por ejemplo, binarios o scripts renombrados como `.txt`, `.pdf` o `.jpg`) sin ejecutarlos ni cargarlos completos en memoria.

* **Linux / Git Bash (`magic-mismatch.sh`):** lee cabeceras con `od` y escanea archivos o carpetas (con soporte recursivo).
* **Windows (`windows/magic-mismatch.ps1`):** lee los primeros bytes mediante `[System.IO.File]::OpenRead` y enumera rutas en local.
* **Contrato uniforme:** modo silencioso (`-q` / `-Quiet`) y codigos de salida `0` (`OK`), `1` (error) y `2` (`WARN` / discrepancia).

> **Nota defensiva:** el analisis de cabeceras detecta contradicciones evidentes, no sustituye a un analisis profundo ni garantiza ausencia de amenazas.

---

## Estructura del repositorio

~~~text
magic-mismatch/
├── magic-mismatch.sh              # CLI en Bash (Linux / Git Bash)
├── windows/
│   └── magic-mismatch.ps1         # CLI nativo en PowerShell
├── .gitignore
└── README.md
~~~

---

## Requisitos

* **Bash (`magic-mismatch.sh`):** Bash en Linux o Git Bash con `od` disponible.
* **PowerShell (`windows/magic-mismatch.ps1`):** Windows PowerShell 5.1 o PowerShell 7+ con acceso a `System.IO`.

---

## Instalacion y uso

### Linux / Git Bash

~~~bash
git clone https://github.com/Fernandez-Nico/magic-mismatch.git
cd magic-mismatch
chmod +x magic-mismatch.sh

# Auditar un directorio
./magic-mismatch.sh /ruta/a/carpeta

# Escaneo recursivo en modo silencioso
./magic-mismatch.sh -r -q /ruta/a/carpeta
~~~

### Windows (PowerShell)

~~~powershell
git clone https://github.com/Fernandez-Nico/magic-mismatch.git
cd magic-mismatch

# Ayuda
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\magic-mismatch.ps1 -Help

# Auditar un directorio
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\magic-mismatch.ps1 C:\ruta\a\carpeta

# Escaneo recursivo en modo silencioso
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\windows\magic-mismatch.ps1 -Recursive -Quiet C:\ruta\a\carpeta
~~~

> Desde **Git Bash**, usa barras normales en `-File ./windows/magic-mismatch.ps1` y convierte rutas con `$(cygpath -w "$PWD/carpeta")`.

---

## Opciones y codigos de salida

| Bash (`magic-mismatch.sh`) | PowerShell (`windows/magic-mismatch.ps1`) | Descripcion |
| :--- | :--- | :--- |
| `-r`, `--recursive` | `-Recursive` | Incluye subdirectorios. |
| `-q`, `--quiet` | `-Quiet` | Salida minima (`OK` / `WARN`). |
| `-h`, `--help` | `-Help` | Muestra la ayuda. |
| `exit 0` | `exit 0` | Sin discrepancias. |
| `exit 1` | `exit 1` | Error de uso o ruta invalida/inaccesible. |
| `exit 2` | `exit 2` | Discrepancia detectada. |

---

## Licencia

Distribuido bajo la licencia **MIT**.
