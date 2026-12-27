**==============================================================================
** 01_run_all.do
** Tk 10 rice and whether a food ration is treated like cash, runs the whole project
** Input   BIHS 2018-19 module files in input/round3
** Output  analysis data and saved estimates in output/data, tables in output/tables,
**         figures in output/figures and the log in output/logs
**==============================================================================


**-------------------- Setup --------------------

version 17
clear all
capture log close

** setting project folders
global root    "C:/path/to/folder"
global code    "$root/code/stata"
global input   "$root/input"
global data    "$root/output/data"
global tables  "$root/output/tables"
global figures "$root/output/figures"
global logs    "$root/output/logs"

** naming the BIHS module files used in the project
global cover_r3   "$input/round3/009_bihs_r3_male_mod_a.dta"
global roster_r3  "$input/round3/010_bihs_r3_male_mod_b1.dta"
global land_r3    "$input/round3/020_bihs_r3_male_mod_g.dta"
global nonfood_r3 "$input/round3/061_bihs_r3_male_mod_p1.dta"
global annual_r3  "$input/round3/062_bihs_r3_male_mod_p2.dta"
global ration_r3  "$input/round3/071_bihs_r3_male_mod_ua.dta"
global food_r3    "$input/round3/096_bihs_r3_female_mod_o1.dta"
global recall_r3  "$input/round3/105_bihs_r3_female_mod_x1.dta"
global fies_r3    "$input/round3/111_bihs_r3_female_mod_x51.dta"
global weight_r3  "$input/round3/158_BIHS sampling weights_r3.dta"

** starting the log
log using "$logs/tk10_rice_ration.log", replace text

** setting the graph scheme
set scheme s2color


**-------------------- Running the project --------------------

do "$code/02_main.do"
do "$code/03_tables_figures.do"

log close
