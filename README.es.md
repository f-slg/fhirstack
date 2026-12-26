# fhirstack — documentación en español

**Contrato reproducible de integración para un ecosistema HL7 FHIR en R.**

[English — guía completa](README.md) · [Hoja de ruta](ROADMAP.md) ·
[Preparación institucional](INSTITUTIONAL-READINESS.md) · [Licencia MIT](LICENSE.md)

> **Versión de desarrollo 0.0.0.9000.** No es un metapaquete publicado en CRAN,
> servidor FHIR, validador clínico certificado ni producto gubernamental listo
> para producción. El paquete no instala automáticamente dependencias de GitHub
> ni utiliza datos de pacientes. La rama principal conserva la base inicial;
> los ensayos reproducibles corregidos están en el
> [PR institucional #1, aún borrador](https://github.com/f-slg/fhirstack/pull/1).

## Arquitectura y responsabilidades

| Paquete | Función |
|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Contratos de versión, metadatos de modelos e identidad |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construcción de recursos, grafos, referencias y serialización local |
| [fhirviews](https://github.com/f-slg/fhirviews) | Cliente FHIR, FHIRPath y proyecciones SQL on FHIR |
| [fhiretl](https://github.com/f-slg/fhiretl) | ETL acotado, consultas, snapshots transaccionales y reconciliación |
| fhirstack | Manifiesto de compatibilidad, diagnóstico y pruebas de integración |

```mermaid
flowchart LR
  S["Datos sintéticos"] --> B["fhirbuild"]
  B --> F["FHIR R4 NDJSON"]
  F --> E["fhiretl"]
  V["fhirviews"] --> B
  V --> E
  E --> T["Tablas analíticas locales"]
  C["fhircore"] -. "contratos candidatos" .-> B
  G["fhirstack: evidencia y compatibilidad"] -.-> C
  G -.-> B
  G -.-> V
  G -.-> E
  F -. "validación externa pendiente" .-> H["HAPI / Helios"]
```

[HAPI FHIR](https://hapifhir.io/hapi-fhir/docs/server_jpa/) y
[Helios FHIR Server](https://github.com/HeliosSoftware/hfs) son herramientas
independientes que pueden complementar el flujo como servidor, validador
externo o motor analítico. No son dependencias obligatorias ni se afirma
una equivalencia funcional o superioridad.

## Instalación explícita de la base probada

Utilice R >= 4.1 en una biblioteca aislada. La instalación usa internet y se
realiza deliberadamente, antes de ejecutar las pruebas locales. Mantenga
separados los entornos de desarrollo y producción.

| Paquete | Versión / pin exacto |
|---|---|
| fhirviews | 0.5.1 (CRAN) |
| fhirbuild | 0.1.0.9000 / `e844fce036fe97e4e27c83409303726e1787db97` |
| fhiretl | 0.0.0.9000 / `1b133866718fd2360b0523b0f95a341c8f176661` |
| fhircore (metadatos opcionales) | 0.0.0.9000 / `566d1e37f53fc86b8ea52c3c55ab63e4edc7099d` |
| fhirstack corregido | 0.0.0.9000 / `457c032c2cf376617d1541661a28fa9b4ff2e3b2` |

```r
lib <- file.path(path.expand("~"), "R", "fhirstack-baseline-example")
if (dir.exists(lib)) stop("Choose a fresh library directory before installing.")
dir.create(lib, recursive = TRUE)
.libPaths(c(lib, .libPaths()))
options(repos = c(CRAN = "https://cloud.r-project.org"))
install.packages(c("remotes", "DBI", "RSQLite"))

remotes::install_version("fhirviews", version = "0.5.1", upgrade = "never")
remotes::install_github("f-slg/fhirbuild@e844fce036fe97e4e27c83409303726e1787db97", upgrade = "never")
remotes::install_github("f-slg/fhiretl@1b133866718fd2360b0523b0f95a341c8f176661", upgrade = "never")
remotes::install_github("f-slg/fhircore@566d1e37f53fc86b8ea52c3c55ab63e4edc7099d", upgrade = "never")
remotes::install_github("f-slg/fhirstack@457c032c2cf376617d1541661a28fa9b4ff2e3b2", upgrade = "never")
library(fhirstack)

stack_manifest()
stack_status()
check <- stack_check(strict = TRUE)
stopifnot(check$baseline_ready, check$full_stack_ready)
stack_install_plan(commands = TRUE) # Texto solamente, nunca ejecuta comandos
stack_demo()                       # Sólo plan, sin escrituras ni red
```

El diagnóstico comprueba la versión instalada y los metadatos RemoteSha
cuando corresponde. No verifica criptográficamente binarios o código
fuente y no indica preparación clínica. El commit de fhirstack indicado
incluye la corrección probada de metadatos; no equivale al main inicial.

Para ejecutar la demostración sintética de dos Patient:

```r
demo <- stack_demo(run = TRUE)
stopifnot(nrow(demo$rows) == 2L, demo$repeated == "unchanged",
          !demo$remote_writes)
```

La demostración crea NDJSON temporal y SQLite en memoria. Las mediciones
de rendimiento de abajo son del script de volumen dedicado, no de esta
función de demostración.

## Resultados observados y límites

| Patient ficticios | IDs / filas reconciliadas | Tiempo total | Memoria máxima |
|---:|---:|---:|---|
| 1.000 | 1.000 | 2,683 s | 232 MiB para el proceso conjunto 1k+10k |
| 10.000 | 10.000 | 22,576 s | misma medición conjunta |
| 100.000 | 100.000 | 164,539 s | 609 MiB (proceso exclusivo 100k) |

[CI 1k/10k](https://github.com/f-slg/fhirstack/actions/runs/51968754346) ·
[CI 100k](https://github.com/f-slg/fhirstack/actions/runs/51971094998).

En los tres casos se reconciliaron los IDs y el checkpoint, se rechazaron
duplicados internos/entre fuentes, se conservó el snapshot tras reemplazo
malformado y la reejecución devolvió `unchanged`. Entorno: R 4.6.2,
Ubuntu 26.04, imagen 20261214.36.1, semilla 20261226 y lote 1.000.
Son mediciones de un caso simple, no tasas de procesamiento de datos
clínicos complejos ni una predicción para volúmenes mayores. No se ejecutó
un millón.

```sh
git clone https://github.com/f-slg/fhirstack.git
cd fhirstack
git checkout --detach 457c032c2cf376617d1541661a28fa9b4ff2e3b2
export R_LIBS_USER="$HOME/R/fhirstack-baseline-example"
Rscript benchmarks/stack-scale.R 1000 10000
# Prueba controlada opcional:
FHIRSTACK_ALLOW_LARGE=true /usr/bin/time -v Rscript benchmarks/stack-scale.R 100000
```

## Carriles candidatos independientes

La [matriz de integración experimental](https://github.com/f-slg/fhirstack/actions/runs/51973099457)
comprobó dos combinaciones de SHAs exactos, no una suite unificada:

- **A — identidad por fuente/release y ETL local R4:** tres identidades
  léxicas distintas, rechazo de duplicados ambiguos, cuatro recursos
  mixtos/dos referencias, dos filas DBI y dos proyecciones Patient,
  reejecución y rollback. 143 declaraciones de mapeo (19 verificadas
  en fixtures específicos y 124 generales) no significan 143 perfiles
  clínicos validados.
- **B — metadatos oficiales R4/R5:** 146/158 recursos concretos,
  143/155 tabulares, 3 especiales por versión y 2/4 abstractos. Coinciden
  catálogos y metadatos de campos Patient/Observation; no se ejecutó
  construcción ni ETL R5. Requiere un fhircore diferente del carril A.

[Plan exacto de carriles/commits](https://github.com/f-slg/fhirstack/blob/2a16ac6f7ae01949405e7d096249ab2d73db635e/benchmarks/CANDIDATE-MATRIX.md).

El [candidato unificado separado PR #5](https://github.com/f-slg/fhirstack/pull/5)
también superó una [prueba sintética pequeña](https://github.com/f-slg/fhirstack/actions/runs/51981723895):
modelos R4/R5, dos Patient ficticios, proyección y checkpoint/replay, con
gates de versión, motor y bytes. Sólo existe en ese PR, no en main ni
en la base de 100k.

La [prueba de concordancia de todos los tipos R4](https://github.com/f-slg/fhirstack/actions/runs/51983323412)
verificó 148 entradas del catálogo con los pins exactos del candidato
unificado: 146 concretos (143 tabulares + 3 especiales) y dos abstractos.
Las declaraciones de fhirviews/fhirbuild, metadatos fhircore y registro
común de fhiretl coinciden; se consumió evidencia independiente de
139 reconstrucciones normalizadas en 135 tipos y 8 tipos de brecha
sintéticos. Tres discrepancias deliberadas fueron rechazadas.
[JSON y CSV de los 148 tipos](https://github.com/f-slg/fhirstack/tree/d3d1a2fe8ba74d643a853377e4be76c464b2e80f/benchmarks/evidence/r4-agreement-51983323412).

La evidencia independiente de fhirviews corresponde a un commit diferente;
no se afirma que el binario unificado haya ejecutado todos esos fixtures.
El registro ETL cubre elementos comunes id/meta.versionId y replay, no
toda la validez clínica, ni aceptación/rechazo ETL de los tipos especiales.

Una [unión complementaria de evidencias](https://github.com/f-slg/fhirstack/tree/2acaa8a24ba1f5173d00f3e8c12f271dc360f250/benchmarks/evidence/r4-agreement-51983323412)
incorpora dos ensayos separados posteriores con los 146 tipos concretos:
[fhiretl](https://github.com/f-slg/fhiretl/actions/runs/51983119195) comprobó
143 proyecciones/digest/replay de elementos comunes y 3 rutas especiales
explícitas (rechazadas por ETL genérico); [HAPI](https://github.com/f-slg/fhirviews/actions/runs/51983010872)
registró 130 fixtures aceptados (pueden tener advertencias), 15 con error
y Parameters no validado. Son commits distintos, no un resultado del
runtime unificado ni conformidad clínica.

La [unión final de fixtures HAPI](https://github.com/f-slg/fhirviews/blob/cd70389c489a4380df4bee5de518f6e54106019f/docs/QA-R4-UNION-145-OF-146.csv) alcanzó **145/146 tipos concretos con al menos un fixture base aceptado** en cuatro ejecuciones y commits separados. Se conservan los 15 errores y un caso no validado originales; las alternativas no implican validez universal. Parameters sigue sin fixture aceptado.

La [prueba independiente de grafos R4 de fhirbuild](https://github.com/f-slg/fhirbuild/actions/runs/51985124497) aceptó 141/143 tipos ordinarios y 145/147 fixtures; sólo 53 tipos tuvieron al menos un grafo cerrado (55 fixtures cerrados, 90 aceptados con referencias externas/faltantes). ServiceRequest y Task fueron rechazados por una referencia contenida no soportada. Los ensayos ETL independientes de [R4B/R5](https://github.com/f-slg/fhiretl/actions/runs/51984352544) y [DSTU2/STU3/R6 snapshot](https://github.com/f-slg/fhiretl/actions/runs/51984841511) aprobaron dos Patient y dos Observation por versión; no demuestran todos los recursos ni conversión. [Matriz final de evidencia, JSON/CSV](https://github.com/f-slg/fhirstack/tree/cd0716c5c342c41cc0b8c86b6683b1d60096aa9b/benchmarks/evidence/r4-agreement-51983323412).

La [regresión independiente de referencias históricas](https://github.com/f-slg/fhirbuild/actions/runs/51986269889) en `a3ac3b0311922ff3301fd0f444bc62e077e35b02` aceptó **143/143 tipos ordinarios y 147/147 fixtures**, aún sólo 53 tipos con al menos un grafo cerrado (55 fixtures cerrados, 92 con referencias faltantes/externas). ServiceRequest y Task conservan history_missing y pasan sólo con allow_external explícito, no con política cerrada. La [matriz estática de seguimiento](https://github.com/f-slg/fhirstack/blob/238c65138dd206a1dd29c33c982257a1218d17d7/benchmarks/evidence/r4-agreement-51983323412/HISTORY-GRAPH-FOLLOWUP.md) conserva resultados y procedencia previos. No es una nueva ejecución unificada; HAPI sigue 145/146, Parameters sin fixture aceptado.

El ensayo independiente de [fhirbuild, 776 tipos/release](https://github.com/f-slg/fhirbuild/actions/runs/51983465448) coincide en todos los 146 concretos R4. Las pruebas ID-only de construcción tabular aceptaron 32 y rechazaron 111 por campos/grafo requeridos, más tres casos especiales. No representan 111 tipos imposibles de construir ni validación clínica. [CSV complementario](https://github.com/f-slg/fhirstack/tree/205c351dab066d08123f44375b8b63d1b616aa44/benchmarks/evidence/r4-agreement-51983323412).
Los conectores DBI/Mongo/JDBC, versiones FHIR adicionales, HL7 v2/CDA y
componentes nativos requieren evidencia propia e integración con los mismos
pins. H2, por ejemplo, está probado en un
[carril opcional experimental de fhiretl](https://github.com/f-slg/fhiretl/blob/9859b52447c2cbb5bd4fa76531a0b30f26d662fd/H2-RJDBC-EXPERIMENT.md),
no en el benchmark global ni como soporte JDBC general.

## Reproducibilidad y seguridad

[CI de entorno](https://github.com/f-slg/fhirstack/actions/runs/51974589409) ·
[Lockfiles renv y manifiestos capturados](https://github.com/f-slg/fhirstack/tree/9d5635eeaf63837a1410521084a5c1781f710254/benchmarks/evidence/readiness-51974589409).

Carril A: 37 dependencias duras observadas y 31 registros renv validados.
Carril B: 27 y 21, respectivamente. Cada uno restauró en una biblioteca
aislada su fhircore exacto, digest y jsonlite, y verificó una identidad
R4 ficticia. Son restauraciones **parciales**, no un SBOM integral, una
restauración completa ni una reproducción bit a bit.

Antes de promover versiones, verificar hashes de código fuente y binarios,
repositorios inmutables, SBOM de componentes R/nativos/JS/OS, licencias,
toolchain, imagen, restauración completa independiente y pruebas de
seguridad. Los hashes de modelos aquí registrados son evidencia de
archivos oficiales previamente observados, no certificación del editor.

## Aplicación institucional y perfiles

La adopción en Ecuador, Perú, Colombia u otro país exige obtener el IG
oficial aplicable, identificar su canonical/package id y versión, verificar
dependencias y validar recursos con herramientas independientes. Para
Chile, consultar las [guías HL7 Chile](https://hl7chile.cl/guias/); en
Estados Unidos, [US Core](https://hl7.org/fhir/us/core/); para resúmenes
internacionales, [IPS](https://www.hl7.org/fhir/uv/ips/en/index.html).
Estos son ejemplos de selección de perfiles, **no afirmaciones de soporte
nacional**. Se deben considerar reglas locales, identidad por fuente,
terminologías y licencias, control de acceso, seguridad, privacidad,
trazabilidad, retención, recuperación y revisión clínica independiente.

No se deben usar pacientes reales, credenciales, archivos identificables
ni servidores gubernamentales en las pruebas públicas. Consulte la
[lista de preparación institucional](INSTITUTIONAL-READINESS.md).

## Preparación CRAN y siguientes pasos

### Evidencia reciente y publicación (26 de diciembre de 2026)

La [consolidación de evidencias y secuencia CRAN](FAMILY-RELEASE-EVIDENCE.md) documenta preflight de grafos R4 (143 tipos ordinarios / 147 fixtures), pruebas de ingestión estricta, metadatos de tipos de datos en seis versiones y 158/158 tipos de R5 con pruebas estructurales acotadas. Son **candidatos separados**, no una nueva ejecución unificada ni validación clínica. La [cadena de versiones ordinarias](https://github.com/f-slg/fhirstack/actions/runs/51990170863) aprobó 0/0/0 y dos Patient ficticios con fuentes exactas **anteriores** de core/build/ETL y fhirviews 0.5.1 publicado; falta integrar las correcciones posteriores con versiones publicadas. El [benchmark local V8/DuckDB](https://github.com/f-slg/fhirstack/actions/runs/51989127418) obtuvo CSV idénticos: 1k V8 .59s vs DuckDB .89s; 10k V8 1.77s vs DuckDB .93s, mayor memoria en DuckDB, tres procesos nuevos, un CPU, incluyendo inicio/lectura/escritura. [Entrega de agregados sintéticos para Dux](https://github.com/f-slg/fhirstack/tree/1936bab547792b05eb5a34f5abd0e2ede0c1f4b6) verificada sólo en R/DuckDB, no interfaz ni IA. Pendientes autorización de marca, dependencias publicadas y autorización de envío.


El [PR #18 unificado de ETL](https://github.com/f-slg/fhiretl/pull/18) y [preflight propuesta 0.2.0](https://github.com/f-slg/fhiretl/tree/preflight/cran-fhiretl-0.2.0) son candidatos posteriores, no versiones publicadas. Sigue el orden de dependencias: corrección fhirviews, fhircore, fhirbuild compatible, fhiretl compatible y fhirstack tras pruebas finales.

La rama [preflight propuesta 0.1.0](https://github.com/f-slg/fhirstack/blob/699cf023ba1786daedeb73d8ea27b34297455ed5/cran-comments.md)
superó `R CMD build` y `R CMD check --as-cran --no-manual` en R-devel local:
**0 errores, 0 advertencias y 0 notas** ([CI 51984245528](https://github.com/f-slg/fhirstack/actions/runs/51984245528));
la demostración sintética explícita también pasó. Los paquetes acompañantes
se instalaron antes del check, no al cargar fhirstack. No equivale a
aceptación CRAN: fhirbuild, fhiretl y fhircore aún requieren versiones
compatibles publicadas, manifiesto final, controles de otras plataformas,
manual y revisión/autorización antes de enviar. [Orden y lista de publicación CRAN para los cinco paquetes](https://github.com/f-slg/fhirstack/blob/cd0716c5c342c41cc0b8c86b6683b1d60096aa9b/benchmarks/evidence/r4-agreement-51983323412/CRAN-FAMILY-SEQUENCE.md): prioridad a corrección de fhirviews; fhircore, fhirbuild, fhiretl y finalmente fhirstack con dependencias publicadas y pruebas finales.

- Ejecutar pruebas de paquete y gates sintéticos en entornos aislados.
- Revisar el código y la evidencia exacta antes de promover ramas candidatas.
- Unificar APIs compartidas de fhircore y fijar versiones compatibles;
  demostrar componentes y perfiles con pruebas de identidad, fallo y
  validación independientes.
- Preparar publicaciones CRAN compatibles de los paquetes y un manifiesto
  de integración estable; no instalar dependencias de GitHub al cargar.
- Validar con un piloto autorizado antes de cualquier uso institucional.

[CONTRIBUTING](CONTRIBUTING.md) · [SECURITY](SECURITY.md) ·
[Hoja de ruta](ROADMAP.md) · [English README: métricas por etapa, arquitectura y ejemplos](README.md).

Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).
HL7 FHIR es un estándar de HL7 International. No hay aval oficial ni
certificación clínica implícita.
