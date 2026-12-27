**==============================================================================
** 02_main.do
** Cleaning BIHS 2018-19 modules, building the household file and estimating the models
**==============================================================================


**-------------------- Cover sheet and interview month --------------------

use a01 hh_type dvcode div_name village a11 a13 a23 a27 a16_1_mm a16_1_yy using "$cover_r3", clear

** keeping completed and partly completed interviews
tab a27, missing
keep if inlist(a27, 1, 5)

** building the interview month, the cover sheet hides the day
replace a16_1_yy = a16_1_yy + 2000 if a16_1_yy < 100
gen ym = ym(a16_1_yy, a16_1_mm)
format ym %tm
gen hhsize      = a23
gen byte muslim = a13 == 1

** looking at the fieldwork calendar, which follows division
tab ym
tab dvcode ym

save "$data/cover_r3.dta", replace


**-------------------- Interview date from the 24-hour recall --------------------

** taking the interview date as the day after the 24-hour recall date
use a01 x1_dd x1_mm x1_yy using "$recall_r3", clear
bysort a01: keep if _n == 1
gen idate = mdy(x1_mm, x1_dd, x1_yy) + 1
format idate %td
keep a01 idate
save "$data/idate_r3.dta", replace


**-------------------- Rice ration module --------------------

use "$ration_r3", clear
duplicates report a01

** flagging card holders
gen byte bene = ua_03 == 1 if !missing(ua_03)

** looking at the selection codes before using them
tab ua_04_1 if bene == 1

** building how the household was selected and whether it paid
gen byte sel_up_noapply = ua_04_1 == 1                         if bene == 1
gen byte sel_applied_up = ua_04_1 == 3                         if bene == 1
gen byte sel_paid       = inlist(7, ua_04_1, ua_04_2, ua_04_3) if bene == 1
gen byte sel_connect    = inlist(6, ua_04_1, ua_04_2, ua_04_3) | ///
                          inlist(8, ua_04_1, ua_04_2, ua_04_3) if bene == 1

** building problems at the point of sale
gen byte bribe_seller = inlist(3, ua_23_1, ua_23_2, ua_23_3) if bene == 1
gen byte long_queue   = inlist(1, ua_23_1, ua_23_2, ua_23_3) if bene == 1
gen byte far_away     = inlist(2, ua_23_1, ua_23_2, ua_23_3) if bene == 1

** building card status, the Union Parishad keeps some cards
tab ua_28 if bene == 1
gen byte card_shown   = ua_27 == 1 if bene == 1
gen byte up_kept_card = ua_28 == 3 if bene == 1

** flagging enlistment years before the programme began in September 2016
tab ua_08y if bene == 1
gen byte enl_pre2016 = ua_08y < 2016 if bene == 1 & !missing(ua_08y)

** building purchases against the 30 kg monthly entitlement
gen byte bought_spr = ua_13 == 1 if bene == 1
gen byte bought_aut = ua_17 == 1 if bene == 1
gen kg_spr          = ua_14 if ua_13 == 1
gen kg_aut          = ua_18 if ua_17 == 1
gen byte short_spr  = kg_spr < 60 if !missing(kg_spr)
gen byte short_aut  = kg_aut < 90 if !missing(kg_aut)
gen byte overprice  = (ua_15 > 10 & !missing(ua_15)) | (ua_19 > 10 & !missing(ua_19)) if bene == 1
gen byte resold     = ua_24 == 1 if bene == 1
gen byte badqual    = inrange(ua_21, 4, 6) if bene == 1 & !missing(ua_21)

keep a01 bene sel_* bribe_seller long_queue far_away card_shown up_kept_card enl_pre2016 ///
     bought_* kg_spr kg_aut short_* overprice resold badqual
save "$data/ration_r3.dta", replace


**-------------------- Household head and land --------------------

use a01 mid b1_01 b1_02 b1_04 using "$roster_r3", clear
merge m:1 a01 using "$data/cover_r3.dta", keepusing(a11) keep(match) nogenerate

** counting young children and older members
gen byte u5    = b1_02 < 5   if !missing(b1_02)
gen byte age60 = b1_02 >= 60 if !missing(b1_02)
bysort a01: egen n_u5 = total(u5)
bysort a01: egen n_60 = total(age60)

** keeping the household head
keep if mid == a11
gen byte head_female  = b1_01 == 2
gen byte head_widowed = b1_04 == 3
gen head_age          = b1_02
keep a01 head_female head_widowed head_age n_u5 n_60
duplicates drop a01, force
save "$data/head_r3.dta", replace

** adding land in decimals over all listed plots
use a01 plotid g02 using "$land_r3", clear
collapse (sum) land = g02, by(a01)
save "$data/land_r3.dta", replace


**-------------------- Food insecurity --------------------

** counting yes answers to the eight items of the past 12 months
use "$fies_r3", clear
gen fi_score = 0
forvalues k = 1/8 {
    replace fi_score = fi_score + (x5_0`k' == 1)
}
keep a01 fi_score
save "$data/fies_r3.dta", replace


**-------------------- Food module, rice by source, prices and spending --------------------

use "$food_r3", clear
merge m:1 a01 using "$data/cover_r3.dta", keepusing(village) keep(match) nogenerate

** decoding item, unit and source names
decode o1_01, gen(item)
replace item = lower(item)
decode o1_04, gen(unit)
replace unit = lower(unit)
decode o1_12, gen(osrc)
replace osrc = lower(osrc)

** flagging the four rice items and converting units to kg
gen byte rice = inlist(item, "fine rice", "non-parboiled rice (coarse)", ///
                             "parboiled rice (coarse)", "rice/jao")
tab item if rice == 1
tab unit if rice == 1
gen kgfac      = cond(unit == "kg", 1, cond(unit == "grams", 0.001, .))
gen byte cons  = o1_02 == 1
gen byte purch = o1_06 > 0 & !missing(o1_06)

** building the price per kg of rice eaten and bought, dropping errors above Tk 200
gen rprice = o1_07 / kgfac if rice & cons & purch
replace rprice = . if rprice > 200
summarize rprice, detail

** flagging any rice bought at Tk 20 or less or received from a government programme
gen rprice_all = o1_07 / kgfac if rice & purch
replace rprice_all = . if rprice_all > 200
gen byte cheap20 = inrange(rprice_all, 1, 20)
gen byte govt    = rice & strpos(osrc, "govt") > 0 & o1_11 > 0 & !missing(o1_11)
gen byte ffp     = cheap20 | govt

** building the village median market price, the national median where missing
gen mktp = rprice if rprice > 20
bysort village: egen pvill = median(mktp)
egen pnat = median(mktp)
replace pvill = pnat if missing(pvill)

** saving rice purchase prices for the price figure
preserve
keep if rice & cons & purch & !missing(rprice)
keep a01 rprice
save "$data/rice_prices.dta", replace
restore

** building rice eaten by source in kg over 7 days
gen kg_total  = o1_03 * kgfac if rice & cons
gen kg_mkt    = o1_06 * kgfac if rice & cons & rprice > 20 & !missing(rprice)
gen kg_prog   = o1_06 * kgfac if rice & cons & inrange(rprice, 1, 20)
gen kg_prog15 = o1_06 * kgfac if rice & cons & inrange(rprice, 1, 15)
gen kg_govt   = o1_11 * kgfac if rice & cons & strpos(osrc, "gov")
gen kg_own    = o1_10 * kgfac if rice & cons
gen kg_wage   = o1_11 * kgfac if rice & cons & strpos(osrc, "wage")
gen kg_gift   = o1_11 * kgfac if rice & cons & (strpos(osrc, "gift") | ///
                strpos(osrc, "loan") | strpos(osrc, "begg") | strpos(osrc, "collect"))

** looking at the value column for rice, which is empty, so rice is valued at kg times price
summarize o1_08 if rice & cons & purch
gen sp_ricemkt  = o1_06 * kgfac * rprice if rice & cons & rprice > 20 & !missing(rprice)
gen sp_riceprog = o1_06 * kgfac * rprice if rice & cons & inrange(rprice, 1, 20)
gen sp_nonrice  = o1_08 if !rice & cons & purch

** flagging animal-source foods
gen byte asf = cons & regexm(item, "fish|meat|beef|mutton|chicken|egg|milk|hilsa|prawn|shrimp|duck") ///
               & strpos(item, "plant") == 0
tab item if asf == 1

collapse (sum) kg_total kg_mkt kg_prog kg_prog15 kg_govt kg_own kg_wage kg_gift ///
         sp_ricemkt sp_riceprog sp_nonrice asf_items = asf (max) ffp (firstnm) pvill, by(a01)
gen kg_program   = kg_prog + kg_govt
gen kg_program15 = kg_prog15 + kg_govt
save "$data/food_r3.dta", replace


**-------------------- Non-food spending --------------------

** adding monthly recall items
use a01 p1_02 using "$nonfood_r3", clear
collapse (sum) nf_month = p1_02, by(a01)
save "$data/nonfood_r3.dta", replace

** adding annual recall items
use a01 p2_03 using "$annual_r3", clear
collapse (sum) nf_year = p2_03, by(a01)
save "$data/annual_r3.dta", replace


**-------------------- Analysis file --------------------

use "$data/cover_r3.dta", clear
merge 1:1 a01 using "$data/ration_r3.dta", keep(match) nogenerate
foreach f in head_r3 land_r3 fies_r3 idate_r3 food_r3 nonfood_r3 annual_r3 {
    merge 1:1 a01 using "$data/`f'.dta", keep(master match) nogenerate
}
merge 1:1 a01 using "$weight_r3", keepusing(hhweight) keep(master match) nogenerate

** setting households without plots or non-food items to zero
replace land = 0 if missing(land)
foreach v in nf_month nf_year {
    replace `v' = 0 if missing(`v')
}
gen byte landless = land < 50

** capping spending outliers at the 99th percentile
foreach v in sp_ricemkt sp_nonrice nf_month nf_year {
    summarize `v', detail
    replace `v' = r(p99) if `v' > r(p99) & !missing(`v')
}

** building rice in kg per person per week by source
foreach v in total mkt program program15 own wage gift {
    gen pc_`v' = kg_`v' / hhsize
}
label variable pc_total     "Total rice, kg per person per week"
label variable pc_mkt       "Market rice, kg per person per week"
label variable pc_program   "Programme rice, kg per person per week"
label variable pc_program15 "Rice at Tk 15 or less, kg per person per week"
label variable pc_own       "Home-grown rice, kg per person per week"
label variable pc_wage      "Wage rice, kg per person per week"
label variable pc_gift      "Gift and other rice, kg per person per week"

** building spending in Tk per person per week, total spending includes ration payments
gen sp_ricemkt_pc  = sp_ricemkt / hhsize
gen sp_riceprog_pc = sp_riceprog / hhsize
gen sp_nonrice_pc  = sp_nonrice / hhsize
gen nf_week_pc     = nf_month / 4.33 / hhsize
gen nf_annual_pc   = nf_year / 52 / hhsize
gen tot_pc         = sp_ricemkt_pc + sp_riceprog_pc + sp_nonrice_pc + nf_week_pc
label variable sp_ricemkt_pc "Market rice spending, Tk per person per week"
label variable sp_nonrice_pc "Non-rice food spending, Tk per person per week"
label variable asf_items     "Animal-source food items eaten"
label variable nf_week_pc    "Non-food spending, 30-day recall"
label variable nf_annual_pc  "Non-food spending, annual recall"
label variable tot_pc        "Total spending, Tk per person per week"

** building the subsidy value of ration rice in the home, kg times market price minus Tk 10
gen tv_pc = pc_program * (pvill - 10)
label variable tv_pc "Subsidy value of ration rice, Tk per person per week"

** building exposure, programme rice is in homes in November, December and April
gen byte expo  = inlist(ym, tm(2018m11), tm(2018m12), tm(2019m4))
gen byte expo2 = expo | (ym == tm(2019m3) & !missing(idate) & day(idate) >= 16)
gen byte Z     = bene * expo
gen byte Z2    = bene * expo2
label variable Z  "Beneficiary X exposure month"
label variable Z2 "Beneficiary X exposure month, late March added"

** building the half-month of interview for the first-stage figure
gen half_month = mofd(idate) + 0.5 * (day(idate) > 15) if !missing(idate)

** building beneficiary by month dummies with February 2019 as the base
levelsof ym, local(months)
foreach m of local months {
    label define ym_lab `m' "`: display %tmMon_CCYY `m''", add
    if `m' != tm(2019m2) {
        gen byte b_m`m' = bene * (ym == `m')
        label variable b_m`m' "Beneficiary X `: display %tmMon_CCYY `m''"
    }
}
label values ym ym_lab

** building the autumn shortfall for households interviewed after that round closed
gen byte short_aut_post = short_aut if ym >= tm(2018m12)

** building card status for the purchase table
gen card_status = cond(card_shown == 1, 1, cond(up_kept_card == 1, 2, 3)) if bene == 1
label define card_status 1 "Showed card" 2 "Union Parishad kept card" 3 "No card, other reason"
label values card_status card_status

** grouping households by land for the targeting figure
gen land_group = 1 if land < 50
replace land_group = 2 if inrange(land, 50, 99.99)
replace land_group = 3 if inrange(land, 100, 249.99)
replace land_group = 4 if land >= 250 & !missing(land)
label define land_group 1 "Under 50" 2 "50-99" 3 "100-249" 4 "250 or more"
label values land_group land_group

** labelling groups, divisions and the delivery variables
label define bene 0 "Other households" 1 "Beneficiaries"
label values bene bene
encode div_name, gen(division)
label variable landless       "Owns under 50 decimals"
label variable land           "Land, decimals"
label variable head_female    "Female head"
label variable head_widowed   "Widowed head"
label variable head_age       "Head's age"
label variable hhsize         "Household size"
label variable n_u5           "Children under 5"
label variable n_60           "Members aged 60+"
label variable muslim         "Muslim"
label variable fi_score       "Food insecurity score, 0-8"
label variable sel_up_noapply "Selected by Union Parishad without applying"
label variable sel_applied_up "Applied to Union Parishad"
label variable sel_paid       "Paid to be selected"
label variable sel_connect    "Selected through a connection"
label variable bribe_seller   "Paid a bribe to the dealer"
label variable long_queue     "Long queues"
label variable far_away       "Dealer far away"
label variable card_shown     "Could show the card"
label variable up_kept_card   "Union Parishad kept the card"
label variable enl_pre2016    "Enlistment year before the programme"
label variable bought_spr     "Bought in Mar-Apr 2018"
label variable bought_aut     "Bought in Sep-Nov 2018"
label variable short_spr      "Bought under 60 kg in Mar-Apr 2018"
label variable short_aut_post "Bought under 90 kg in Sep-Nov 2018"
label variable overprice      "Paid over Tk 10 per kg"
label variable resold         "Resold ration rice"
label variable badqual        "Poor quality rice"
label variable ffp            "Any programme rice in the past 7 days"

** reporting the sample and missing values in the analysis variables
tab ym bene
misstable summarize pc_total pc_program tv_pc tot_pc hhweight idate

compress
save "$data/rice_analysis.dta", replace


**-------------------- Main estimates --------------------

** setting the weights and fixed effects for every specification
local rice_weight [pw = hhweight]
local rice_fe     absorb(village bene#dvcode) vce(cluster village)
local iv_fe       absorb(village bene#dvcode) cluster(village)

** Table 1. targeting, beneficiaries against other households
foreach v in landless land head_female head_widowed head_age hhsize n_u5 n_60 muslim fi_score {
    regress `v' bene `rice_weight', vce(cluster village)
    estimates save "$data/est_tg_`v'", replace
}

** Table 2. first stage, programme rice in the home in exposure months
eststo fs1: reghdfe pc_program Z `rice_weight', `rice_fe'
eststo fs2: reghdfe ffp Z `rice_weight', `rice_fe'
eststo fs3: reghdfe pc_program Z if ym <= tm(2019m1) `rice_weight', `rice_fe'
eststo fs4: reghdfe pc_program Z2 `rice_weight', `rice_fe'
eststo fs5: reghdfe pc_program Z `rice_weight', ///
    absorb(village bene#dvcode landless#ym head_female#ym) vce(cluster village)

** Table 3. total rice eaten per kg of ration rice in the home with 2SLS
eststo iv_main:       ivreghdfe pc_total (pc_program = Z) `rice_weight', `iv_fe'
eststo iv_late:       ivreghdfe pc_total (pc_program = Z2) `rice_weight', `iv_fe'
eststo iv_novjan:     ivreghdfe pc_total (pc_program = Z) if ym <= tm(2019m1) `rice_weight', `iv_fe'
eststo iv_nospring:   ivreghdfe pc_total (pc_program = Z) if ym <= tm(2019m2) `rice_weight', `iv_fe'
eststo iv_groupmonth: ivreghdfe pc_total (pc_program = Z) `rice_weight', ///
    absorb(village bene#dvcode landless#ym head_female#ym) cluster(village)

** Table 4 and Table A4. rice by source per kg of ration rice, all months and November-January
foreach y in mkt own wage gift {
    eststo src_`y': ivreghdfe pc_`y' (pc_program = Z) `rice_weight', `iv_fe'
    eststo nj_`y':  ivreghdfe pc_`y' (pc_program = Z) if ym <= tm(2019m1) `rice_weight', `iv_fe'
}

** Table 5. spending per Tk of subsidy value with 2SLS
summarize tv_pc if bene == 1 & expo == 1, detail
foreach y in pc_total sp_ricemkt_pc sp_nonrice_pc asf_items nf_week_pc tot_pc {
    eststo mpc_`y': ivreghdfe `y' (tv_pc = Z) `rice_weight', `iv_fe'
}

** Table 6. cash benchmark, Engel slopes among households without a card
foreach y in pc_total sp_ricemkt_pc sp_nonrice_pc asf_items nf_week_pc {
    eststo eng_`y': reghdfe `y' tot_pc if bene == 0 `rice_weight', absorb(village ym) vce(cluster village)
}

** comparing rice per Tk from the ration with cash and with a fully additional ration
estimates restore mpc_pc_total
display "Rice kg per Tk, ration 2SLS = " %7.4f _b[tv_pc] " (SE " %6.4f _se[tv_pc] ")"
estimates restore eng_pc_total
display "Rice kg per Tk, cash benchmark = " %7.4f _b[tot_pc]
summarize pvill
display "Rice kg per Tk if fully additional = " %7.4f 1 / (r(mean) - 10)

** Figure 4 and Table A8. beneficiary gap by interview month against February 2019
foreach y in pc_program pc_total pc_mkt {
    reghdfe `y' b_m* `rice_weight', `rice_fe'
    estimates save "$data/est_es_`y'", replace
}

** adding the first-stage F and the outcome mean to the first stage and Engel models
foreach m in fs1 fs2 fs3 fs4 fs5 eng_pc_total eng_sp_ricemkt_pc eng_sp_nonrice_pc ///
             eng_asf_items eng_nf_week_pc {
    estimates restore `m'
    estadd scalar fs_f = e(F)
    summarize `e(depvar)' if e(sample), meanonly
    estadd scalar ymean = r(mean)
    estimates save "$data/est_`m'", replace
}

** adding the first-stage F, tests of 1 and 0 and the outcome mean to the 2SLS models
foreach m in iv_main iv_late iv_novjan iv_nospring iv_groupmonth ///
             src_mkt src_own src_wage src_gift nj_mkt nj_own nj_wage nj_gift ///
             mpc_pc_total mpc_sp_ricemkt_pc mpc_sp_nonrice_pc mpc_asf_items mpc_nf_week_pc mpc_tot_pc {
    estimates restore `m'
    local x "`e(instd)'"
    estadd scalar kp_f = e(widstat)
    test `x' = 1
    estadd scalar p_one = r(p)
    test `x' = 0
    estadd scalar p_zero = r(p)
    summarize `e(depvar)' if e(sample), meanonly
    estadd scalar ymean = r(mean)
    estimates save "$data/est_`m'", replace
}


**-------------------- Appendix estimates --------------------

** Table A3. placebo outcomes fixed before the interview month
foreach y in landless land hhsize head_female head_age n_u5 fi_score nf_annual_pc {
    reghdfe `y' Z `rice_weight', `rice_fe'
    summarize `y' if e(sample), meanonly
    estadd scalar ymean = r(mean)
    estimates save "$data/est_pl_`y'", replace
}

** Table A5. first stage and 2SLS without survey weights
eststo uw_fs:     reghdfe pc_program Z, `rice_fe'
eststo uw_main:   ivreghdfe pc_total (pc_program = Z), `iv_fe'
eststo uw_novjan: ivreghdfe pc_total (pc_program = Z) if ym <= tm(2019m1), `iv_fe'
eststo uw_mkt:    ivreghdfe pc_mkt (pc_program = Z), `iv_fe'

** Table A6. controls, March, other fixed effects and a stricter price cutoff
local hh_controls hhsize n_u5 landless head_female
eststo alt_controls: ivreghdfe pc_total `hh_controls' (pc_program = Z) `rice_weight', `iv_fe'
eststo alt_nomarch:  ivreghdfe pc_total (pc_program = Z) if ym != tm(2019m3) `rice_weight', `iv_fe'
eststo alt_femhead:  ivreghdfe pc_total (pc_program = Z) `rice_weight', ///
    absorb(village bene#dvcode head_female#ym) cluster(village)
eststo alt_divmonth: ivreghdfe pc_total (pc_program = Z) `rice_weight', ///
    absorb(village bene#dvcode dvcode#ym) cluster(village)
eststo alt_cheap15:  ivreghdfe pc_total (pc_program15 = Z) `rice_weight', `iv_fe'

** adding the first-stage F, tests and the outcome mean and saving each model
estimates restore uw_fs
estadd scalar fs_f = e(F)
summarize pc_program if e(sample), meanonly
estadd scalar ymean = r(mean)
estimates save "$data/est_uw_fs", replace

foreach m in uw_main uw_novjan uw_mkt alt_controls alt_nomarch alt_femhead alt_divmonth alt_cheap15 {
    estimates restore `m'
    local x "`e(instd)'"
    estadd scalar kp_f = e(widstat)
    test `x' = 1
    estadd scalar p_one = r(p)
    test `x' = 0
    estadd scalar p_zero = r(p)
    summarize `e(depvar)' if e(sample), meanonly
    estadd scalar ymean = r(mean)
    estimates save "$data/est_`m'", replace
}
