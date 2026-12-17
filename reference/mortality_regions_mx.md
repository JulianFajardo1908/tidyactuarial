# Central death rates for world regions, 2019 and 2021

Official single-age central death rates \\m_x\\ from the United Nations
World Population Prospects 2024 for the same 95 countries and aggregates
as
[`mortality_regions`](https://julianfajardo1908.github.io/tidyactuarial/reference/mortality_regions.md),
for the years 2019 and 2021. Together with the 2023 rates in
`mortality_regions`, they allow comparing period life tables before,
during and after COVID-19.

## Usage

``` r
mortality_regions_mx
```

## Format

A tibble with 57,570 rows and 11 columns:

- location_code, location, iso3, level, region, subregion:

  Area identifiers and geographic labels, identical to those of
  `mortality_regions`.

- year:

  Calendar year of the period estimate.

- sex:

  `"male"`, `"female"` or `"both"`.

- x:

  Exact age at the start of the interval, 0 to 100.

- open_interval:

  `TRUE` for the open interval 100+.

- mx:

  Published central death rate per person-year.

## Source

United Nations, Department of Economic and Social Affairs, Population
Division (2024). World Population Prospects 2024, object `mx1dt` of the
official R package `wpp2024` version 1.1-3,
<https://github.com/PPgp/wpp2024>. Data attribution: United Nations, CC
BY 3.0 IGO <https://creativecommons.org/licenses/by/3.0/igo/>. No
endorsement by the United Nations is implied.

## Details

Only published rates are distributed: no \\q_x\\, \\l_x\\ or \\e_x\\ is
reconstructed. Converting \\m_x\\ into \\q_x\\ requires an assumption
about \\a_x\\;
[`lifetable`](https://julianfajardo1908.github.io/tidyactuarial/reference/lifetable.md)
uses `ax = 0.5` by default, so its \\e_x\\ can differ slightly from the
official values in `mortality_regions`. The same source reproduces
`mortality_regions$mx` exactly for 2023. Drop the open interval
(`x < 100`) or close it explicitly before whole-life valuation.

## Examples

``` r
colombia <- subset(mortality_regions_mx,
                   location == "Colombia" & sex == "both" & x < 100)
e0 <- sapply(c(2019, 2021), function(y) {
  d <- colombia[colombia$year == y, ]
  e_x(lifetable(x = d$x, mx = d$mx, radix = 1e5), x = 0)
})
setNames(round(e0, 2), c(2019, 2021))
#>  2019  2021 
#> 76.28 72.19 
```
