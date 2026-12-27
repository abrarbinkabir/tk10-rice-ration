**==============================================================================
** 03_tables_figures.do
** Building the main and appendix tables and figures from the saved estimates
**==============================================================================


**-------------------- Saved estimates --------------------

** loading every saved model under its own name
eststo clear
local est_files : dir "$data" files "est_*.ster"
foreach f of local est_files {
    local name = subinstr(subinstr("`f'", "est_", "", 1), ".ster", "", 1)
    estimates use "$data/`f'"
    eststo `name'
}


**-------------------- Main tables --------------------

local table_options b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) label booktabs ///
    nonotes compress replace
local iv_stats stats(kp_f p_one p_zero ymean N, labels("Kleibergen-Paap F" ///
    "p-value, fully additional" "p-value, no extra rice" "Outcome mean" "Observations") ///
    fmt(1 3 3 3 %9.0fc))

use "$data/rice_analysis.dta", clear

** Table 1. targeting, weighted means and clustered differences
local target_vars landless land head_female head_widowed head_age hhsize n_u5 n_60 muslim fi_score
matrix target = J(10, 4, .)
local r = 0
foreach v of local target_vars {
    local ++r
    summarize `v' if bene == 1 [aw = hhweight], meanonly
    matrix target[`r', 1] = r(mean)
    summarize `v' if bene == 0 [aw = hhweight], meanonly
    matrix target[`r', 2] = r(mean)
    estimates restore tg_`v'
    matrix target[`r', 3] = _b[bene]
    matrix target[`r', 4] = 2 * ttail(e(df_r), abs(_b[bene] / _se[bene]))
}
matrix rownames target = `target_vars'
matrix colnames target = Beneficiaries Others Difference p_value
esttab matrix(target, fmt(3)) using "$tables/tab1_targeting.tex", booktabs replace nomtitles ///
    collabels("Beneficiaries" "Others" "Difference" "p-value") ///
    coeflabels(landless "Owns under 50 decimals" land "Land, decimals" head_female "Female head" ///
    head_widowed "Widowed head" head_age "Head's age" hhsize "Household size" ///
    n_u5 "Children under 5" n_60 "Members aged 60+" muslim "Muslim" ///
    fi_score "Food insecurity score, 0-8")

** Table 2. first stage
esttab fs1 fs2 fs3 fs4 fs5 using "$tables/tab2_first_stage.tex", `table_options' keep(Z Z2) ///
    mtitles("Programme rice" "Any programme rice" "Nov-Jan" "Late March added" "Group by month FE") ///
    stats(fs_f ymean N, labels("F statistic" "Outcome mean" "Observations") fmt(1 3 %9.0fc))

** Table 3. total rice eaten per kg of ration rice in the home
esttab iv_main iv_late iv_novjan iv_nospring iv_groupmonth using "$tables/tab3_2sls_total_rice.tex", ///
    `table_options' keep(pc_program) coeflabels(pc_program "Ration rice in the home") ///
    mtitles("Main" "Late March added" "Nov-Jan" "No spring" "Group by month FE") `iv_stats'

** Table 4. rice by source per kg of ration rice
esttab iv_main src_mkt src_own src_wage src_gift using "$tables/tab4_2sls_rice_source.tex", ///
    `table_options' keep(pc_program) coeflabels(pc_program "Ration rice in the home") ///
    mtitles("Total" "Market" "Home grown" "Wage" "Gifts and other") `iv_stats'

** Table 5. spending per Tk of subsidy value
esttab mpc_pc_total mpc_sp_ricemkt_pc mpc_sp_nonrice_pc mpc_asf_items mpc_nf_week_pc mpc_tot_pc ///
    using "$tables/tab5_2sls_spending.tex", b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) label ///
    booktabs nonotes compress replace keep(tv_pc) coeflabels(tv_pc "Subsidy value, Tk") ///
    mtitles("Rice kg" "Market rice Tk" "Non-rice food Tk" "Animal-source items" "Non-food Tk" "Total Tk") ///
    stats(kp_f ymean N, labels("Kleibergen-Paap F" "Outcome mean" "Observations") fmt(1 3 %9.0fc))

** Table 6. cash benchmark, Engel slopes among households without a card
esttab eng_pc_total eng_sp_ricemkt_pc eng_sp_nonrice_pc eng_asf_items eng_nf_week_pc ///
    using "$tables/tab6_engel_benchmark.tex", b(4) se(4) star(* 0.10 ** 0.05 *** 0.01) label ///
    booktabs nonotes compress replace keep(tot_pc) coeflabels(tot_pc "Total spending, Tk") ///
    mtitles("Rice kg" "Market rice Tk" "Non-rice food Tk" "Animal-source items" "Non-food Tk") ///
    stats(ymean N, labels("Outcome mean" "Observations") fmt(3 %9.0fc))


**-------------------- Main figures --------------------

** setting the graph font to match the paper
graph set window fontface "Palatino Linotype"

local graph_style graphregion(color(white)) plotregion(color(white)) ///
    ylabel(, angle(horizontal) grid glcolor(gs14)) legend(region(lcolor(white)))

** Figure 1. households interviewed by month, beneficiaries and others
graph bar (count) a01, over(bene) over(ym) asyvars stack ///
    bar(1, color(gs11)) bar(2, color(navy)) ytitle("Households interviewed", margin(r=2)) ///
    legend(rows(1) position(6)) `graph_style'
graph export "$figures/fig1_interview_calendar.png", replace width(2400)

** Figure 2. share holding a ration card by land owned
graph bar (mean) bene [pw = hhweight], over(land_group) bar(1, color(navy)) ///
    blabel(bar, format(%4.2f)) ytitle("Share of households with a card", margin(r=2)) ///
    b1title("Land, decimals", margin(t=3)) `graph_style'
graph export "$figures/fig2_card_by_land.png", replace width(2400)

** Figure 3. programme rice in the past 7 days by half-month of interview
preserve
keep if !missing(half_month)
collapse (mean) ffp [pw = hhweight], by(half_month bene)
twoway (connected ffp half_month if bene == 1, lcolor(navy) mcolor(navy)) ///
       (connected ffp half_month if bene == 0, lcolor(gs8) mcolor(gs8) msymbol(square)), ///
    xlabel(`=tm(2018m11)' "Nov 2018" `=tm(2018m12)' "Dec" `=tm(2019m1)' "Jan 2019" ///
    `=tm(2019m2)' "Feb" `=tm(2019m3)' "Mar" `=tm(2019m4)' "Apr") ///
    xtitle("Half-month of interview", margin(t=3)) ytitle("Share with programme rice in the past 7 days", margin(r=2)) ///
    legend(order(1 "Beneficiaries" 2 "Other households") rows(1) position(6)) `graph_style'
graph export "$figures/fig3_first_stage_half_month.png", replace width(2400)
restore

** Figure 4. beneficiary gap by interview month for programme, total and market rice
levelsof ym, local(months)
local month_labels
foreach m of local months {
    if `m' != tm(2019m2) local month_labels `month_labels' b_m`m' = "`: display %tmMon `m''"
}
coefplot (es_pc_program, label("Programme rice") mcolor(navy) ciopts(lcolor(navy))) ///
         (es_pc_total, label("Total rice") mcolor(forest_green) ciopts(lcolor(forest_green))) ///
         (es_pc_mkt, label("Market rice") mcolor(maroon) ciopts(lcolor(maroon))), ///
    keep(b_m*) vertical yline(0, lcolor(gs8)) coeflabels(`month_labels') ciopts(recast(rcap)) ///
    ytitle("Beneficiaries minus others, kg per person per week", margin(r=2)) ///
    legend(rows(1) position(6)) `graph_style'
graph export "$figures/fig4_event_study_rice.png", replace width(2400)

** Figure 5. where a kg of ration rice goes, point estimates by source
preserve
clear
set obs 5
gen source = _n
gen share  = .
local i = 0
foreach m in iv_main src_mkt src_own src_wage src_gift {
    local ++i
    estimates restore `m'
    replace share = _b[pc_program] in `i'
}
label define source 1 "Total rice eaten" 2 "Market rice" 3 "Home-grown rice" 4 "Wage rice" ///
    5 "Gifts and other"
label values source source
graph hbar (asis) share, over(source) bar(1, color(navy)) blabel(bar, format(%4.2f)) ///
    yline(0, lcolor(gs8)) ytitle("Change per kg of ration rice in the home, kg", margin(t=3)) `graph_style' ///
    yscale(range(-0.75 0.1)) ylabel(-0.6(0.2)0, angle(horizontal) grid glcolor(gs14))
graph export "$figures/fig5_rice_source_decomposition.png", replace width(2600)
restore

** Figure 6. price paid per kg of rice, beneficiaries and others
preserve
use "$data/rice_prices.dta", clear
merge m:1 a01 using "$data/rice_analysis.dta", keepusing(bene) keep(match) nogenerate
keep if rprice <= 80
twoway (histogram rprice if bene == 0, width(2) start(0) percent color(gs10%70) lcolor(white)) ///
       (histogram rprice if bene == 1, width(2) start(0) percent color(navy%60) lcolor(white)), ///
    xline(10, lpattern(dash) lcolor(maroon)) xtitle("Price paid per kg of rice, Tk", margin(t=3)) ///
    ytitle("Percent of rice purchases", margin(r=2)) ///
    legend(order(1 "Other households" 2 "Beneficiaries") rows(1) position(6)) `graph_style'
graph export "$figures/fig6_rice_price_distribution.png", replace width(2400)
restore


**-------------------- Appendix tables --------------------

** Table A1. selection, delivery and leakage among beneficiaries
eststo delivery: estpost tabstat sel_up_noapply sel_applied_up sel_paid sel_connect bribe_seller ///
    long_queue far_away card_shown up_kept_card enl_pre2016 bought_spr bought_aut short_spr ///
    short_aut_post overprice resold badqual if bene == 1, statistics(mean count) columns(statistics)
esttab delivery using "$tables/tabA1_delivery.tex", cells("mean(fmt(3)) count(fmt(0))") ///
    label booktabs nonumbers noobs replace collabels("Share" "Beneficiaries")

** Table A2. households by division and interview month
levelsof ym, local(months)
local month_titles
foreach m of local months {
    local month_titles `"`month_titles' "`: display %tmMon_YY `m''""'
}
eststo calendar: estpost tabulate division ym
esttab calendar using "$tables/tabA2_calendar.tex", cell(b) unstack noobs booktabs ///
    nonumbers replace collabels(none) eqlabels(`month_titles' "Total")

** Table A3. placebo outcomes fixed before the interview month
esttab pl_landless pl_land pl_hhsize pl_head_female pl_head_age pl_n_u5 pl_fi_score pl_nf_annual_pc ///
    using "$tables/tabA3_placebo_outcomes.tex", `table_options' keep(Z) ///
    mtitles("Landless" "Land" "Household size" "Female head" "Head's age" "Children under 5" ///
    "Food insecurity" "Annual non-food") ///
    stats(ymean N, labels("Outcome mean" "Observations") fmt(3 %9.0fc))

** Table A4. rice by source per kg of ration rice, November-January only
esttab iv_novjan nj_mkt nj_own nj_wage nj_gift using "$tables/tabA4_2sls_source_novjan.tex", ///
    `table_options' keep(pc_program) coeflabels(pc_program "Ration rice in the home") ///
    mtitles("Total" "Market" "Home grown" "Wage" "Gifts and other") `iv_stats'

** Table A5. first stage and 2SLS without survey weights
esttab uw_fs uw_main uw_novjan uw_mkt using "$tables/tabA5_unweighted.tex", `table_options' ///
    keep(Z pc_program) coeflabels(pc_program "Ration rice in the home") ///
    mtitles("First stage" "Total rice" "Total rice, Nov-Jan" "Market rice") ///
    stats(fs_f kp_f p_one ymean N, labels("First-stage F" "Kleibergen-Paap F" ///
    "p-value, fully additional" "Outcome mean" "Observations") fmt(1 1 3 3 %9.0fc))

** Table A6. controls, March, other fixed effects and a stricter price cutoff
esttab iv_main alt_controls alt_nomarch alt_femhead alt_divmonth alt_cheap15 ///
    using "$tables/tabA6_alternative_specifications.tex", `table_options' ///
    keep(pc_program) rename(pc_program15 pc_program) coeflabels(pc_program "Ration rice in the home") ///
    mtitles("Main" "Controls" "No March" "Female head by month FE" "Division by month FE" ///
    "Tk 15 cutoff") `iv_stats'

** Table A7. ration purchases in 2018 by card status
eststo kg_spring:     estpost tabstat kg_spr if bene == 1, by(card_status) statistics(mean) columns(statistics)
eststo kg_autumn:     estpost tabstat kg_aut if bene == 1, by(card_status) statistics(mean) columns(statistics)
eststo bought_spring: estpost tabstat bought_spr if bene == 1, by(card_status) statistics(mean) columns(statistics)
eststo bought_autumn: estpost tabstat bought_aut if bene == 1, by(card_status) statistics(mean) columns(statistics)
esttab bought_spring kg_spring bought_autumn kg_autumn using "$tables/tabA7_purchases_by_card.tex", ///
    cells("mean(fmt(2))") booktabs nonumbers noobs replace collabels(none) ///
    mgroups("Mar-Apr 2018" "Sep-Nov 2018", pattern(1 0 1 0)) ///
    mtitles("Bought any" "Kg bought" "Bought any" "Kg bought")

** Table A8. beneficiary gap by interview month against February 2019
esttab es_pc_program es_pc_total es_pc_mkt using "$tables/tabA8_event_study.tex", `table_options' ///
    keep(b_m*) mtitles("Programme rice" "Total rice" "Market rice") ///
    stats(N, labels("Observations") fmt(%9.0fc))


**-------------------- Appendix figures --------------------

** Figure A1. rice by source and interview month, beneficiaries and others
graph bar (mean) pc_program pc_mkt pc_own pc_wage pc_gift [pw = hhweight], over(ym, label(labsize(small))) ///
    stack by(bene, note("") graphregion(color(white)) cols(1)) ///
    bar(1, color(navy)) bar(2, color(maroon)) bar(3, color(forest_green)) bar(4, color(sand)) ///
    bar(5, color(gs11)) ytitle("Rice, kg per person per week", margin(r=2)) ///
    legend(order(1 "Programme" 2 "Market" 3 "Home grown" 4 "Wage" 5 "Gifts and other") ///
    rows(2) position(6) size(small) region(lcolor(white))) ///
    ylabel(, angle(horizontal) grid glcolor(gs14))
graph export "$figures/figA1_rice_source_by_month.png", replace width(2400)

** Figure A2. total rice eaten per person by beneficiary status and exposure month
preserve
keep if pc_total <= 8
twoway (kdensity pc_total if bene == 1 & expo == 1, lcolor(navy)) ///
       (kdensity pc_total if bene == 1 & expo == 0, lcolor(navy) lpattern(dash)) ///
       (kdensity pc_total if bene == 0 & expo == 1, lcolor(gs8)) ///
       (kdensity pc_total if bene == 0 & expo == 0, lcolor(gs8) lpattern(dash)), ///
    xtitle("Total rice, kg per person per week", margin(t=3)) ytitle("Density", margin(r=2)) ///
    legend(order(1 "Beneficiaries, exposure month" 2 "Beneficiaries, other months" ///
    3 "Others, exposure month" 4 "Others, other months") rows(2) position(6)) `graph_style'
graph export "$figures/figA2_total_rice_density.png", replace width(2400)
restore

** Figure A3. kg bought in the last two ration rounds against the entitlement
twoway (histogram kg_spr if bene == 1, width(5) start(0) percent color(navy%60) lcolor(white)) ///
       (histogram kg_aut if bene == 1, width(5) start(0) percent color(maroon%45) lcolor(white)), ///
    xline(60 90, lpattern(dash) lcolor(gs8)) xtitle("Kg bought in the round", margin(t=3)) ///
    ytitle("Percent of beneficiaries", margin(r=2)) ///
    legend(order(1 "Mar-Apr 2018, 60 kg due" 2 "Sep-Nov 2018, 90 kg due") rows(1) position(6)) `graph_style'
graph export "$figures/figA3_kg_bought_per_round.png", replace width(2400)

** Figure A4. subsidy value of ration rice among beneficiaries in exposure months
histogram tv_pc if bene == 1 & expo == 1 & tv_pc > 0, width(5) start(0) percent ///
    color(navy%70) lcolor(white) xtitle("Subsidy value, Tk per person per week", margin(t=3)) ///
    ytitle("Percent of households", margin(r=2)) `graph_style'
graph export "$figures/figA4_subsidy_value.png", replace width(2400)

** Figure A5. food insecurity score, beneficiaries and others
preserve
keep if !missing(fi_score)
contract bene fi_score, freq(households)
bysort bene: egen group_total = total(households)
gen fi_percent = 100 * households / group_total
gen fi_x = fi_score - 0.2 + 0.4 * bene
twoway (bar fi_percent fi_x if bene == 0, barwidth(0.4) color(gs10)) ///
       (bar fi_percent fi_x if bene == 1, barwidth(0.4) color(navy)), ///
    xlabel(0(1)8) xtitle("Food insecurity items reported, past 12 months", margin(t=3)) ///
    ytitle("Percent of households", margin(r=2)) ///
    legend(order(1 "Other households" 2 "Beneficiaries") rows(1) position(6)) `graph_style'
graph export "$figures/figA5_food_insecurity.png", replace width(2400)
restore
