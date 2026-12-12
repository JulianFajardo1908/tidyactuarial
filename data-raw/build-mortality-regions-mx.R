# From the package root:
#   Rscript data-raw/build-mortality-regions-mx.R PATH/TO/wpp2024/data/mx1dt.rda
# mx1dt.rda comes from the UN Population Division's own R package wpp2024
# (https://github.com/PPgp/wpp2024, version 1.1-3, CC BY 3.0 IGO).
# Only published single-age central death rates are kept; nothing is
# reconstructed or smoothed. The 2023 slice must equal mortality_regions$mx.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) == 1L, file.exists(args[1L]))
env <- new.env()
load(args[1L], envir = env)
mx1dt <- as.data.frame(env$mx1dt)
load("data/mortality_regions.rda")
meta <- unique(as.data.frame(mortality_regions)[c(
  "location_code", "location", "iso3", "level", "region", "subregion")])
stopifnot(nrow(meta) == 95L, !anyDuplicated(meta$location_code))
years <- c(2000L, 2010L, 2019L, 2020L, 2021L, 2022L, 2023L)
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
r <- as.data.frame(mortality_regions)
check <- out[out$year == 2023L, ]
j <- match(paste(r$location_code, r$sex, r$x),
           paste(check$location_code, check$sex, check$x))
stopifnot(!anyNA(j), identical(check$mx[j], r$mx))
mortality_regions_mx <- tibble::as_tibble(out)
save(mortality_regions_mx, file = "data/mortality_regions_mx.rda",
     compress = "xz", version = 2)
