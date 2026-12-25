# Stage 1 figures

## 21_stage1_pilot_signals.png

Each panel is one pilot state. Black is hospital admissions; grey is the rough sewage signal used in the feasibility checks; blue and orange are the new Bayesian virus levels, fitted with INLA and with Stan. Everything is put on the same scale so the shapes can be compared. Averaged over the states each method was run on (INLA: AR, CA, GA, MN, NY; Stan: AR, CA, GA, MN, NY), the week-to-week jumpiness (lower is smoother) is 0.43 for the rough signal, 0.15 for INLA and 0.17 for Stan, and the match between weekly changes in the signal and weekly changes in admissions is 0.29, 0.48 and 0.46. The 2024 hospital reporting gap is left out.

## 22a_rolling_signal_states.png

Each panel is one state. Black is weekly COVID hospital admissions; blue is the Bayesian sewage signal for the latest week, re-estimated every week from Oct 2023 to May 2026 using only sewage results that had been published by the forecast day. Both are put on the same scale so the shapes can be compared. On this page the weekly ups and downs of the blue line match those of admissions best in AZ (0.45) and worst in CO (0.05), on a scale where 1 is a perfect match. The 2024 hospital reporting gap is left out.

## 22b_rolling_signal_states.png

Each panel is one state. Black is weekly COVID hospital admissions; blue is the Bayesian sewage signal for the latest week, re-estimated every week from Oct 2023 to May 2026 using only sewage results that had been published by the forecast day. Both are put on the same scale so the shapes can be compared. On this page the weekly ups and downs of the blue line match those of admissions best in NC (0.38) and worst in MT (-0.12), on a scale where 1 is a perfect match. The 2024 hospital reporting gap is left out.

## 22c_rolling_signal_states.png

Each panel is one state. Black is weekly COVID hospital admissions; blue is the Bayesian sewage signal for the latest week, re-estimated every week from Oct 2023 to May 2026 using only sewage results that had been published by the forecast day. Both are put on the same scale so the shapes can be compared. On this page the weekly ups and downs of the blue line match those of admissions best in WI (0.50) and worst in WV (0.07), on a scale where 1 is a perfect match. The 2024 hospital reporting gap is left out.

## 23_rolling_signal_delay_cost.png

Each row is one state. The dots show how well the weekly ups and downs of the latest sewage signal match the ups and downs of hospital admissions (1 = perfect match). Orange uses every sample the moment it is collected; blue uses only results that had been published by the forecast day, as a forecaster really would. The typical state scores 0.27 with instant results and 0.22 with the real delay; the delay lowers the score in 29 of 45 states. In the other states the real-time signal does slightly better, possibly because the newest samples are few and noisy and the delay leaves them out. The real-time signal matches next week's admissions change less well than this week's (typical 0.15), so on its own it gives little head start.

