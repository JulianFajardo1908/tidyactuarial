# tidyactuarial 0.3.0 candidate

New functions `financial_contract()`, `add_annuity()`,
`contract_cash_flows()` and `risk_premium()`, plus corrections; see NEWS.
`insurance_x()` and `insurance_xy()` now read the insurance stored in a
contract, which used to be ignored; an option restores the previous result.
No exported function was removed.

## Local check (Ubuntu 24.04, R 4.3.3, restricted network)

- testthat: 8622 expectations passed; no failures, warnings or skips.
- `R CMD check --as-cran` on the built tarball (3,533,883 bytes), with
  `_R_CHECK_CRAN_INCOMING_REMOTE_=false`: 0 errors, 0 warnings, 2 NOTEs
  (installed size 5.2 MB, of which data 2.6 MB; "unable to verify current
  time", from the blocked network).
- To be repeated on Windows with internet before submission. URLs have not
  been checked.

Prepared for review. No CRAN submission has been made.

# Previous: tidyactuarial 0.2.2 candidate

Bug-fix and data release; see NEWS. Two-life whole-life valuation now
honours an explicit terminal closure in insurance, annuities, premiums and
reserves; TVaR and stop-loss use the omitted-tail moment on Panjer and
convolution grids and refuse results that rounding cannot certify; three
damaged Colombian tables were withdrawn; and `mortality_regions_mx` adds
published UN WPP 2024 central death rates (CC BY 3.0 IGO, attribution in
inst/COPYRIGHTS, which now also covers the two UN world samples).

## Local check (Ubuntu 24.04, R 4.3.3, restricted network)

- Rd regenerated with roxygen2 8.1.0 (the version in DESCRIPTION).
- testthat: 7925 expectations passed; no failures, warnings or skips.
- `R CMD check --as-cran` on the built tarball (3,436,763 bytes), with
  `_R_CHECK_CRAN_INCOMING_REMOTE_=false`: 0 errors, 0 warnings, 1 NOTE
  ("unable to verify current time", from the blocked network). Examples,
  tests, vignettes and the PDF manual pass.
- Installed size: 5116 KB locally, just under the 5 MB threshold; data
  account for 2.6 MB of xz-compressed published values. R >= 4.5 reports
  this check as INFO. GitHub Actions report 6.0 MB because the workflow sets
  `R_KEEP_PKG_SOURCE=yes`, which only the R 4.2.0 job shows as a NOTE.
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
