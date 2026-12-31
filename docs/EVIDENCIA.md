# fhirstack: evidencia técnica

[Volver al README](../README.es.md) · [English](EVIDENCE.md)

Este documento tiene dos partes. La primera anota las comprobaciones hechas al escribir el README
actual. La segunda conserva íntegro el texto técnico que el README tuvo hasta el commit `c203025`.

## Comprobaciones de la versión 0.1.0

Hechas el 31 de diciembre de 2026 en un solo equipo (Ubuntu Linux, R 4.5.2). La tabla siguiente corresponde a la 0.0.0.9000.

| Comprobación | Resultado |
|---|---|
| Los seis paquetes instalados con `stack_install_plan()` en una biblioteca nueva | `full_stack_exact` es `TRUE` |
| `stack_demo(run = TRUE)` y `stack_verify_local(run = TRUE)` con esa biblioteca | `verified_synthetic` y `verified_local` |
| `data-raw/verify-r4-snapshots.R` con fhirviews `3a61359b` | 147 filas, 143 tablas, todas las repeticiones sin cambios |
| `R CMD check --as-cran` | 1 nota: paquete nuevo |

## Comprobaciones del 31 de diciembre de 2026

Se hicieron en un solo equipo: Ubuntu Linux con R 4.5.2. No sustituyen a las pruebas en Windows o macOS.

| Comprobación | Resultado |
|---|---|
| Los siete paquetes instalados con los comandos del README, en una biblioteca nueva | `full_stack_exact` es `TRUE` |
| `stack_demo(run = TRUE)` con esa biblioteca | `verified_synthetic` |
| `stack_verify_local(run = TRUE)` con esa biblioteca (fhirviews 0.5.1) | `verified_local` |
| Los mismos siete paquetes instalados desde carpetas locales, con fhirviews 0.6.0.9000 (`2772092f`) | `stack_verify_local()` pasa. `stack_demo()` se detiene porque falta el commit anotado, como se espera |
| `data-raw/verify-r4-snapshots.R` con esa segunda biblioteca | 139 ejemplos normalizados, 8 recursos sintéticos, 147 filas, 143 tablas y todas las repeticiones sin cambios. Unos 11 segundos |

Límite observado: si un `DESCRIPTION` instalado no tiene una versión válida o nombra otro paquete,
`stack_status()` informa `missing` y no `invalid_metadata`, porque R no reconoce el paquete.

---

# Texto técnico anterior

El texto siguiente es anterior al README actual y se conserva sin cambiar sus cifras ni sus
conclusiones. «Esta rama», «actual» y «hoy» se refieren a la fecha en que se escribió. Varias
funciones que menciona solo existen en otras ramas.

**Contrato reproducible de integración y evidencia para interoperabilidad sanitaria en R.**

[English](../README.md) · [Hoja de ruta](../ROADMAP.md) · [Evidencia técnica consolidada](https://github.com/f-slg/fhirstack/blob/6670ae4179384eff0bbe6337d870f795520a068f/FAMILY-RELEASE-EVIDENCE.md) · [MIT](../LICENSE.md)

> **Repositorio de desarrollo, no enviado a CRAN.** La rama principal conserva 0.0.0.9000. La versión propuesta **0.1.0** se ha probado por separado en el [commit exacto ff680e2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2). No es un servidor FHIR®, una plataforma clínica certificada ni un instalador automático. La documentación no cambia el código o las versiones ni promueve ramas.

## Prueba local de los siete paquetes

Con esta rama de `fhirstack`, puedes comprobar los paquetes que tienes instalados en R.
El primer comando muestra los requisitos. El segundo usa datos ficticios y SQLite en memoria.

```r
library(fhirstack)
stack_verify_local()
prueba <- stack_verify_local(run = TRUE)
prueba$cdm_rows
prueba$sqlite
prueba$metadata$status[, c("package", "installed_version", "status")]
```

La prueba construye un paciente, una consulta y una observación con tres referencias.
Comprueba las claves de tres tablas de OMOP y los seudónimos de `safe_id()`.
Repetir la carga en SQLite debe conservar la fila y el registro de la carga.
Al cambiar la medición de 12 a 13, un disparador temporal impide guardar el registro.
Se verifica que se recupera el valor 12, que un nuevo intento guarda el 13 y
que una cuarta línea de JSON incorrecto deja intacto el valor 13.
Requiere los seis paquetes de la tabla siguiente además de `fhirstack`, `DBI` y `RSQLite`.
La prueba funciona sin red y no instala paquetes.

`verified_local` confirma estas operaciones. Una instalación local puede carecer del
identificador del commit de GitHub y aparecer como `unverified_commit`. Para comprobar
las versiones fijadas, consulta `stack_check()$baseline_exact` y `stack_check()$full_stack_exact`.
La demostración con los requisitos de la versión de referencia sigue en `stack_demo()`.

### Reproducir las pruebas de desarrollo

`stack_install_plan(commands = TRUE)` muestra los cinco commits de GitHub
revisados junto con esta rama y la versión más antigua probada de fhirviews
(0.5.1). Los comandos se muestran para su revisión. Para la lectura estricta
de JSON, las claves por servidor y el catálogo R4 ampliado se probó
[fhirviews `2772092f`](https://github.com/f-slg/fhirviews/tree/2772092fa8e075ea5b456e88db337bd081710aec). Varias revisiones de desarrollo declaran la misma
versión. Comprueba el commit antes de comparar resultados.

Una vez instalados esa revisión y los cinco commits, ejecuta el script
opcional `data-raw/verify-r4-snapshots.R` desde este repositorio. Usa el archivo
de ejemplos del mismo commit de fhirviews.

```sh
Rscript --vanilla data-raw/verify-r4-snapshots.R ../fhirviews/tests/testthat/ejemplos-r4.ndjson.gz
```

El script reconstruye 139 ejemplos normalizados, añade ocho recursos
sintéticos y comprueba 147 filas en 143 tablas SQLite. Cada tabla tiene su
propia transacción. Repetir la carga debe conservar tanto las filas como el
punto de control. La prueba cubre la proyección de identidades y versiones.
La validación clínica y las transacciones entre tablas quedan fuera de su alcance.

## Arquitectura modular

| Proyecto | Responsabilidad |
|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Inventarios de versiones, metadatos locales, identidades con ámbito, referencias y huellas SHA-256; no emparejamiento de pacientes |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construcción explícita R4, grafos y bundles de revisión local; experimentos nativos ADT/ORU y otras versiones separados |
| [fhirviews](https://github.com/f-slg/fhirviews) | Cliente FHIR, FHIRPath y SQL on FHIR; motores V8 y DuckDB experimental |
| [fhiretl](https://github.com/f-slg/fhiretl) | Extracción acotada, ETL, analítica transaccional, checkpoint y repetición idempotente; SQLite destino verificado |
| **fhirstack** | Manifiestos, diagnóstico, planes de instalación explícitos e integración sintética reproducible; sin instalaciones implícitas |
| [fhircdm](https://github.com/f-slg/fhircdm) | Proyecto independiente experimental orientado a CDM; OMOP CDM 5.4 de tres tablas en main y seis en candidato; PCORnet DEMOGRAPHIC separado en desarrollo, sin vocabulario real ni CDM completo; no incluido en el conjunto de cinco fuentes |
| [fhirsafe](https://github.com/f-slg/fhirsafe) | Seudonimización y riesgo de reidentificación antes del uso secundario; el resultado no está certificado como anónimo |

Flujo local: fuente sintética → fhirbuild → FHIR NDJSON/grafo → fhiretl/fhirviews → tabla analítica. fhircore aporta contratos de modelo e identidad; fhirstack coordina y documenta la evidencia. HAPI, el validador oficial HL7 y [Helios FHIR Server](https://github.com/HeliosSoftware/hfs)/[Integration Engine](https://github.com/HeliosSoftware/hie) son capas externas complementarias. No afirmamos superioridad, certificación ni integración de producción. Los adaptadores OMOP y PCORnet son otros flujos independientes y optativos.

## Versiones ordinarias propuestas y congeladas, no publicadas

[CI final 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444) construyó las cinco fuentes exactas, auditó contenido y las instaló de forma ordinaria en biblioteca nueva, sin RemoteSha. [Informe y manifiesto SHA-256 de las fuentes exactas](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md):

| Paquete | Versión | Commit exacto |
|---|---|---|
| fhirviews | 0.6.0 (corrección) | [364106e](https://github.com/f-slg/fhirviews/tree/364106e780db7719f5d8e84be09b21ceddd60be9) |
| fhircore | 0.1.0 | [af19c2e](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) |
| fhirbuild | 0.2.0 | [5daf912](https://github.com/f-slg/fhirbuild/tree/5daf912fe55df48e7f20b7c8cda103540d83495c) |
| fhiretl | 0.2.0 | [c646934](https://github.com/f-slg/fhiretl/tree/c64693403fb1b0ef24b8477452f0848738b9a37e) |
| fhirstack | 0.1.0 | [ff680e2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2) |

[Descargar los cinco archivos fuente](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207) (repositorio público, ingreso a GitHub; **vence 9 de enero de 2027 a las 16:03:22 Ecuador**). Conservar localmente si se necesitan los mismos bytes; el informe y los commits permanecen disponibles. Una nueva construcción puede cambiar los hashes del archivo por marcas temporales. Verificar cada SHA256, instalar dependencias CRAN explícitamente en biblioteca aislada y después los archivos tar.gz ordinarios en el orden anterior. El [README en inglés](EVIDENCE.md#explicit-ordinary-install) contiene los comandos íntegros. No utilizar instalación GitHub para esta modalidad ordinaria; los metadatos remotos son diferentes.

### Diagnóstico e integración de la versión propuesta

```r
library(fhirstack) # 0.1.0 exacta, no main inicial
stack_release_manifest(fhirviews_version = "0.6.0")
stack_release_check(strict = TRUE, capabilities = TRUE,
                    fhirviews_version = "0.6.0")
stack_release_demo(fhirviews_version = "0.6.0") # sólo plan
# Modelo oficial R4 independiente ya descargado, verificado y extraído:
stack_release_demo(run = TRUE, directory_r4 = "/local/r4-verificado",
                   fhirviews_version = "0.6.0")
```

El perfil revisado publicado anteriormente 0.5.1 sigue siendo el valor por defecto; debe seleccionarse 0.6.0 explícitamente. Otros/development se rechazan. En la congelación final se verificaron huella exacta R4, inventario 146 concretos (143 ordinarios y 3 especiales; 2 abstractos excluidos), dos Patient ficticios y SQLite primera carga confirmada y repetición sin cambios. Prueba separada R5 con ETL de dos Patient, huella de modelo, repetición idéntica y rechazo de versión anterior incompatible. Sin datos reales, solicitudes remotas ni validación clínica. Los chequeos de metadatos no demuestran autenticidad criptográfica del binario instalado.

### Rama principal inicial: diagnóstico local

```r
library(fhirstack)     # código inicial 0.0.0.9000
stack_manifest()
stack_status()
stack_check()
stack_install_plan(commands = TRUE) # texto, no ejecución
stack_demo()                         # sólo plan
```

El manifiesto de esta rama fija un commit por cada paquete de GitHub; `stack_manifest()` los muestra. fhirbuild y fhiretl son obligatorios; fhircore, fhirsafe y fhircdm son opcionales. fhirviews 0.5.1 es la versión más antigua probada: una posterior se acepta y se informa como `newer_version`, no como exacta. La [PR #1 corregida](https://github.com/f-slg/fhirstack/pull/1) contiene pruebas adicionales de ese perfil, no necesariamente en main. El [README inglés](EVIDENCE.md#original-default-branch-metadata-diagnostics) conserva los pins originales. No instalar automáticamente, no sustituir silenciosamente versiones.

## Integración de desarrollo actual: seis paquetes con commits exactos

El antiguo proyecto experimental `fhiromopflow` se denomina ahora **fhircdm**. Esta sección cubre los seis paquetes probados entonces, sin fhirsafe. Las pruebas históricas conservan su identidad original. Su rama principal mantiene el adaptador original de tres tablas; OMOP de seis tablas y PCORnet son candidatos de desarrollo separados de las cinco fuentes congeladas.

[CI 52031657764](https://github.com/f-slg/fhirstack/actions/runs/52031657764) verificó ambas instalaciones independientes. [Informe observado](https://github.com/f-slg/fhirstack/blob/73822a6be6e7a4b105c7e419ef3f144c3c7cb3c9/benchmarks/SIX-PROJECT-FHIRCDM-CONSOLIDATION-OBSERVED.md) · [Script R exacto](https://github.com/f-slg/fhirstack/blob/061493db0429ab00076b69b75eee38eb88f013ae/benchmarks/six-project-fhircdm-consolidation.R) · [Matriz de capacidades](https://github.com/f-slg/fhiretl/blob/acf89d0b50701b246f55e9006196b5647bbcca2d/docs/SIX-PACKAGE-CAPABILITY-MATRIX.md). Instalación de desarrollo explícita en biblioteca aislada y sólo con pins revisados; sin instalaciones implícitas ni actualización automática.

| Paquete | Versión de desarrollo | Commit realmente instalado, carril A |
|---|---|---|
| fhirviews | 0.6.0.9000 | [8c5f4805699398f66080965fe4de7cf87510d8de](https://github.com/f-slg/fhirviews/tree/8c5f4805699398f66080965fe4de7cf87510d8de) |
| fhircore | 0.1.0.9000 | [429a67d2ad7d8d9bf42ba85bcd0937fdb763a607](https://github.com/f-slg/fhircore/tree/429a67d2ad7d8d9bf42ba85bcd0937fdb763a607) |
| fhirbuild | 0.3.0.9000 | [7e722bccce608be7ac301051a728b58601576bc0](https://github.com/f-slg/fhirbuild/tree/7e722bccce608be7ac301051a728b58601576bc0) |
| fhiretl | 0.2.0.9001 | [1fc072e74ddd7363a2f4541864dc68d8540ebb32](https://github.com/f-slg/fhiretl/tree/1fc072e74ddd7363a2f4541864dc68d8540ebb32) |
| fhirstack | 0.1.0.9000 | [49a8b7bcba9fc26609016301f005fbd18c50af87](https://github.com/f-slg/fhirstack/tree/49a8b7bcba9fc26609016301f005fbd18c50af87) |
| fhircdm | 0.0.3.9000 | [26580cdb901b7dd0202eab2d31550e70a3788236](https://github.com/f-slg/fhircdm/tree/26580cdb901b7dd0202eab2d31550e70a3788236) |

El carril B sustituye únicamente fhircdm por [0.0.4.9000, 0a66fa65e572ab217c4df029e418a324745a6df1](https://github.com/f-slg/fhircdm/tree/0a66fa65e572ab217c4df029e418a324745a6df1). En ninguno se instaló el namespace anterior. Ambos verificaron lectura estricta, siete recursos ficticios/nueve referencias cerradas del fixture, dos Patient proyectados a SQLite, repetición sin cambios, rollback y rechazo de pin/duplicado incorrecto.

- **OMOP CDM 5.4:** seis tablas de previsualización, siete filas (dos PERSON, una en VISIT_OCCURRENCE, MEASUREMENT, CONDITION_OCCURRENCE, PROCEDURE_OCCURRENCE y DRUG_EXPOSURE). FK del fixture, huellas verificadas independientemente, repetición reordenada idéntica y rechazo de contexto ausente sin tablas parciales. Cantidad de medicamento sintética, no dosis clínica inferida.
- **PCORnet CDM 7.0 (sólo carril B):** DEMOGRAPHIC independiente con 2 filas/24 columnas, crosswalk seudónimo explícito y huella exacta de la hoja pública. Fecha completa conservada, parcial sin imputar; género administrativo no equivale a sexo/género de identidad. Mismo id de otra fuente explícita con distinto seudónimo suministrado, sin inferencia ni vinculación automática entre modelos. Repetición reordenada y negativas de ámbito/esquema/ambigüedad. No base OMOP/PCORnet completa, DQD ni validación clínica.

### Cobertura real R4 de construcción a ETL

La PR #49 real de fhirviews, [672ada20](https://github.com/f-slg/fhirviews/pull/49), y su descendiente estricto 8c5f4805 declaran ambos 0.6.0.9000; 0.7.0 es una versión prevista, no publicada. [Comparación acotada aprobada](https://github.com/f-slg/fhirstack/blob/07004f543eaa2601f9a9c5d40a511cc436b20b32/benchmarks/PR49-HEAD-STRICT-COMPARE-OBSERVED.md): 139 reconstrucciones normalizadas de 135 tipos más ocho casos sintéticos. Sólo el descendiente tiene lector estricto y supera el carril estricto actual; no sustituirlo por la cabeza anterior.

[CI 52026692069](https://github.com/f-slg/fhirstack/actions/runs/52026692069) verificó **143 tipos ordinarios / 147 registros / 143 tablas SQLite**: igualdad de construcción y wire, lectura estricta, identidad/versiones, huella de fuente y contenido tipado, carga confirmada y repetición sin cambios. Una versión presente y 146 ausentes (no inventadas), sin duplicados tipo/id en el fixture; ciclo ETL observado 5,486 s, no SLA. [Matriz real por tipo](https://github.com/f-slg/fhirstack/blob/6f762fa297a314dd4c7980f1db2128401cf86b5e/benchmarks/R4-STRICT-ETL-OBSERVED-52026692069.csv). Binary, Bundle y Parameters requieren rutas especiales y se rechazan en ETL genérico. Los ejemplos no constituyen un grafo cerrado colectivo; la validación externa conserva resultados desfavorables.

### Particiones canónicas y Bulk Data (desarrollo separado)

- `stack_partition_preview()`: API R candidata de particiones ordenadas de fuentes explícitas; serial por defecto de ejecución, plan sin efectos por defecto. Sólo Linux permite optativamente dos workers fork no interactivos, con rechazo en plataformas no compatibles. Límites de recursos/bytes, rechazo de id duplicado o referencia cruzada/ausente, limpieza de staging privado; LF canónico sólo delimitadores, sin cambiar datos/decimales. [Prueba multiplataforma](https://github.com/f-slg/fhirstack/blob/19d539a6ab044a55a0c3e49a5b196bfd9e7d6dfd/benchmarks/PARTITION-CANONICAL-LF-OBSERVED.md) verificó huella canónica idéntica Linux/Windows/macOS; los bytes originales CRLF de Windows son diferentes. El carril de seis paquetes usa `engine_lane="public-r4-persistent"` y vector SHA explícito; conserva el carril phase2 anterior. Sin destinos remotos.
- [Helios FHIR Accelerator Bulk 2.0.0](https://hl7.org/fhir/us/ph-bulk-data/INFORMATIVE2/en/index.html) es una guía informativa de EE.UU., distinta del servidor Rust Helios Software. [QA hermética de manifiesto Bulk Data STU4](https://github.com/f-slg/fhirstack/blob/4acda703adadff8fef6534f274e8b2017617324e/benchmarks/BULK-PUBLIC-HEALTH-LOCAL-OBSERVED.md) según forma de archivo de un tipo de [Bulk Data 4.0.0 R4](https://hl7.org/fhir/uv/bulkdata/4.0.0/en/export.html): tres archivos prerecibidos, Device ×2 y Location ×1 sin pacientes, dos referencias conocidas, SHA/tamaño/conteo/vencimiento, SQLite repetición y rollback, 22 rechazos incluyendo URL externa/archivo, vencimiento, autenticación y outcome/delete/link. URLs son claves inertes, nunca solicitudes HTTP. Sin export/poll/download, OAuth, cohorte ni certificación; es prueba QA para un posible módulo, no API publicada.
- [Escala mixta indexada 100.000 recursos](https://github.com/f-slg/fhirstack/blob/33983360651566da67ec0902eb131e823abbad01/benchmarks/MIXED-GRAPH-INDEXED-OBSERVED.md) de combinación anterior exacta, 20.000 familias de cinco tipos, 160.000 referencias cerradas, carga/checkpoint/repetición/rollback; 515,564 s totales y pico RSS 421.008 KiB. Se conserva el primer fallo por timeout en comprobación de integridad y la corrección medida mediante índice. No un millón, ni comparabilidad con el perfil actual o SLA productivo.

### Protocolo reproducible para laboratorios externos

El [protocolo mínimo de vigilancia e inmunización](https://github.com/f-slg/fhirstack/blob/676b9d970b3e81cd25ca57e9ac2e3a2acf2c3d3c/docs/EXTERNAL-SURVEILLANCE-REPRODUCTION.md) pasó [CI del mantenedor 52031947400](https://github.com/f-slg/fhirstack/actions/runs/52031947400) con los cinco componentes de desarrollo exactos (sin CDM): ocho recursos sintéticos, ocho referencias locales cerradas, cinco proyecciones SQLite, hashes, repetición y rollback de entrada malformada/referencia ausente. Tres pacientes elegibles ficticios, una vacunación completada, una explícitamente no realizada y uno sin registro: es conciliación del fixture, no cobertura real ni incidencia. Aún no existe una ejecución independiente por un laboratorio externo. Instrucciones separadas para diagnóstico ordinario no constituyen nueva prueba de la congelación.

## Evidencia experimental aparte de las cinco fuentes

- [Integración Linux](https://github.com/f-slg/fhirstack/actions/runs/51996304241) y [Windows/macOS](https://github.com/f-slg/fhirstack/actions/runs/51998929043): lector estricto, huellas R4/R5, CSV/Parquet, rollback/repetición SQLite y subconjunto semántico. [Windows puente nativo R–Rust](https://github.com/f-slg/fhirstack/actions/runs/52003999466): dos ADT sintéticos aceptados, uno rechazado, paridad y repetición. [ORU limitado R4](https://github.com/f-slg/fhirbuild/actions/runs/52004236107), ruta separada de laboratorio, no HL7 v2 general.
- [Escala de desarrollo](https://github.com/f-slg/fhirstack/actions/runs/52002622687): 10.000 registros Patient sintéticos mínimos en 13,165 s y 259.120 KiB RSS pico; 100.000 en 129,083 s y 705.452 KiB RSS pico. NDJSON 5,4 MB para 100k. Reconciliación exacta de conteos, rechazo de duplicados y rollback de datos malformados, repetición sin cambios; una medición cada tamaño, no capacidad de producción ni resultado de un millón. [Metodología y pins](https://github.com/f-slg/fhirstack/blob/67b666efff580873a545e5c08e5929280adc24c0/benchmarks/CANDIDATE-SCALE-ONCE.md).
- [Acuerdo de inventario R4](https://github.com/f-slg/fhirstack/actions/runs/51983323412), 143 ordinarios + 3 especiales + 2 abstractos; [776 probes estructurales](https://github.com/f-slg/fhirbuild/actions/runs/51993381163) por combinaciones recurso-versión con 776 rechazos independientes. No son recursos únicos, perfiles clínicos certificados ni conversiones generales.
- [HAPI](https://github.com/f-slg/fhirviews/actions/runs/51998782973) 145/146 sin error/fatal; [validador oficial HL7](https://github.com/f-slg/fhircore/actions/runs/52002118686) 59/146 sin error, 87 con errores, 485 errores y 526 advertencias. Se conservan las diferencias; [grafo sintético cerrado de 8 recursos](https://github.com/f-slg/fhircore/actions/runs/52003213281) obtuvo 0 errores y 12 advertencias, negativos detectados. No se ocultan resultados desfavorables.
- Ocho motores de **previsualización de fuentes**, SQLite, PostgreSQL, MariaDB, MySQL, DuckDB, MongoDB, ClickHouse, H2, en pruebas de desarrollo separadas. [Firebird](https://github.com/f-slg/fhiretl/blob/docs/firebird-fixture-evidence/docs/FIREBIRD-FIXTURE-ADAPTER-OBSERVED.md) noveno experimento **sólo fixture local**, no promovido al registro verificado. CSV/Parquet son formatos, no motores; sólo SQLite destino verificado en el perfil analítico.
- [V8 vs DuckDB](https://github.com/f-slg/fhirstack/tree/da3637b66c272dd53949940f8e92f6372d43b37f): misma vista, igualdad exacta; medianas 1k V8 0,59 s / DuckDB 0,89 s y 10k V8 1,77 s / DuckDB 0,93 s. Mismo runner, inicio y E/S incluidos; no inferioridad/superioridad general ni comparación contra Helios.
- [OMOP sintético independiente](https://github.com/f-slg/fhircdm/actions/runs/52008085763) (histórico, bajo el nombre anterior fhiromopflow): tres tablas PERSON, VISIT_OCCURRENCE y MEASUREMENT (una fila cada una), huella de procedencia, identidad, claves foráneas, rollback y repetición. Datos y conceptos sintéticos no estándar, tablas de demostración locales; no base OHDSI real ni validación del CDM.

## Preparación institucional y publicación

Requiere gobierno de datos, autorización, evaluación de seguridad y privacidad, minimización, acceso y auditoría, exactitud de perfiles y terminología, validación clínica independiente, rollback y pruebas de recuperación. No usar con datos reales por inferencia de las pruebas.

La secuencia propuesta, después de aprobación explícita, es fhirviews corrección 0.6.0 → fhircore → fhirbuild → fhiretl → fhirstack. La fecha de revisión del 7 de enero no autoriza envío. Fecha límite previamente reportada para corrección fhirviews: 14 de enero de 2027. **No se ha enviado ningún paquete a CRAN.** Las comprobaciones locales, la reproducción Ubuntu clang/libc++ y manuales previos no prueban revisión remota/aceptación o Fedora oficial; los manuales ETL/stack previos anteceden los últimos cambios correctivos. Revisar derechos de redistribución, permiso de nombre/marca HL7/FHIR y versiones publicadas antes de cualquier envío. [Evidencia consolidada y requisitos pendientes](https://github.com/f-slg/fhirstack/blob/6670ae4179384eff0bbe6337d870f795520a068f/FAMILY-RELEASE-EVIDENCE.md).

Licencia MIT del código original. HL7® y FHIR® son marcas registradas de Health Level Seven International. Trabajo independiente, sin aval oficial HL7, OHDSI o institucional. Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).
