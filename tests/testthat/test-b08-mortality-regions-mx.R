test_that("mortality_regions_mx is complete and agrees with mortality_regions", {
  d <- as.data.frame(mortality_regions_mx)
  expect_equal(nrow(d), 95L * 7L * 3L * 101L)
  expect_setequal(unique(d$year), c(2000L, 2010L, 2019L, 2020L, 2021L, 2022L, 2023L))
  expect_false(anyDuplicated(d[c("location_code", "year", "sex", "x")]) > 0)
  expect_true(all(is.finite(d$mx) & d$mx > 0))
  expect_identical(d$open_interval, d$x == 100L)
  r <- as.data.frame(mortality_regions)
  j <- match(paste(r$location_code, r$sex, r$x),
             paste(d$location_code, d$sex, d$x)[d$year == 2023L])
  expect_identical(d$mx[d$year == 2023L][j], r$mx)
})

test_that("rates build a usable life table with a visible pandemic dip", {
  col <- subset(mortality_regions_mx,
                location == "Colombia" & sex == "both" & x < 100)
  e0 <- vapply(c(2019L, 2021L), function(y) {
    z <- col[col$year == y, ]
    e_x(lifetable(x = z$x, mx = z$mx, radix = 1e5), x = 0)
  }, numeric(1))
  expect_gt(e0[1] - e0[2], 2)
})
