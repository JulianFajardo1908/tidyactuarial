#' Premium principles for a collective risk
#'
#' @md
#' @description
#' Loads the expected aggregate loss of a collective risk model with one of the
#' classical premium principles. Moments come from [aggregate_moments()]; nothing
#' is simulated or discretized.
#'
#' @param x A `tidyact_collective_risk_spec` from [collective_risk_spec()].
#' @param principle Character vector with one or more of `"net"`,
#'   `"expected_value"`, `"variance"` and `"standard_deviation"`.
#' @param theta Nonnegative loading, one value or one per principle. It is
#'   ignored by `"net"`. The same number means something different in each
#'   principle; see the units below.
#'
#' @details
#' | Principle | Premium | Unit of `theta` |
#' |---|---|---|
#' | `"net"` | \eqn{E[S]} | not used |
#' | `"expected_value"` | \eqn{(1+\theta)E[S]} | none, a proportion |
#' | `"variance"` | \eqn{E[S]+\theta\,\mathrm{Var}(S)} | 1 / currency |
#' | `"standard_deviation"` | \eqn{E[S]+\theta\sqrt{\mathrm{Var}(S)}} | none, a multiple |
#'
#' Changing the currency of the severities therefore requires converting the
#' `theta` of the variance principle.
#'
#' The premium covers the aggregate loss of the period of the frequency model.
#' It contains no expenses, taxes or profit, and no principle is a solvency
#' criterion by itself.
#'
#' `"net"` and `"expected_value"` need only \eqn{E[S]}: their premium is finite
#' even if the variance is infinite or undefined, and the column `variance` then
#' reports that moment without affecting them. The same holds for `theta = 0`.
#' If a required moment is infinite or cannot be represented, the premium is
#' `Inf` or `NA` with the `status` of that moment, never a finite number.
#'
#' @return A [tibble::tibble()] with one row per principle and columns
#'   `principle`, `theta`, `mean`, `variance`, `loading` (premium minus mean),
#'   `premium` and `status` (as in [aggregate_moments()]).
#'
#' @references
#' Kaas, R., Goovaerts, M., Dhaene, J. and Denuit, M. (2008). *Modern Actuarial
#' Risk Theory: Using R*, 2nd ed. Springer.
#'
#' @seealso [aggregate_moments()], [stop_loss_premium()]
#'
#' @examples
#' model <- collective_risk_spec(
#'   frequency_spec("poisson", lambda = 3),
#'   severity_spec("discrete", values = c(1, 2, 5), probs = c(0.5, 0.3, 0.2))
#' )
#'
#' risk_premium(model)
#' risk_premium(
#'   model,
#'   principle = c("expected_value", "variance", "standard_deviation"),
#'   theta = c(0.2, 0.05, 0.3)
#' )
#'
#' @export
risk_premium <- function(x, principle = "net", theta = 0) {
  if (!inherits(x, "tidyact_collective_risk_spec")) {
    stop("`x` must be a `tidyact_collective_risk_spec` object.", call. = FALSE)
  }
  allowed <- c("net", "expected_value", "variance", "standard_deviation")
  if (!is.character(principle) || !length(principle) || !all(principle %in% allowed)) {
    stop("`principle` must contain only: ", paste(allowed, collapse = ", "), ".",
         call. = FALSE)
  }
  if (!is.numeric(theta) || !length(theta) %in% c(1L, length(principle)) ||
      any(!is.finite(theta)) || any(theta < 0)) {
    stop("`theta` must be finite and nonnegative, with length 1 or that of `principle`.",
         call. = FALSE)
  }
  theta <- rep_len(theta, length(principle))
  theta[principle == "net"] <- 0

  mean <- aggregate_moments(x, 1, "raw")
  # A zero loading does not need the variance to exist.
  spread <- principle %in% c("variance", "standard_deviation") & theta > 0
  variance <- if (any(spread)) aggregate_moments(x, 2, "central") else tryCatch(
    # Only reported: a model without a second moment still has these premiums.
    aggregate_moments(x, 2, "central"),
    error = function(e) list(value = NA_real_, status = "undefined")
  )
  loading <- numeric(length(principle))
  proportional <- principle == "expected_value" & theta > 0
  loading[proportional] <- theta[proportional] * mean$value
  loading[spread] <- theta[spread] * ifelse(
    principle[spread] == "variance", variance$value, sqrt(variance$value)
  )
  status <- rep(mean$status, length(principle))
  status[spread & status == "finite"] <- variance$status
  premium <- mean$value + loading
  premium[status == "undefined"] <- NA_real_
  # Loadings are nonnegative: an infinite mean already settles the premium.
  premium[status == "infinite"] <- Inf
  status[status == "finite" & !is.finite(premium)] <- "overflow"

  tibble::tibble(
    principle = principle,
    theta = theta,
    mean = mean$value,
    variance = variance$value,
    loading = loading,
    premium = premium,
    status = status
  )
}
