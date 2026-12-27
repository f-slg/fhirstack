# fhirstack (español)

**Contrato reproducible de integración y evidencia para interoperabilidad sanitaria en R.**

[English](README.md) · [Hoja de ruta](ROADMAP.md) · [Evidencia técnica consolidada](https://github.com/f-slg/fhirstack/blob/6670ae4179384eff0bbe6337d870f795520a068f/FAMILY-RELEASE-EVIDENCE.md) · [MIT](LICENSE.md)

> **Repositorio de desarrollo, no enviado a CRAN.** La rama principal conserva 0.0.0.9000. La versión propuesta **0.1.0** se ha probado por separado en el [commit exacto ff680e2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2). No es un servidor FHIR, una plataforma clínica certificada ni un instalador automático. La documentación no cambia el código o las versiones ni promueve ramas.

## Arquitectura modular

| Proyecto | Responsabilidad |
|---|---|
| [fhircore](https://github.com/f-slg/fhircore) | Inventarios de versiones, metadatos locales, identidades con ámbito, referencias y huellas SHA-256; no emparejamiento de pacientes |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construcción explícita R4, grafos y bundles de revisión local; experimentos nativos ADT/ORU y otras versiones separados |
| [fhirviews](https://github.com/f-slg/fhirviews) | Cliente FHIR, FHIRPath y SQL on FHIR; motores V8 y DuckDB experimental |
| [fhiretl](https://github.com/f-slg/fhiretl) | Extracción acotada, ETL, analítica transaccional, checkpoint y repetición idempotente; SQLite destino verificado |
| **fhirstack** | Manifiestos, diagnóstico, planes de instalación explícitos e integración sintética reproducible; sin instalaciones implícitas |
| [fhircdm](https://github.com/f-slg/fhircdm) | Proyecto independiente experimental orientado a CDM; OMOP CDM 5.4 es el primer adaptador sintético FHIR R4 de tres tablas en main, sin vocabulario real ni CDM completo; no incluido en el conjunto de cinco fuentes |

Flujo local: fuente sintética → fhirbuild → FHIR NDJSON/grafo → fhiretl/fhirviews → tabla analítica. fhircore aporta contratos de modelo e identidad; fhirstack coordina y documenta la evidencia. HAPI, el validador oficial HL7 y [Helios FHIR Server](https://github.com/HeliosSoftware/hfs)/[Integration Engine](https://github.com/HeliosSoftware/hie) son capas externas complementarias. No afirmamos superioridad, certificación ni integración de producción. OMOP es otro flujo independiente y optativo.

## Versiones ordinarias propuestas y congeladas, no publicadas

[CI final 52006642444](https://github.com/f-slg/fhircore/actions/runs/52006642444) construyó las cinco fuentes exactas, auditó contenido y las instaló de forma ordinaria en biblioteca nueva, sin RemoteSha. [Informe y manifiesto SHA-256 de las fuentes exactas](https://github.com/f-slg/fhircore/blob/qa/final-five-source-freeze-no-submission/docs/FINAL-FIVE-SOURCE-FREEZE.md):

| Paquete | Versión | Commit exacto |
|---|---|---|
| fhirviews | 0.6.0 (corrección) | [364106e](https://github.com/f-slg/fhirviews/tree/364106e780db7719f5d8e84be09b21ceddd60be9) |
| fhircore | 0.1.0 | [af19c2e](https://github.com/f-slg/fhircore/tree/af19c2e66c9910ada47d05b273dc464cea5b518f) |
| fhirbuild | 0.2.0 | [5daf912](https://github.com/f-slg/fhirbuild/tree/5daf912fe55df48e7f20b7c8cda103540d83495c) |
| fhiretl | 0.2.0 | [c646934](https://github.com/f-slg/fhiretl/tree/c64693403fb1b0ef24b8477452f0848738b9a37e) |
| fhirstack | 0.1.0 | [ff680e2](https://github.com/f-slg/fhirstack/tree/ff680e2f21cb4a786686018bcb8afc6644953da2) |

[Descargar los cinco archivos fuente](https://github.com/f-slg/fhircore/actions/runs/52006642444/artifacts/17935057207) (repositorio público, ingreso a GitHub; **vence 9 de enero de 2027 a las 16:03:22 Ecuador**). Conservar localmente si se necesitan los mismos bytes; el informe y los commits permanecen disponibles. Una nueva construcción puede cambiar los hashes del archivo por marcas temporales. Verificar cada SHA256, instalar dependencias CRAN explícitamente en biblioteca aislada y después los archivos tar.gz ordinarios en el orden anterior. El [README en inglés](README.md#explicit-ordinary-install) contiene los comandos íntegros. No utilizar instalación GitHub para esta modalidad ordinaria; los metadatos remotos son diferentes.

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

Perfil inicial utiliza fhirviews 0.5.1 y commits públicos fijados de fhirbuild/fhiretl, y pin de metadatos fhircore. La [PR #1 corregida](https://github.com/f-slg/fhirstack/pull/1) contiene pruebas adicionales de ese perfil, no necesariamente en main. El [README inglés](README.md#original-default-branch-metadata-diagnostics) conserva los pins originales. No instalar automáticamente, no sustituir silenciosamente versiones.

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

Licencia MIT del código original. HL7 y FHIR son marcas registradas de Health Level Seven International. Trabajo independiente, sin aval oficial HL7, OHDSI o institucional. Ronald Fabricio Salas Guerrero · [ORCID](https://orcid.org/0000-0001-5077-1522).
