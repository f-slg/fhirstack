# Hexágono de fhirstack, de la misma familia que el de fhirviews.
# Rscript data-raw/logo.R genera man/figures/logo.png (necesita la fuente Inter).

library(grid)

fondo  <- "#1F4FA3"
dorado <- "#FDBF2D"
blanco <- "#FFFFFF"


dir.create("man/figures", showWarnings = FALSE, recursive = TRUE)
png("man/figures/logo.png", width = 1040, height = 1200, bg = "transparent", type = "cairo")
escala <- 96 / 72  # lwd 1 = 1/96 de pulgada; el dispositivo va a 72 ppp
grid.newpage()
pushViewport(viewport(xscale = c(0, 1040), yscale = c(0, 1200)))
ang <- pi / 2 + (0:5) * pi / 3
grid.polygon(520 + 596 * cos(ang), 600 + 596 * sin(ang), default.units = "native", gp = gpar(fill = dorado, col = NA))
grid.polygon(520 + 566 * cos(ang), 600 + 566 * sin(ang), default.units = "native", gp = gpar(fill = fondo, col = NA))

# Ícono: las capas de la familia, una sobre otra
capa <- function(y, color) {
  grid.polygon(520 + c(0, 235, 0, -235), y + c(105, 0, -105, 0), default.units = "native",
               gp = gpar(fill = color, col = fondo, lwd = 20 * escala, linejoin = "mitre"))
}
capa(700, blanco)
capa(775, blanco)
capa(850, dorado)

grid.text("fhirstack", 520, 455, default.units = "native",
          gp = gpar(col = blanco, fontfamily = "Inter", fontface = "bold", fontsize = 178))
grid.text("FHIR toolkit in R", 520, 318, default.units = "native",
          gp = gpar(col = blanco, fontfamily = "Inter", fontface = "bold", fontsize = 60))
invisible(dev.off())
