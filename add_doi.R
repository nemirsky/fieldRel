# add_doi.R -- after Zenodo has minted the DOI, write it into the citation files and the README, then commit and push.
#   doi <- "10.5281/zenodo.1234567"      # the *concept* DOI (covers all versions), shown on the Zenodo record page
#   source("add_doi.R")
if (!exists("doi") || !grepl("^10\\.5281/zenodo\\.[0-9]+$", doi)) stop('set  doi <- "10.5281/zenodo.NNNNNNN"  first')

cff <- readLines("CITATION.cff", warn = FALSE)
cff <- cff[!grepl("^doi:", cff)]
cff <- append(cff, paste0("doi: ", doi), after = grep("^repository-code:", cff))
writeLines(cff, "CITATION.cff")

cit <- readLines("inst/CITATION", warn = FALSE)
cit <- cit[!grepl("^  doi ", cit)]
cit <- append(cit, sprintf('  doi     = "%s",', doi), after = grep("^  url ", cit))
cit <- gsub("https://github.com/nemirsky/fieldRel\")", sprintf("https://doi.org/%s\")", doi), cit, fixed = TRUE)
writeLines(cit, "inst/CITATION")

readme <- readLines("README.md", warn = FALSE)
readme <- readme[!grepl("zenodo.org/badge", readme)]
readme <- append(readme, sprintf("[![DOI](https://zenodo.org/badge/DOI/%s.svg)](https://doi.org/%s)", doi, doi), after = grep("<!-- badges: end -->", readme) - 1)
writeLines(readme, "README.md")
cat("DOI", doi, "written into CITATION.cff, inst/CITATION and README.md. Now commit and push (GitHub Desktop).\n")
