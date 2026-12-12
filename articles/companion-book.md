# Companion book: Matemática actuarial con R y tidyactuarial

*Matemática actuarial con R y tidyactuarial* is a Spanish-language
textbook written alongside this package. Each chapter develops the
actuarial notation and the derivations first, and then reproduces every
example in R with pipes and `tidyactuarial` functions, so the formula on
the page and the code that computes it can be read side by side.

## Volume 1: Teoría del interés

Volume 1 is available online at
<https://julianfajardo1908.github.io/libro-tidyactuarial/>.

| Chapter | Topic | Main functions |
|----|----|----|
| 1 | Interest rates | [`accumulation_factor()`](https://julianfajardo1908.github.io/tidyactuarial/reference/accumulation_factor.md), [`discount_factor()`](https://julianfajardo1908.github.io/tidyactuarial/reference/discount_factor.md), [`interest_equivalents()`](https://julianfajardo1908.github.io/tidyactuarial/reference/interest_equivalents.md) |
| 2 | Equations of value | [`present_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/present_value.md), [`future_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/future_value.md), [`solve_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/solve_value.md) |
| 3 | Annuities certain | [`a_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/a_angle.md), [`s_angle()`](https://julianfajardo1908.github.io/tidyactuarial/reference/s_angle.md) |
| 4 | Varying and continuous annuities | [`annuity_arith()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_arith.md), [`annuity_geom()`](https://julianfajardo1908.github.io/tidyactuarial/reference/annuity_geom.md) |
| 5 | Loan amortization | [`amort_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/amort_schedule.md), [`sinking_fund_schedule()`](https://julianfajardo1908.github.io/tidyactuarial/reference/sinking_fund_schedule.md) |
| 6 | Bonds | [`bond_price()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_price.md), [`bond_ytm()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_ytm.md), [`bond_book_value()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_book_value.md) |
| 7 | Duration, convexity, and immunization | [`bond_duration()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_duration.md), [`bond_convexity()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bond_convexity.md), [`immunize_duration()`](https://julianfajardo1908.github.io/tidyactuarial/reference/immunize_duration.md) |
| 8 | Spot and forward curves | [`bootstrap_spot_curve()`](https://julianfajardo1908.github.io/tidyactuarial/reference/bootstrap_spot_curve.md), [`forward_curve()`](https://julianfajardo1908.github.io/tidyactuarial/reference/forward_curve.md), [`par_rate()`](https://julianfajardo1908.github.io/tidyactuarial/reference/par_rate.md) |

Later volumes will cover life contingencies (survival models, life
insurance, annuities, premiums, and reserves) and multiple-life
contingencies.

## License

The book text is licensed under CC BY-NC-ND 4.0; the code in the book is
licensed under MIT.

## En español

El libro *Matemática actuarial con R y tidyactuarial* acompaña a este
paquete. El tomo 1, *Teoría del interés* (capítulos 1 a 8), se puede
leer en línea en
<https://julianfajardo1908.github.io/libro-tidyactuarial/>.
