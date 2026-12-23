#' Payment units of annuities and premiums
#'
#' @description
#' Two conventions coexist in the package, and both are kept. A financial
#' annuity pays **one unit at each payment date**; a life annuity pays **one
#' unit per year**, that is, `1 / k` at each of its `k` yearly dates.
#'
#' @details
#' With `k` payments a year:
#'
#' | Functions | Amount at each date | Result |
#' |---|---|---|
#' | [a_angle()], [s_angle()] | 1 | value per unit of each payment |
#' | [annuity_arith()], [annuity_geom()] | first payment `P1`, then the pattern | monetary value |
#' | [annuity_x()], [annuity_xy()], [annuity_multi()] | `1 / k` | value per unit of annual rate |
#' | the same functions on a [life_contract()] with an annuity | `benefit / k` | monetary value |
#' | [premium_x()], [premium_xy()] | `P / k` | annualized premium `P` |
#' | [premium_gross()] | `G / k` | annualized gross premium |
#' | [reserve_x()], [reserve_xy()] | `P / k`, with `P` annualized | monetary reserve |
#' | [mc_annuity()], [simulate_annuity_x()] | `payment` | present value of those payments |
#'
#' Hence, without mortality and with the same rate, dates and term, the life
#' annuity equals `a_angle() / k`. `output = "summary"` in [premium_x()] and
#' [premium_xy()] returns both `premium_annualized` and `premium_per_payment`.
#' [mc_premium()] returns the coefficient of the simulated annuity in `P`, and
#' the two amounts under those same names. To simulate the unit of
#' [annuity_x()] use `payment = 1 / k`.
#'
#' **Contracts are in money.** A component stored in a [life_contract()] has a
#' `benefit`, so [insurance_x()], [annuity_x()], [simulate_annuity_x()] and
#' [contract_cash_flows()] all value that amount. The classic calls, with a life
#' table, keep returning the factor of one unit per year.
#'
#' @examples
#' # Nobody dies between 60 and 70: 12 payments a year for 5 years
#' lt <- data.frame(x = 60:70, lx = 1000)
#' annuity_x(lt, x = 60, i = 0.05, n = 5, k = 12)
#' a_angle(n = 5, i = 0.05, k = 12) / 12
#'
#' # The factor of one unit a year, and the money of a stored pension of 1200
#' pension <- life_contract(lt, x = 60, i = 0.05) |> add_annuity(benefit = 1200, n = 5, k = 12)
#' annuity_x(pension)
#' 1200 * annuity_x(lt, x = 60, i = 0.05, n = 5, k = 12)
#'
#' # The same premium, per year and per monthly payment
#' premium_x(soa08lt, x = 40, i = 0.06, type = "term", n = 20,
#'           benefit = 100000, k = 12, output = "summary")
#'
#' @family annuities
#' @name payment_units
#' @md
NULL
