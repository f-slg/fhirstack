# Fictional eligibility denominator defined at source, not inferred from FHIR
# dose records. Patient identifiers are random per isolated CI container.
patients <- paste0("demo-p", 1:3, "-", marker)
enc_id <- paste0("demo-e-", marker)
obs_id <- paste0("demo-o-", marker)
report_id <- paste0("demo-d-", marker)
vacc_ids <- paste0("demo-v", 1:2, "-", marker)
system <- "https://example.invalid/synthetic-cohort"
start <- "2026-01-15T09:00:00Z"
end <- "2026-01-15T10:00:00Z"
notified <- "2026-01-15T09:30:00Z"
dose_date <- "2026-01-16T08:00:00Z"
source <- function(data, type, fields, constants = list(), references = NULL) {
  args <- list(type, fields = fields, constants = constants)
  if (!is.null(references)) args$references <- references
  fhirbuild::build_source(data, do.call(fhirbuild::build_mapping, args))
}
p <- source(data.frame(id = patients, ident = patients), "Patient",
  c(id = "id", "identifier[0].value" = "ident"),
  list("identifier[0].system" = system))
e <- source(data.frame(id = enc_id, patient = patients[1]), "Encounter",
  c(id = "id", "subject.reference" = "patient"),
  list(status = "finished", "class.system" = "http://terminology.hl7.org/CodeSystem/v3-ActCode",
       "class.code" = "AMB", "period.start" = start, "period.end" = end),
  c("subject.reference" = "Patient"))
o <- source(data.frame(id = obs_id, patient = patients[1], encounter = enc_id), "Observation",
  c(id = "id", "subject.reference" = "patient", "encounter.reference" = "encounter"),
  list(status = "final", "code.text" = "Synthetic notification observation",
       effectiveDateTime = notified, "valueCodeableConcept.text" = "Synthetic signal"),
  c("subject.reference" = "Patient", "encounter.reference" = "Encounter"))
d <- source(data.frame(id = report_id, patient = patients[1], encounter = enc_id, observation = obs_id),
  "DiagnosticReport", c(id = "id", "subject.reference" = "patient",
    "encounter.reference" = "encounter", "result[0].reference" = "observation"),
  list(status = "final", "code.text" = "Synthetic diagnostic report", effectiveDateTime = notified),
  c("subject.reference" = "Patient", "encounter.reference" = "Encounter",
    "result[0].reference" = "Observation"))
v1 <- source(data.frame(id = vacc_ids[1], patient = patients[1]), "Immunization",
  c(id = "id", "patient.reference" = "patient"),
  list(status = "completed", "vaccineCode.coding[0].system" = "http://hl7.org/fhir/sid/cvx",
       "vaccineCode.coding[0].code" = "141", occurrenceDateTime = dose_date),
  c("patient.reference" = "Patient"))
v2 <- source(data.frame(id = vacc_ids[2], patient = patients[2]), "Immunization",
  c(id = "id", "patient.reference" = "patient"),
  list(status = "not-done", "statusReason.text" = "Synthetic deferred dose",
       "vaccineCode.coding[0].system" = "http://hl7.org/fhir/sid/cvx",
       "vaccineCode.coding[0].code" = "141", occurrenceDateTime = dose_date),
  c("patient.reference" = "Patient"))
graph <- fhirbuild::build_graph(list(patients = p, encounter = e, notification = o,
                                    report = d, completed = v1, deferred = v2))
fixture <- tempfile(fileext = ".ndjson")
output <- tempfile(fileext = ".ndjson")
fhirbuild::build_write(graph, fixture)
