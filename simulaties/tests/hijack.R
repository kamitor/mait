# Draait met: Rscript simulaties/tests/hijack.R   (vanuit de map van het project)
source("R/hijack.R")
se <- function(p) 4 * sqrt(p * (1 - p) / runs) + 1e-9   # 4 standaardfouten

# 1. randgevallen
stopifnot(all(hijack(4, 0, 0.3) == 0))                    # niemand volgt: niets gebeurt
r <- hijack(4, 1, 0); stopifnot(r["leak"] == 1, r["pay"] == 1, r["caught"] == 0)  # iedereen volgt, niemand ziet het
r <- hijack(4, 1, 1); stopifnot(r["pay"] == 0, r["leak"] == 0, r["caught"] == 1)  # opmerken na stap 1 stopt alles

# 2. formules (zie DESIGN.md): P(lek) = p(1-d)p ; P(betaling) = p^n (1-d)^(n-1)
for (n in 3:6) for (p in c(.2, .5, .8)) for (d in c(0, .2, .5)) {
  r <- hijack(n, p, d)
  pl <- p * (1 - d) * p; pp <- p^n * (1 - d)^(n - 1)
  stopifnot(abs(r["leak"] - pl) < se(pl), abs(r["pay"] - pp) < se(pp))
}

# 3. meer opmerken geeft nooit meer lekken of betalingen (exact, door gedeelde toevalsgetallen)
for (n in 3:6) for (p in c(.2, .5, .8)) {
  prev <- hijack(n, p, 0)
  for (d in c(.1, .2, .3, .6)) { cur <- hijack(n, p, d); stopifnot(cur["leak"] <= prev["leak"], cur["pay"] <= prev["pay"]); prev <- cur }
}

# 4. meer agents geeft nooit een grotere kans op betaling
for (p in c(.3, .6, .9)) for (d in c(0, .3)) {
  v <- sapply(3:6, function(n) hijack(n, p, d)["pay"]); stopifnot(all(diff(v) <= 0))
}

# 5. de tabel is compleet en kansen liggen tussen 0 en 1
stopifnot(nrow(hj) == 4 * 19 * 7, all(hj$leak >= 0 & hj$leak <= 1), all(hj$pay >= 0 & hj$pay <= 1), !anyNA(hj))
cat("hijack: alle tests geslaagd\n")
