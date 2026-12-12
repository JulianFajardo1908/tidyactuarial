# tidyactuarial 0.2.2 candidate

Bug-fix and data release; see NEWS. Two-life whole-life valuation now
honours an explicit terminal closure, TVaR and stop-loss use the exact
omitted-tail moment on Panjer/convolution grids, three damaged Colombian
tables were withdrawn, and `mortality_regions_mx` adds published UN WPP
2024 central death rates (CC BY 3.0 IGO, attribution in inst/COPYRIGHTS).

## Local check (Linux, R 4.3.3, no internet)

- `R CMD check --as-cran --no-manual`: tests, examples and vignettes pass.
- NOTE: installed size is 5.7Mb, of which data is 3.3Mb. The data are
  xz-compressed mortality tables used throughout the examples and
  vignettes. Remaining NOTEs and the locale WARNING came only from the
  offline build environment (CRAN incoming, URL and time checks).
- To be repeated on Windows with internet before submission.

# Previous: tidyactuarial 0.2.1 candidate

Adds an attributed selection of 2023 UN World Population Prospects 2024
period life tables, three published dog/cat tables, and a short data-use
vignette. Open intervals remain explicitly identified and existing data
objects are unchanged. Previously validated multiple-life improvements
are also included: e_xy accepts distinct tables and a canonical status
selector, and annuity_multi uses each life's years of observed support.
Legacy cohort calls retain compatibility. See NEWS for the exact scope.
MASS is suggested for an optional example; its observations are not
copied. The UN and veterinary data licences and attribution are in
inst/COPYRIGHTS.

## Local check

- Windows, R 4.6.1, locale C, existing dependency library and RStudio Pandoc.
- `devtools::document()` and `devtools::test()`: 7618 passed; no failures,
  warnings or skips. 36 expectations cover the new datasets and 128
  cover the included multiple-life changes.
- `devtools::check()` ran R CMD build and R CMD check on the resulting
  0.2.1 source tarball with `--as-cran --no-manual`. The devtools
  configuration disabled CRAN incoming checks (including remote checks);
  no datasets are downloaded during checks.
- 0 errors, 0 warnings, 0 notes; 7618 installed expectations passed.
  Examples and all five vignettes, including their rebuild, passed.
- Source archive: 3032579 bytes, SHA-256
  `C10DFB9B4CEBC085749BF4F3522E48C49BA8D8F1AA18B31A5328A335836979E9`.
  427 files matched the checkout; raw inputs, maintainer scripts and
  audit records are excluded from the archive.

Prepared for review. No CRAN submission has been made.
