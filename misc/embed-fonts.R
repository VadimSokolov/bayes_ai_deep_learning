# R's pdf device names Helvetica and Symbol in a figure without embedding them, and KDP wants every font of the interior embedded.
# Ghostscript adds the font programs after the figure is written. The drawing stays as it is, raster images are copied without
# resampling or JPEG, so the figure looks the same. misc/common.qmd calls embed_pdf_fonts() for every figure of a chunk, and
#   Rscript misc/embed-fonts.R DIR...
# does the same for the PDF figures below each DIR (_freeze, results, the *_files folders) that were made before.
pdf_names_unembedded_fonts <- function(path) {
  grepl("\\.pdf$", path, ignore.case = TRUE) && file.exists(path) &&
    any(grepl("/BaseFont */(Helvetica|Times|Courier|Symbol|ZapfDingbats)", readLines(path, warn = FALSE, encoding = "bytes"), useBytes = TRUE))
}

embed_pdf_fonts <- function(path) {
  for (f in path[vapply(path, pdf_names_unembedded_fonts, NA)]) {
    if (!nzchar(tools::find_gs_cmd())) {
      warning("Ghostscript not found: the fonts of ", f, " are not embedded")
      next
    }
    grDevices::embedFonts(f, options = c(
      "-dPDFSETTINGS=/prepress", "-dEmbedAllFonts=true", "-dSubsetFonts=true", "-dCompatibilityLevel=1.5",
      "-dDownsampleColorImages=false", "-dDownsampleGrayImages=false", "-dDownsampleMonoImages=false",
      "-dAutoFilterColorImages=false", "-dColorImageFilter=/FlateEncode",
      "-dAutoFilterGrayImages=false", "-dGrayImageFilter=/FlateEncode"
    ))
  }
  invisible(path)
}

if (sys.nframe() == 0L) {
  files <- unlist(lapply(commandArgs(trailingOnly = TRUE), list.files, pattern = "\\.pdf$", recursive = TRUE, full.names = TRUE))
  todo <- files[vapply(files, pdf_names_unembedded_fonts, NA)]
  for (f in todo) embed_pdf_fonts(f)
  cat(length(todo), "of", length(files), "PDF files had fonts that were not embedded\n")
}
