# Colombian mortality tables

A tidy collection of Colombian mortality tables for life-contingency
examples. The dataset includes regulatory and pedagogical mortality
tables used in Colombian actuarial applications.

## Usage

``` r
mortality_colombia_tables
```

## Format

A tibble with 546 rows and 12 variables:

- table_id:

  Mortality table identifier.

- sex:

  Sex category, typically `"male"` or `"female"`.

- x:

  Integer actuarial age.

- lx:

  Number of survivors at exact age `x`.

- dx:

  Expected number of deaths between ages `x` and `x + 1`.

- qx:

  One-year death probability between ages `x` and `x + 1`.

- px:

  One-year survival probability between ages `x` and `x + 1`.

- mu_x:

  Force of mortality at age `x`, when available.

- ex:

  Complete life expectancy at age `x`, when available.

- source:

  Source identifier or reference.

- qx_calc:

  Death probability recalculated from `lx` and `dx`, when available.

- qx_diff:

  Difference between reported `qx` and recalculated `qx`, when
  available.

## Source

Colombian mortality tables cleaned for tidyactuarial examples. Source
identifiers are provided in the `source` column.

## Details

Since version 0.2.2 the dataset contains three tables, each by sex:
`RV08_Rentistas_2005_2008` (SFC Resolution 1555 of 2010),
`Asegurados_1998_2003` (SFC Resolution 1112 of 2007) and `BEPS_2014`
(SFC Resolution 0110 of 2014). Version 0.2.1 also shipped
`Asegurados_1984_1988`, `Mortalidad_invalidos_1980_1989` and
`Rentistas_RV89_ISS_1980_1989`; those rows were damaged during
extraction (missing ages, increasing `lx`, spurious zero `qx`) and were
withdrawn. They will return only after verification against the original
resolutions.

The dataset is intended for actuarial examples involving Colombian
mortality tables, survival probabilities, life annuities, life insurance
present values, and validation of life-table calculations.

The variable names follow the compact actuarial notation used throughout
`tidyactuarial`: `x` denotes age, `lx` the number of lives, `dx` the
number of deaths, `qx` the one-year death probability, `px` the one-year
survival probability, `mu_x` the force of mortality, and `ex` the life
expectancy at age `x`.

The variables `qx_calc` and `qx_diff` are included as validation aids.
They allow users to compare reported death probabilities against
probabilities reconstructed from `lx` and `dx`.

Some tables may start at different initial ages, use different terminal
ages, or use different radix values. Users should filter the desired
table and sex before passing the data to life-contingency functions.

## Examples

``` r
data(mortality_colombia_tables)

head(mortality_colombia_tables)
#> # A tibble: 6 × 12
#>   table_id     sex       x     lx    dx      qx    px  mu_x    ex source qx_calc
#>   <chr>        <chr> <int>  <dbl> <dbl>   <dbl> <dbl> <dbl> <dbl> <chr>    <dbl>
#> 1 Asegurados_… fema…    20 100000   130 0.0013  0.999    NA  57.4 r1112… 0.0013 
#> 2 Asegurados_… fema…    21  99870   134 0.00134 0.999    NA  56.5 r1112… 0.00134
#> 3 Asegurados_… fema…    22  99736   138 0.00138 0.999    NA  55.5 r1112… 0.00138
#> 4 Asegurados_… fema…    23  99598   141 0.00142 0.999    NA  54.6 r1112… 0.00142
#> 5 Asegurados_… fema…    24  99457   145 0.00146 0.999    NA  53.7 r1112… 0.00146
#> 6 Asegurados_… fema…    25  99312   148 0.00149 0.999    NA  52.8 r1112… 0.00149
#> # ℹ 1 more variable: qx_diff <dbl>

mortality_colombia_tables |>
  dplyr::count(table_id, sex)
#> # A tibble: 6 × 3
#>   table_id                 sex        n
#>   <chr>                    <chr>  <int>
#> 1 Asegurados_1998_2003     female    81
#> 2 Asegurados_1998_2003     male      81
#> 3 BEPS_2014                female    96
#> 4 BEPS_2014                male      96
#> 5 RV08_Rentistas_2005_2008 female    96
#> 6 RV08_Rentistas_2005_2008 male      96

rv08_male <- mortality_colombia_tables |>
  dplyr::filter(table_id == "RV08_Rentistas_2005_2008", sex == "male") |>
  dplyr::select(x, lx, dx, qx, px, mu_x, ex)

head(rv08_male)
#> # A tibble: 6 × 7
#>       x      lx    dx       qx    px  mu_x    ex
#>   <int>   <dbl> <dbl>    <dbl> <dbl> <dbl> <dbl>
#> 1    15 1000000   485 0.000485 1.000    NA  64.8
#> 2    16  999515   496 0.000496 1.000    NA  63.9
#> 3    17  999019   509 0.000509 0.999    NA  62.9
#> 4    18  998510   522 0.000523 0.999    NA  61.9
#> 5    19  997988   537 0.000538 0.999    NA  60.9
#> 6    20  997451   553 0.000554 0.999    NA  60  
```
