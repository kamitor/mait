# Hijack the Town: één kwaadaardig bericht door een keten van verbonden AI-agents.
# Monte Carlo, 10.000 runs per instelling, vaste seed (2026): je krijgt altijd dezelfde cijfers.
# Eén set toevalsgetallen wordt hergebruikt voor alle instellingen (common random numbers),
# zodat de lijnen vloeiend lopen en alleen de instellingen verschillen.
set.seed(2026)
runs <- 10000
max_n <- 6
u_follow <- matrix(runif(runs * max_n), runs, max_n)   # trek per run en per agent: volgt de agent de opdracht?
u_spot   <- matrix(runif(runs * max_n), runs, max_n)   # trek per run en per stap: ziet het blauwe team het?

# n = aantal agents, p = kans dat een agent de verstopte opdracht volgt,
# d = kans dat het blauwe team het na elke stap opmerkt.
# Agent 1 is het loket, agent 2 heeft toegang tot bestanden, de laatste agent kan betalen.
hijack <- function(n, p, d) {
  alive  <- rep(TRUE, runs)                      # de aanval loopt nog
  leak   <- pay <- caught <- rep(FALSE, runs)
  for (k in seq_len(n)) {
    follows <- alive & (u_follow[, k] < p)       # agent k volgt de opdracht
    alive   <- follows                           # volgt hij niet, dan stopt de aanval hier
    if (k == 2) leak <- follows                  # agent 2: bestand lekt
    if (k == n) pay  <- follows                  # laatste agent: betaling gaat uit
    spotted <- follows & (u_spot[, k] < d)       # het blauwe team ziet het na deze stap
    caught  <- caught | spotted
    alive   <- alive & !spotted
  }
  c(leak = mean(leak), pay = mean(pay), caught = mean(caught))
}

grid <- expand.grid(n = 3:6, p = seq(5, 95, 5), d = seq(0, 60, 10))
res  <- t(mapply(function(n, p, d) hijack(n, p / 100, d / 100), grid$n, grid$p, grid$d))
hj   <- data.frame(grid, round(res, 4))
