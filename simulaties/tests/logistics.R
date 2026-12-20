# Draait met: Rscript tests/logistics.R   (vanuit simulaties/)
source("R/logistics.R")
peak <- function(...) apply(logistics(...)$O, 1, max)

# 1. geen schok: alles blijft precies 100, voorraad blijft 200
for (L in 1:4) for (a in c(0, .3, .5)) stopifnot(all(logistics(L, .5, a, "vertraging", 3, 0)$O == 100))

# 2. a = 0 en r = 0: bestellingen blijven 100, ook met schok (niemand stuurt bij)
stopifnot(all(logistics(2, 0, 0, "vertraging", 2, 4)$O == 100))

# 3. bierspel-effect: bij sterker bijsturen (a = 0,4) worden bestellingen groter naar de bron toe, bij elke L en schoktype
for (L in 2:4) for (ty in c("vertraging", "aanval")) {
  p <- peak(L, .5, .4, ty, 3, 3); stopifnot(all(diff(p[2:4]) > 0), p[4] > 100)
}
for (L in 2:4) for (a in c(.2, .4)) stopifnot(peak(L, .5, a, "vertraging", 3, 3)[4] > peak(L, .5, a, "vertraging", 3, 3)[2])

# 4. een schok bij schakel 4 raakt schakel 1 en 2 niet (die zitten stroomafwaarts en hebben voorraad)
stopifnot(all(peak(2, .5, .6, "vertraging", 4, 2)[1:2] == 100))

# 5. sterker bijsturen (a) geeft nooit een lagere piek bij de bron
for (L in 1:4) for (d in c(2, 4)) {
  v <- sapply(seq(.1, .5, .1), function(a) peak(L, .5, a, "vertraging", 3, d)[4]); stopifnot(all(diff(v) >= -1e-9))
}

# 6. langere schok geeft nooit een lagere piek bij de bron
for (L in 1:4) for (ty in c("vertraging", "aanval")) {
  v <- sapply(1:6, function(d) peak(L, .5, .3, ty, 3, d)[4]); stopifnot(all(diff(v) >= -1e-9))
}

# 7. bestellingen zijn nooit negatief; de tabel is compleet en heeft de juiste vorm
stopifnot(all(orders >= 0), all(orders <= 500), nrow(orders) == nrow(cfg), ncol(orders) == 120, !anyNA(cfg), nrow(cfg) == 2880)
cat("logistics: alle tests geslaagd\n")
