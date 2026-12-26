# fhirstack (español)

**Contrato reproducible de integración para un ecosistema FHIR en R.**

[English](README.md) · [Hoja de ruta](ROADMAP.md)

Versión de desarrollo 0.0.0.9000. No es un servidor FHIR, una herramienta
clínica certificada ni un metapaquete publicado en CRAN. No instala
dependencias de GitHub ni carga otros paquetes de forma automática.

| Paquete | Responsabilidad |
|---|---|
| [fhirviews](https://github.com/f-slg/fhirviews) | Cliente FHIR y proyecciones SQL on FHIR |
| [fhirbuild](https://github.com/f-slg/fhirbuild) | Construcción y grafos de recursos |
| [fhiretl](https://github.com/f-slg/fhiretl) | ETL analítico y transaccional |
| [fhircore](https://github.com/f-slg/fhircore) | Contratos de versión e identidad; pin de metadatos |
| fhirstack | Compatibilidad, diagnóstico e integración |

## Diagnóstico local

```r
library(fhirstack)
stack_manifest()
stack_status()
stack_check()
stack_install_plan(commands = TRUE)
```

El perfil inicial R4 utiliza fhirviews 0.5.1 de CRAN y los commits públicos
iniciales de fhirbuild y fhiretl. El diagnóstico distingue paquete no
instalado, versión incorrecta, commit diferente, procedencia no verificable
y metadatos inválidos. Una versión correcta o coincidencia de metadatos GitHub
no implica verificación criptográfica ni certificación clínica.

Los comandos de instalación se entregan como texto; no se ejecutan.
Se recomienda una biblioteca R aislada. fhircore 0.0.0.9000 está fijado al commit `566d1e37f53fc86b8ea52c3c55ab63e4edc7099d` para comprobar metadatos; el ejemplo sintético todavía no utiliza sus contratos.

## Ejemplo integrado sintético

```r
stack_demo()          # sólo el plan
stack_check(strict = TRUE)
stack_demo(run = TRUE)
```

La ejecución requiere tres paquetes fijados y DBI/RSQLite. Construye dos
recursos Patient ficticios, escribe NDJSON temporal, proyecta un ViewDefinition
a SQLite en memoria y verifica que la repetición no duplique la carga.
No escribe a un servidor FHIR ni utiliza datos reales. La validación depende
del workflow dedicado y no se presupone superada.

## Siguientes pasos

1. Verificar fhircore e incorporar contratos comunes mediante pruebas de paridad.
2. Validar nuevas versiones mediante manifiestos y commits explícitos.
3. Probar perfiles, conectores y estándares en entornos sintéticos aislados.
4. Publicar un metapaquete CRAN cuando existan dependencias publicadas y
   políticas claras de compatibilidad.

Licencia MIT. Ronald Fabricio Salas Guerrero ·
[ORCID](https://orcid.org/0000-0001-5077-1522).

## Evaluación institucional

Consulte las [pruebas de volumen sintético](benchmarks/README.md) y la [lista de preparación institucional](INSTITUTIONAL-READINESS.md). No equivalen a homologación clínica, autorización gubernamental ni cumplimiento normativo.
