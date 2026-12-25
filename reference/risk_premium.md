# Premium principles for a collective risk

Loads the expected aggregate loss of a collective risk model with one of
the classical premium principles. Moments come from
[`aggregate_moments()`](https://julianfajardo1908.github.io/tidyactuarial/reference/aggregate_moments.md);
nothing is simulated or discretized.

## Usage

``` r
risk_premium(x, principle = "net", theta = 0)
```

## Arguments

- x:

  A `tidyact_collective_risk_spec` from
  [`collective_risk_spec()`](https://julianfajardo1908.github.io/tidyactuarial/reference/collective_risk_spec.md).

- principle:

  Character vector with one or more of `"net"`, `"expected_value"`,
  `"variance"` and `"standard_deviation"`.

- theta:

  Nonnegative loading, one value or one per principle. It is ignored by
  `"net"`. The same number means something different in each principle;
  see the units below.

## Value

A
[`tibble::tibble()`](https://tibble.tidyverse.org/reference/tibble.html)
with one row per principle and columns `principle`, `theta`, `mean`,
`variance`, `loading` (premium minus mean), `premium` and `status` (as
in
[`aggregate_moments()`](https://julianfajardo1908.github.io/tidyactuarial/reference/aggregate_moments.md)).

## Details

|  |  |  |
|----|----|----|
| Principle | Premium | Unit of `theta` |
| `"net"` | \\E\[S\]\\ | not used |
| `"expected_value"` | \\(1+\theta)E\[S\]\\ | none, a proportion |
| `"variance"` | \\E\[S\]+\theta\\\mathrm{Var}(S)\\ | 1 / currency |
| `"standard_deviation"` | \\E\[S\]+\theta\sqrt{\mathrm{Var}(S)}\\ | none, a multiple |

Changing the currency of the severities therefore requires converting
the `theta` of the variance principle.

The premium covers the aggregate loss of the period of the frequency
model. It contains no expenses, taxes or profit, and no principle is a
solvency criterion by itself.

`"net"` and `"expected_value"` need only \\E\[S\]\\: their premium is
finite even if the variance is infinite or undefined, and the column
`variance` then reports that moment without affecting them. The same
holds for `theta = 0`. If a required moment is infinite or cannot be
represented, the premium is `Inf` or `NA` with the `status` of that
moment, never a finite number.

## References

Kaas, R., Goovaerts, M., Dhaene, J. and Denuit, M. (2008). *Modern
Actuarial Risk Theory: Using R*, 2nd ed. Springer.

## See also

[`aggregate_moments()`](https://julianfajardo1908.github.io/tidyactuarial/reference/aggregate_moments.md),
[`stop_loss_premium()`](https://julianfajardo1908.github.io/tidyactuarial/reference/stop_loss_premium.md)

## Examples

``` r
model <- collective_risk_spec(
  frequency_spec("poisson", lambda = 3),
  severity_spec("discrete", values = c(1, 2, 5), probs = c(0.5, 0.3, 0.2))
)

risk_premium(model)
#> # A tibble: 1 × 7
#>   principle theta  mean variance loading premium status
#>   <chr>     <dbl> <dbl>    <dbl>   <dbl>   <dbl> <chr> 
#> 1 net           0   6.3     20.1       0     6.3 finite
risk_premium(
  model,
  principle = c("expected_value", "variance", "standard_deviation"),
  theta = c(0.2, 0.05, 0.3)
)
#> # A tibble: 3 × 7
#>   principle          theta  mean variance loading premium status
#>   <chr>              <dbl> <dbl>    <dbl>   <dbl>   <dbl> <chr> 
#> 1 expected_value      0.2    6.3     20.1    1.26    7.56 finite
#> 2 variance            0.05   6.3     20.1    1.01    7.31 finite
#> 3 standard_deviation  0.3    6.3     20.1    1.34    7.64 finite
```
