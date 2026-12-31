# fhirstack (español) <img src="man/figures/logo.png" align="right" height="120" alt="Logotipo hexagonal de fhirstack" />

**Dice qué versiones de los paquetes FHIR para R se probaron juntas, revisa las que tienes instaladas y las prueba con datos ficticios.**

[English](README.md) · [Seguridad](SECURITY.md) · [Novedades](NEWS.md) · [Hoja de ruta](ROADMAP.md) · [Evidencia técnica](docs/EVIDENCIA.md) · [Licencia MIT](LICENSE.md)

> **Versión de desarrollo 0.0.0.9000; no está en CRAN.** Usa solo datos
> ficticios. No es un servidor FHIR®, ni un validador clínico, ni un instalador
> automático: te muestra los comandos de instalación y tú decides si los ejecutas.

## Índice

- [Qué problema resuelve](#qué-problema-resuelve)
- [Conceptos mínimos](#conceptos-mínimos)
- [Los siete paquetes](#los-siete-paquetes)
- [Instalación](#instalación)
- [Primeros pasos](#primeros-pasos)
- [Cómo leer el diagnóstico de versiones](#cómo-leer-el-diagnóstico-de-versiones)
- [Recorrido completo](#recorrido-completo)
- [Referencia de funciones](#referencia-de-funciones)
- [Formatos de entrada y salida](#formatos-de-entrada-y-salida)
- [Errores frecuentes](#errores-frecuentes)
- [Preguntas frecuentes](#preguntas-frecuentes)
- [Seguridad, privacidad y límites](#seguridad-privacidad-y-límites)
- [Estado y evidencia](#estado-y-evidencia)
- [Desarrollo, citas y licencia](#desarrollo-citas-y-licencia)

## Qué problema resuelve

Imagina que compras las piezas de un mueble por separado. Cada pieza está bien,
pero necesitas saber qué tornillo va con qué tablero. Con siete paquetes en
desarrollo ocurre lo mismo: cada uno cambia a su ritmo y varias revisiones
distintas pueden llevar el mismo número de versión.

fhirstack responde a cuatro preguntas:

1. **¿Qué versiones se probaron juntas?** Las guarda en una lista, el manifiesto.
2. **¿Qué tengo instalado?** Compara tu equipo con esa lista.
3. **¿Qué comandos necesito?** Los escribe para que los revises. No los ejecuta.
4. **¿Funcionan juntos en mi equipo?** Ejecuta una prueba pequeña con datos ficticios.

| Úsalo para | No lo uses para |
|---|---|
| Instalar un conjunto probado y repetible | Procesar tus propios datos: las pruebas no los aceptan |
| Averiguar por qué algo falla en un equipo y en otro no | Demostrar que un sistema es seguro o clínicamente válido |
| Anotar las versiones exactas de un análisis | Actualizar paquetes de forma automática |

Si solo necesitas uno de los paquetes, no hace falta que instales fhirstack.

## Conceptos mínimos

| Término | Qué significa aquí |
|---|---|
| **FHIR R4** | Norma de HL7 para intercambiar datos de salud. R4 es una de sus versiones |
| **Recurso** | Una ficha en JSON: un paciente (`Patient`), una consulta (`Encounter`), una medición (`Observation`) |
| **NDJSON** | Archivo de texto con un recurso JSON en cada línea |
| **ViewDefinition** | Una receta en JSON que dice qué columnas sacar de los recursos |
| **Commit** | Una revisión exacta del código en GitHub. Su nombre es un código de 40 caracteres, también llamado SHA |
| **Fijar una versión** | Pedir un commit concreto, para que todos instalen el mismo código |
| **Manifiesto** | La lista de paquetes, versiones y commits probados juntos |
| **Biblioteca de R** | La carpeta donde R instala paquetes. Puedes tener varias |
| **OMOP CDM** | Un modelo de tablas común para investigación en salud |
| **Checkpoint** | El registro de la última carga terminada. Permite repetirla sin duplicar datos |
| **Rollback** | Volver al estado anterior cuando una carga falla |

## Los siete paquetes

| Paquete | Qué hace | En el manifiesto |
|---|---|---|
| [fhirviews](https://github.com/f-slg/fhirviews) | Lee recursos FHIR y los convierte en tablas | Obligatorio |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construye recursos FHIR a partir de tablas | Obligatorio |
| [fhiretl](https://github.com/f-slg/fhiretl) | Carga los resultados en SQLite sin dejar cargas a medias | Obligatorio |
| [fhircore](https://github.com/f-slg/fhircore) | Reglas comunes sobre versiones, identidades y referencias | Opcional |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Seudonimiza y mide el riesgo. No usar todavía con datos reales | Opcional |
| [fhircdm](https://github.com/f-slg/fhircdm) | Vistas previas de tablas OMOP | Opcional |
| **fhirstack** | Diagnostica las versiones y prueba el conjunto | No se incluye a sí mismo |

«Obligatorio» quiere decir que lo necesita `stack_demo()`. `stack_verify_local()` los usa todos.

```mermaid
flowchart LR
    B["fhirbuild: construir"] --> N["Recursos NDJSON"]
    N --> F["fhirsafe: seudonimizar"]
    N --> O["fhircdm: tablas OMOP de prueba"]
    F --> E["fhiretl: cargar"]
    V["fhirviews: leer y consultar"] --> E
    E --> Q["SQLite en memoria"]
    C["fhircore: identidades"] -.-> N
    S["fhirstack: versiones y prueba"] -.-> B
    S -.-> E
```

## Instalación

Necesitas **R 4.1.0 o posterior**. fhirstack no obliga a instalar ningún otro
paquete. Para las pruebas hacen falta los seis paquetes de la familia, `DBI` y `RSQLite`.

### Paso 1. Prepara una biblioteca aparte

Así no cambias los paquetes que ya usas:

```r
biblioteca <- file.path(path.expand("~"), "R", "fhir-siete-paquetes")
dir.create(biblioteca, recursive = TRUE)
.libPaths(c(biblioteca, .libPaths()))
install.packages(c("remotes", "DBI", "RSQLite"))
```

`.libPaths()` dura solo esa sesión. En cada sesión nueva repite la línea antes
de cargar los paquetes.

### Paso 2. Instala fhirstack en su revisión exacta

```r
remotes::install_github("f-slg/fhirstack@fb5754978fd5cc45a8a9414fb21068506e778566",
                        upgrade = "never")
```

Indica el commit. Las revisiones anteriores fijan otros commits, y algunas instalan
una versión de fhirsafe con fallos graves de privacidad.

### Paso 3. Mira el plan de los otros seis

```r
library(fhirstack)
plan <- stack_install_plan(commands = TRUE)
writeLines(plan$command)
#> remotes::install_version("fhirviews", version = "0.5.1", upgrade = "never")
#> remotes::install_github("f-slg/fhirbuild@688adcf3f4b74baa3fc916af83cb3159dd541e90", upgrade = "never")
#> remotes::install_github("f-slg/fhiretl@499b11e233c09a21c13efea2b0cfe63a7caff3c9", upgrade = "never")
#> remotes::install_github("f-slg/fhircore@c3bb58d919b33a1e81cce231716aa91d72364b65", upgrade = "never")
#> remotes::install_github("f-slg/fhirsafe@3b96ffb74c72e06a7007a0094244c9ce28fc7817", upgrade = "never")
#> remotes::install_github("f-slg/fhircdm@5f1212e9e067aae4b076e709cfcd60110ee93aad", upgrade = "never")
```

| Paquete | Versión | Commit fijado |
|---|---|---|
| fhirviews | 0.5.1 (CRAN) | No tiene: es la versión más antigua probada |
| fhirbuild | 0.1.0.9000 | [`688adcf3f4b74baa3fc916af83cb3159dd541e90`](https://github.com/f-slg/fhirbuild/tree/688adcf3f4b74baa3fc916af83cb3159dd541e90) |
| fhiretl | 0.0.0.9000 | [`499b11e233c09a21c13efea2b0cfe63a7caff3c9`](https://github.com/f-slg/fhiretl/tree/499b11e233c09a21c13efea2b0cfe63a7caff3c9) |
| fhircore | 0.0.0.9000 | [`c3bb58d919b33a1e81cce231716aa91d72364b65`](https://github.com/f-slg/fhircore/tree/c3bb58d919b33a1e81cce231716aa91d72364b65) |
| fhirsafe | 0.1.0.9000 | [`3b96ffb74c72e06a7007a0094244c9ce28fc7817`](https://github.com/f-slg/fhirsafe/tree/3b96ffb74c72e06a7007a0094244c9ce28fc7817) |
| fhircdm | 0.0.1.9000 | [`5f1212e9e067aae4b076e709cfcd60110ee93aad`](https://github.com/f-slg/fhircdm/tree/5f1212e9e067aae4b076e709cfcd60110ee93aad) |

### Paso 4. Instala los seis

Copia los seis comandos uno por uno. O, después de leerlos, ejecútalos en orden:

```r
for (orden in plan$command) eval(parse(text = orden))
```

Respeta el orden: fhirbuild y fhiretl necesitan fhirviews.

| Sistema | Qué puede hacer falta |
|---|---|
| **Windows y macOS** | CRAN suele ofrecer ya compiladas las dependencias con código C o C++ (`V8`, `RSQLite`, `openssl`). Los siete paquetes no tienen código por compilar |
| **Linux** | Si esas dependencias se compilan en tu equipo, en Debian y Ubuntu suelen necesitar `libcurl4-openssl-dev`, `libssl-dev` y `libnode-dev` |

### Paso 5. Comprueba el resultado

Reinicia R, repite `.libPaths()` y ejecuta:

```r
library(fhirstack)
estado <- stack_check()
estado$full_stack_exact
#> [1] TRUE
```

`TRUE` significa que los seis paquetes declaran la versión y el commit del
manifiesto. Con `FALSE`, sigue [cómo leer el diagnóstico](#cómo-leer-el-diagnóstico-de-versiones).

## Primeros pasos

Estas funciones no instalan nada, no abren internet y no cargan los otros paquetes:

```r
library(fhirstack)
manifiesto <- stack_manifest()
manifiesto[, c("package", "version", "required")]
#>     package    version required
#> 1 fhirviews      0.5.1     TRUE
#> 2 fhirbuild 0.1.0.9000     TRUE
#> 3   fhiretl 0.0.0.9000     TRUE
#> 4  fhircore 0.0.0.9000    FALSE
#> 5  fhirsafe 0.1.0.9000    FALSE
#> 6   fhircdm 0.0.1.9000    FALSE
```

```r
stack_status()[, c("package", "installed_version", "status", "ready")]
#>     package installed_version        status ready
#> 1 fhirviews             0.5.1 exact_version  TRUE
#> 2 fhirbuild        0.1.0.9000  exact_commit  TRUE
#> 3   fhiretl        0.0.0.9000  exact_commit  TRUE
#> 4  fhircore        0.0.0.9000  exact_commit  TRUE
#> 5  fhirsafe        0.1.0.9000  exact_commit  TRUE
#> 6   fhircdm        0.0.1.9000  exact_commit  TRUE
```

Esta es la salida con los seis paquetes instalados como en la sección anterior.
Sin ellos verás `missing`.

## Cómo leer el diagnóstico de versiones

`stack_status()` da una fila por paquete. Lee primero `status` y después `action`:

| `status` | Qué significa | `ready` | Qué hacer |
|---|---|---|---|
| `exact_version` | fhirviews tiene la versión 0.5.1 | `TRUE` | Nada |
| `exact_commit` | Un paquete de GitHub declara la versión, el repositorio y el commit fijados | `TRUE` | Nada |
| `newer_version` | fhirviews es posterior a la 0.5.1 | `TRUE` | Sirve, pero no repite exactamente el conjunto probado |
| `missing` | No se encontró en las bibliotecas consultadas. También aparece si R no puede reconocer su `DESCRIPTION` | `FALSE` | Instálalo con el plan o revisa `.libPaths()`. Si la carpeta existe, reinstala el paquete |
| `version_mismatch` | El número de versión es otro | `FALSE` | Instala la versión del plan |
| `commit_mismatch` | La versión coincide, pero el commit o el repositorio no | `FALSE` | Instala el commit del plan |
| `unverified_commit` | La versión coincide, pero falta anotar de qué commit salió | `FALSE` | Normal si instalaste desde una carpeta local. Reinstala desde GitHub si necesitas confirmarlo |
| `invalid_metadata` | R encuentra el paquete, pero su `DESCRIPTION` es incoherente, por ejemplo con un número de versión imposible | `FALSE` | Reinstala el paquete |

Solo fhirviews admite versiones posteriores. Un paquete de GitHub más nuevo que
el fijado sale como `version_mismatch` o `commit_mismatch`.

### Practica con una biblioteca de mentira

Este ejemplo crea archivos `DESCRIPTION` en una carpeta temporal. No instala nada:

```r
falsa <- tempfile("biblioteca-")
dir.create(falsa)
poner <- function(paquete, version, commit = NULL) {
  dir.create(file.path(falsa, paquete), showWarnings = FALSE)
  writeLines(c(paste("Package:", paquete), paste("Version:", version),
               if (length(commit)) c("RemoteUsername: f-slg", paste("RemoteRepo:", paquete),
                                     paste("RemoteSha:", commit))),
             file.path(falsa, paquete, "DESCRIPTION"))
}
sha <- setNames(manifiesto$sha, manifiesto$package)

poner("fhirviews", "0.6.0")                              # posterior a la probada
poner("fhirbuild", "0.1.0.9000", sha[["fhirbuild"]])     # exacto
poner("fhiretl", "0.0.0.9000")                           # instalado desde una carpeta
poner("fhircore", "0.0.0.9000", strrep("0", 40))         # otro commit
poner("fhirsafe", "9.0.0", sha[["fhirsafe"]])            # otra versión
                                                         # fhircdm no está
prueba <- stack_status(falsa)
prueba[, c("package", "installed_version", "status", "ready")]
#>     package installed_version            status ready
#> 1 fhirviews             0.6.0     newer_version  TRUE
#> 2 fhirbuild        0.1.0.9000      exact_commit  TRUE
#> 3   fhiretl        0.0.0.9000 unverified_commit FALSE
#> 4  fhircore        0.0.0.9000   commit_mismatch FALSE
#> 5  fhirsafe             9.0.0  version_mismatch FALSE
#> 6   fhircdm              <NA>           missing FALSE
prueba$action[prueba$package == "fhiretl"]
#> [1] "Reinstall the pinned GitHub commit with recorded remote metadata."

poner("fhircdm", "999999999999999.1")                    # número de versión imposible
stack_status(falsa)$status[6]
#> [1] "invalid_metadata"
poner("fhircdm", "sin-version")                          # R ni siquiera lo reconoce
stack_status(falsa)$status[6]
#> [1] "missing"
```

`stack_check()` resume la tabla en cuatro respuestas:

| Elemento | Pregunta que responde |
|---|---|
| `baseline_ready` | ¿Los tres obligatorios están listos? |
| `full_stack_ready` | ¿Los seis están listos? |
| `baseline_exact` | ¿Los tres obligatorios son exactamente los del manifiesto? |
| `full_stack_exact` | ¿Los seis son exactamente los del manifiesto? |

```r
poner("fhiretl", "0.0.0.9000", sha[["fhiretl"]])         # se corrige fhiretl
r <- stack_check(falsa)
unlist(r[c("baseline_ready", "full_stack_ready", "baseline_exact", "full_stack_exact")])
#>   baseline_ready full_stack_ready   baseline_exact full_stack_exact 
#>             TRUE            FALSE            FALSE            FALSE
unlink(falsa, recursive = TRUE)
```

Los tres obligatorios están listos (`baseline_ready`), pero no son exactos
porque fhirviews es posterior. Para repetir un resultado, exige `*_exact`. Para
trabajar, puede bastar con `*_ready`.

El diagnóstico lee lo que cada paquete **declara**. No comprueba criptográficamente su contenido.

## Recorrido completo

### Paso 1. La demostración con tres paquetes

`stack_demo()` sin argumentos solo cuenta qué haría:

```r
stack_demo()$stages
#> [1] "Construct two synthetic Patient resources"      
#> [2] "Check resource identity graph"                  
#> [3] "Write temporary NDJSON"                         
#> [4] "Project a ViewDefinition into in-memory SQLite" 
#> [5] "Verify committed snapshot and idempotent repeat"
```

Con `run = TRUE` lo ejecuta. Exige que `baseline_ready` sea `TRUE`:

```r
demo <- stack_demo(run = TRUE)
demo[c("status", "first", "repeated", "rows", "remote_writes")]
#> $status
#> [1] "verified_synthetic"
#> 
#> $first
#> [1] "committed"
#> 
#> $repeated
#> [1] "unchanged"
#> 
#> $rows
#>              id
#> 1 stack-demo-p1
#> 2 stack-demo-p2
#> 
#> $remote_writes
#> [1] FALSE
```

Qué ocurrió:

1. fhirbuild creó dos pacientes ficticios y los guardó en un NDJSON temporal.
2. fhiretl y fhirviews sacaron la columna `id` y la cargaron en SQLite en memoria.
3. La primera carga se guardó (`committed`). La segunda, idéntica, no cambió nada (`unchanged`).
4. Al terminar se borró el archivo y se cerró la base.

```r
demo$checkpoint[c("table", "resources", "rows", "fhirviews_version", "fhiretl_version")]
#> $table
#> [1] "patients"
#> 
#> $resources
#> [1] 2
#> 
#> $rows
#> [1] 2
#> 
#> $fhirviews_version
#> [1] "0.5.1"
#> 
#> $fhiretl_version
#> [1] "0.0.0.9000"
```

`checkpoint` es el registro de la carga. Guarda también huellas SHA-256 de los
datos y de la vista, la zona horaria y la hora.

### Paso 2. La prueba con los siete paquetes

Primero, el plan:

```r
plan_local <- stack_verify_local()
plan_local$prerequisites
#> [1] "fhirviews" "fhirbuild" "fhiretl"   "fhircore"  "fhirsafe"  "fhircdm"   "DBI"      
#> [8] "RSQLite"
plan_local$stages
#> [1] "Build a linked synthetic Patient, Encounter and Observation"       
#> [2] "Compare resource identities and references after NDJSON round-trip"
#> [3] "Check three related synthetic OMOP table previews"                 
#> [4] "Pseudonymize resources and check the same links in SQLite"         
#> [5] "Verify replay and rollback after a checkpoint write failure"       
#> [6] "Retry the changed measurement and reject malformed input"
```

Después, la prueba. Tarda unos segundos y no necesita internet:

```r
resultado <- stack_verify_local(run = TRUE)
resultado$status
#> [1] "verified_local"
resultado$resources
#> [1] 3
resultado$references
#> [1] 3
resultado$cdm_rows
#>           PERSON VISIT_OCCURRENCE      MEASUREMENT 
#>                1                1                1
str(resultado$sqlite)
#> List of 5
#>  $ first         : chr "committed"
#>  $ repeated      : chr "unchanged"
#>  $ rows          : int 1
#>  $ rollback      : logi TRUE
#>  $ input_rejected: logi TRUE
```

| Resultado | Qué se comprobó |
|---|---|
| `resources = 3`, `references = 3` | Un paciente, una consulta y una observación, con tres enlaces que sobreviven al guardar y leer el NDJSON |
| `cdm_rows` | fhircdm da una fila en cada una de tres tablas OMOP de prueba, con claves que coinciden |
| `sqlite$first` | Los recursos, ya seudonimizados por fhirsafe, se cargan con el valor 12 |
| `sqlite$repeated` | Repetir la carga no duplica ni cambia nada |
| `sqlite$rollback` | Se provoca un fallo al cambiar 12 por 13. La base conserva el 12. Sin el fallo, el 13 se guarda |
| `sqlite$input_rejected` | Una línea de JSON dañada se rechaza y el 13 queda intacto |

### Paso 3. Une los dos resultados

`verified_local` dice que esas operaciones funcionan. No dice que las versiones
sean las fijadas. Eso está en `metadata`:

```r
resultado$metadata$full_stack_exact
#> [1] TRUE
resultado$metadata$status[, c("package", "installed_version", "status")]
#>     package installed_version        status
#> 1 fhirviews             0.5.1 exact_version
#> 2 fhirbuild        0.1.0.9000  exact_commit
#> 3   fhiretl        0.0.0.9000  exact_commit
#> 4  fhircore        0.0.0.9000  exact_commit
#> 5  fhirsafe        0.1.0.9000  exact_commit
#> 6   fhircdm        0.0.1.9000  exact_commit
```

| Prueba local | `full_stack_exact` | Lectura |
|---|---|---|
| Pasa | `TRUE` | Funciona y declara el conjunto fijado |
| Pasa | `FALSE` | Funciona, pero con otras versiones o sin commit anotado |
| Falla | `TRUE` | Revisa el sistema y las dependencias. Informa del error |
| Falla | `FALSE` | Instala primero las versiones del plan |

## Referencia de funciones

El paquete exporta seis funciones.

| Función | Para qué sirve | ¿Cambia algo en tu equipo? |
|---|---|---|
| [`stack_manifest()`](#stack_manifest) | Muestra el conjunto probado | No |
| [`stack_status()`](#stack_status) | Compara lo instalado, paquete por paquete | No |
| [`stack_check()`](#stack_check) | Resume si el conjunto está listo | No |
| [`stack_install_plan()`](#stack_install_plan) | Escribe los comandos de instalación | No los ejecuta |
| [`stack_demo()`](#stack_demo) | Prueba tres paquetes con dos pacientes ficticios | Con `run = TRUE`, un archivo temporal que se borra |
| [`stack_verify_local()`](#stack_verify_local) | Prueba los siete con tres recursos ficticios | Con `run = TRUE`, archivos temporales que se borran |

### stack_manifest()

Sin argumentos. Devuelve una tabla de seis filas:

| Columna | Contenido |
|---|---|
| `package`, `role` | Nombre y función del paquete |
| `source` | `cran` o `github` |
| `version` | Versión probada. En fhirviews, la más antigua probada |
| `sha` | Commit fijado. `NA` en fhirviews |
| `repository` | Dirección en GitHub |
| `required` | `TRUE` en los que necesita `stack_demo()` |

```r
manifiesto[manifiesto$package == "fhirbuild", c("role", "source", "sha")]
#>                               role source                                      sha
#> 2 Resource construction and graphs github 688adcf3f4b74baa3fc916af83cb3159dd541e90
```

### stack_status()

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `lib.loc` | Carpetas de bibliotecas de R, en orden de búsqueda | `.libPaths()` |

Devuelve una fila por paquete con `package`, `required`, `source`,
`target_version`, `target_sha`, `installed_version`, `installed_sha`, `status`,
`ready` y `action`. Solo lee archivos `DESCRIPTION`.

```r
stack_status(tempdir())$status       # carpeta sin paquetes
#> [1] "missing" "missing" "missing" "missing" "missing" "missing"
```

### stack_check()

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `lib.loc` | Carpetas de bibliotecas de R | `.libPaths()` |
| `strict` | `TRUE` se detiene con un error si falta algún paquete obligatorio | `FALSE` |

Devuelve una lista con `baseline_ready`, `full_stack_ready`, `profile`, `status`
(la tabla), `baseline_exact` y `full_stack_exact`. Usa `strict = TRUE` al principio de
un guion para no seguir con un conjunto incorrecto:

```r
invisible(stack_check(strict = TRUE))          # no dice nada: todo listo
tryCatch(stack_check(tempdir(), strict = TRUE),
         error = function(e) writeLines(strwrap(conditionMessage(e), 80)))
#> Baseline not ready: fhirviews, fhirbuild, fhiretl - inspect stack_status() and
#> stack_install_plan().
```

`strict` mira `baseline_ready`, no la exactitud. Para exigirla:

```r
stopifnot(stack_check()$full_stack_exact)
```

### stack_install_plan()

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `commands` | `TRUE` añade la columna `command` con el comando como texto | `FALSE` |

Devuelve una tabla con `package`, `source`, `version`, `sha`, `repository`,
`required` y `action`. **Nunca ejecuta los comandos.**

```r
stack_install_plan()[, c("package", "action")]
#>     package                       action
#> 1 fhirviews   Install exact CRAN version
#> 2 fhirbuild Install pinned GitHub commit
#> 3   fhiretl Install pinned GitHub commit
#> 4  fhircore Install pinned GitHub commit
#> 5  fhirsafe Install pinned GitHub commit
#> 6   fhircdm Install pinned GitHub commit
```

### stack_demo()

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `run` | `FALSE` devuelve el plan; `TRUE` ejecuta la prueba | `FALSE` |

Necesita fhirviews, fhirbuild, fhiretl, `DBI` y `RSQLite`. **Exige** los commits
fijados de fhirbuild y fhiretl. Una instalación desde una carpeta local no sirve:
usa `stack_verify_local()`.

Devuelve, si se ejecuta, `status` (`"verified_synthetic"`), `first`, `repeated`,
`rows`, `checkpoint` y `remote_writes`. Si algo no coincide, se detiene con un error.

### stack_verify_local()

| Argumento | Qué acepta | Por defecto |
|---|---|---|
| `run` | `FALSE` devuelve el plan; `TRUE` ejecuta la prueba | `FALSE` |

Necesita los seis paquetes, `DBI` y `RSQLite`. **No exige** los commits fijados:
los informa en `metadata`. No acepta tus datos.

Devuelve, si se ejecuta, `status` (`"verified_local"`), `resources`, `references`,
`cdm_rows`, `sqlite`, `metadata` y `remote_writes`. No incluye la clave ni los seudónimos.

| | `stack_demo()` | `stack_verify_local()` |
|---|---|---|
| Paquetes de la familia | fhirstack y los 3 obligatorios | Los 7 |
| Recursos ficticios | 2 pacientes | 1 paciente, 1 consulta, 1 observación |
| Exige commits fijados | Sí | No, los informa |
| Prueba enlaces, seudónimos y OMOP | No | Sí |
| Prueba un fallo a mitad de carga | No | Sí |

## Formatos de entrada y salida

fhirstack no recibe archivos tuyos. Sus resultados son tablas y listas de R. Puedes
guardar el diagnóstico junto a un análisis:

```r
archivo <- tempfile(fileext = ".csv")
write.csv(stack_status()[, c("package", "installed_version", "installed_sha", "status")],
          archivo, row.names = FALSE)
cat(readLines(archivo), sep = "\n")
#> "package","installed_version","installed_sha","status"
#> "fhirviews","0.5.1",NA,"exact_version"
#> "fhirbuild","0.1.0.9000","688adcf3f4b74baa3fc916af83cb3159dd541e90","exact_commit"
#> "fhiretl","0.0.0.9000","499b11e233c09a21c13efea2b0cfe63a7caff3c9","exact_commit"
#> "fhircore","0.0.0.9000","c3bb58d919b33a1e81cce231716aa91d72364b65","exact_commit"
#> "fhirsafe","0.1.0.9000","3b96ffb74c72e06a7007a0094244c9ce28fc7817","exact_commit"
#> "fhircdm","0.0.1.9000","5f1212e9e067aae4b076e709cfcd60110ee93aad","exact_commit"
unlink(archivo)
```

La vista que usa `stack_demo()` es un archivo del paquete:

```r
cat(readLines(system.file("extdata", "patient-id-view.json", package = "fhirstack")), sep = "\n")
#> {
#>   "resourceType": "ViewDefinition",
#>   "name": "fhirstack_synthetic_patient_ids",
#>   "status": "active",
#>   "resource": "Patient",
#>   "select": [
#>     {"column":[{"name":"id","path":"getResourceKey()","type":"id"}]}
#>   ]
#> }
```

## Errores frecuentes

Los mensajes están en inglés, tal como salen en R.

| Mensaje | Causa | Solución |
|---|---|---|
| `Baseline not ready: fhirbuild, fhiretl - inspect stack_status() and stack_install_plan().` | Esos paquetes faltan, tienen otro commit o se instalaron desde una carpeta | Mira la columna `action` de `stack_status()`. Si son instalaciones locales, usa `stack_verify_local()` |
| `Missing local packages: fhircore, DBI` (con los nombres que falten) | La prueba no los encuentra | Instálalos y revisa `.libPaths()` |
| `Restart R with the selected library before running the example.` | Ya habías cargado una copia de un paquete desde otra biblioteca | Reinicia R, pon `.libPaths()` primero y no cargues otros paquetes antes |
| `run must be TRUE or FALSE.` | `run` recibió otra cosa, como `1` o `NA` | Usa `TRUE` o `FALSE` |
| `strict must be TRUE or FALSE.` | Lo mismo en `stack_check()` | Usa `TRUE` o `FALSE` |
| `commands must be TRUE or FALSE.` | Lo mismo en `stack_install_plan()` | Usa `TRUE` o `FALSE` |
| `lib.loc must be a nonempty character vector of library directories.` | `lib.loc` está vacío o no es texto | Pasa una o más carpetas |

Si `stack_verify_local(run = TRUE)` se detiene con un mensaje que termina en
`is not TRUE` o `are not all TRUE`, una comprobación interna no se cumplió. Copia el mensaje y la tabla de
`stack_status()` en una [incidencia](https://github.com/f-slg/fhirstack/issues).

## Preguntas frecuentes

**¿Instala los paquetes por mí?** No. Escribe los comandos y tú los ejecutas.

**Instalé desde una carpeta y sale `unverified_commit`. ¿Está mal?** No tiene por qué. R no anota
el commit en ese caso. `stack_verify_local()` sigue funcionando.

**¿Por qué fhirviews acepta versiones posteriores y los demás no?** Está en CRAN con
versiones numeradas. En los otros, varias revisiones distintas comparten el mismo número,
así que solo el commit las distingue.

**¿Qué diferencia hay entre `ready` y `exact`?** `ready` admite un fhirviews posterior. `exact`, no.

**¿Por qué fhirstack no aparece en su propia tabla?** El manifiesto lista los otros seis.
Consulta su versión con `packageVersion("fhirstack")`.

**¿Usa internet?** Las seis funciones no. Los comandos del plan sí, cuando tú los ejecutas.

**¿Puedo probar mis propios archivos?** Con este paquete no. Usa fhirviews y fhiretl, y solo con datos ficticios.

**¿Que pase la prueba significa que puedo usarlo en un hospital?** No. Prueba tres recursos ficticios en un equipo.

## Seguridad, privacidad y límites

- Las pruebas usan identificadores ficticios, archivos temporales y una base en memoria.
- `verified_local` y `verified_synthetic` cubren solo las operaciones descritas aquí.
- El diagnóstico lee lo que declara cada paquete. Un paquete alterado podría declarar el commit correcto.
- El manifiesto no fija las versiones de `V8`, `RSQLite`, `jsonlite` ni otras dependencias de CRAN.
- Las tablas OMOP son vistas previas con vocabulario inventado, no una base completa.
- fhirsafe tiene [fallos conocidos](https://github.com/f-slg/fhirsafe#readme). Esta prueba no los detecta ni demuestra anonimato.
- No valida perfiles FHIR, terminología ni significado clínico. No hay certificación ni aval de HL7, OHDSI u otra institución.

No publiques datos de pacientes, credenciales ni bases en las incidencias. Para informar de una
vulnerabilidad, sigue [SECURITY.md](SECURITY.md).

## Estado y evidencia

| | |
|---|---|
| Versión | 0.0.0.9000, en desarrollo |
| CRAN | No está |
| Perfil | `development-r4-baseline` (FHIR R4) |
| Fecha de los commits fijados | 30 de diciembre de 2026 |
| Uso con datos reales | No recomendado |

[docs/EVIDENCIA.md](docs/EVIDENCIA.md) conserva las pruebas anteriores: versiones propuestas y
congeladas, ejecuciones de CI, commits de otras ramas, medidas de tiempo, validadores externos y
resultados desfavorables. Muchas funciones que cita (`stack_release_*`, `stack_partition_preview()`)
**no existen en esta rama**.

## Desarrollo, citas y licencia

Clona el repositorio y, desde la carpeta que lo contiene, ejecuta:

```sh
R CMD build fhirstack
R CMD check --no-manual fhirstack_0.0.0.9000.tar.gz
```

Las pruebas normales no necesitan los otros paquetes. Para incluir las de integración, instala los
seis y define `FHIRSTACK_RUN_INTEGRATION=true` (usa `stack_demo()`) y `FHIRSTACK_VERIFY_LOCAL=true`
(usa `stack_verify_local()`).

Hay además una prueba amplia y opcional. Necesita la revisión de desarrollo de
[fhirviews `016e58e7`](https://github.com/f-slg/fhirviews/tree/016e58e76aefceccc8623648dcc5727f81ed4320),
los commits fijados y su archivo de ejemplos. Desde la carpeta de fhirstack:

```sh
Rscript --vanilla data-raw/verify-r4-snapshots.R ../fhirviews/tests/testthat/ejemplos-r4.ndjson.gz
```

```text
139 normalized examples and 8 synthetic resources.
147 rows across 143 independent SQLite tables. All replays unchanged.
```

Cada tabla tiene su propia transacción. La prueba cubre identidades y versiones, no la validez clínica.

Para contribuir, lee [CONTRIBUTING.md](CONTRIBUTING.md). Para citarlo, usa `citation("fhirstack")` e
indica el commit y el año. Autor: Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).

Licencia MIT del código original. HL7® y FHIR® son marcas registradas de Health Level Seven
International. Trabajo independiente, sin aval oficial HL7, OHDSI o institucional.
