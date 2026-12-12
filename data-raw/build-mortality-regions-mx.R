# From the package root:
#   Rscript data-raw/build-mortality-regions-mx.R PATH/TO/wpp2024/data/mx1dt.rda
# mx1dt.rda comes from the UN Population Division's own R package wpp2024
# (https://github.com/PPgp/wpp2024, version 1.1-3, CC BY 3.0 IGO).
# Only published single-age central death rates are kept; nothing is
# reconstructed or smoothed. Its 2023 rates must equal mortality_regions$mx.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L, file.exists(args[1L]))
env <- new.env()
load(args[1L], envir = env)
mx1dt <- as.data.frame(env$mx1dt)
load("data/mortality_regions.rda")
meta <- unique(as.data.frame(mortality_regions)[c(
  "location_code", "location", "iso3", "level", "region", "subregion")])
stopifnot(nrow(meta) == 95L, !anyDuplicated(meta$location_code))
# 2023 is omitted: it already ships as mortality_regions$mx.
years <- c(2019L, 2021L)
z <- mx1dt[mx1dt$year %in% years & mx1dt$country_code %in% meta$location_code, ]
sexes <- c(male = "mxM", female = "mxF", both = "mxB")
out <- do.call(rbind, lapply(names(sexes), function(s) data.frame(
  location_code = as.integer(z$country_code), year = as.integer(z$year),
  sex = s, x = as.integer(z$age), mx = as.numeric(z[[sexes[[s]]]]))))
out <- merge(meta, out, by = "location_code", sort = FALSE)
out$open_interval <- out$x == 100L
out <- out[order(out$location_code, out$year, match(out$sex, names(sexes)), out$x),
           c("location_code", "location", "iso3", "level", "region", "subregion",
             "year", "sex", "x", "open_interval", "mx")]
rownames(out) <- NULL
stopifnot(nrow(out) == 95L * length(years) * 3L * 101L, !anyNA(out$mx),
          all(out$mx > 0), all(is.finite(out$mx)))
# Provenance check: the same object reproduces the shipped 2023 rates.
r <- as.data.frame(mortality_regions)
m23 <- mx1dt[mx1dt$year == 2023L, ]
j <- match(paste(r$location_code, r$x), paste(m23$country_code, m23$age))
stopifnot(!anyNA(j), identical(
  ifelse(r$sex == "male", m23$mxM[j], ifelse(r$sex == "female", m23$mxF[j], m23$mxB[j])),
  r$mx))
mortality_regions_mx <- tibble::as_tibble(out)
save(mortality_regions_mx, file = "data/mortality_regions_mx.rda",
     compress = "xz", version = 2)
