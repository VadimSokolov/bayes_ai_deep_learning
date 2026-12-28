# Six agents connected in three ways: writes fig/diagrams/25-robots-graphs.png (400 dpi, 5.2 in wide, include at width=95%).
# Rscript misc/diagrams/25-robots-graphs.R   (colors as in box.py; needs a cairo device)
FILL <- "#EDEDED"; EDGE <- "#8A8A8A"; INK <- "#1A1A1A"
W <- 5.2; H <- 1.72; r <- 0.115
png("fig/diagrams/25-robots-graphs.png", width = W, height = H, units = "in", res = 400, type = "cairo", family = "Helvetica", pointsize = 10)
par(mar = c(0, 0, 0, 0), xaxs = "i", yaxs = "i")
plot.new(); plot.window(c(0, W), c(0, H))
node <- function(x, y, fill = FILL) symbols(x, y, circles = rep(r, length(x)), inches = FALSE, add = TRUE, bg = fill, fg = EDGE, lwd = 1.3)
edge <- function(a, b, head = FALSE) {
  d <- (b - a) / sqrt(sum((b - a)^2)); p <- a + d * (r + 0.01); q <- b - d * (r + 0.02)
  if (!head) return(segments(p[1], p[2], q[1], q[2], col = INK, lwd = 1))
  n <- c(-d[2], d[1]); s <- q - 0.085 * d
  segments(p[1], p[2], s[1], s[2], col = INK, lwd = 1.3)
  polygon(rbind(q, s + 0.038 * n, s - 0.038 * n), col = INK, border = INK, lwd = 0.5)
}
name <- function(x, title, sub) { text(x, 1.56, title, adj = c(0.5, 0), cex = 0.85, col = INK); text(x, 0.08, sub, adj = c(0.5, 0), cex = 0.78, col = INK) }

# pipeline
P <- rbind(c(0.32, 1.13), c(0.87, 1.13), c(1.42, 1.13), c(1.42, 0.55), c(0.87, 0.55), c(0.32, 0.55))
for (i in 1:5) edge(P[i, ], P[i + 1, ], head = TRUE)
node(P[, 1], P[, 2]); name(0.87, "Pipeline", "5 messages")
# supervisor
S <- c(2.60, 1.23); K <- cbind(2.60 + 0.34 * (-2:2), 0.47)
for (i in 1:5) edge(S, K[i, ])
node(K[, 1], K[, 2]); node(S[1], S[2], "#BDBDBD"); name(2.60, "Supervisor", "10 messages")
# all to all
a <- pi / 3 * (0:5); C <- cbind(4.33 + 0.55 * cos(a), 0.85 + 0.55 * sin(a))
for (i in 1:5) for (j in (i + 1):6) edge(C[i, ], C[j, ])
node(C[, 1], C[, 2]); name(4.33, "All to all", "30 messages")
invisible(dev.off())
