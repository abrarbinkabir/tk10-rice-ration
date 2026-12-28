# Is In-Kind Food Aid Treated Like Cash? Evidence from Bangladesh's Tk 10 Rice Program

Bangladesh's Food Friendly Programme sells poor rural households 30 kg of rice a month at Tk 10 per kg during set months of the year. This paper tests whether households treat this ration like a cash transfer or eat more rice because of it. Interview timing relative to ration sales in the 2018-19 Bangladesh Integrated Household Survey serves as an instrument for having ration rice at home.

## Structure

```
tk10-rice-ration/
├── README.md
├── .gitignore
├── code/
│   └── stata/
│       ├── 01_run_all.do          # sets folders, runs everything
│       ├── 02_main.do             # cleans data, runs regressions
│       └── 03_tables_figures.do   # builds tables and figures
├── input/
│   └── round3/                    # BIHS 2018-19 files
└── output/
    ├── data/                      # cleaned data and estimates
    ├── tables/                    # LaTeX tables
    ├── figures/                   # PNG figures
    └── logs/                      # Stata log
```

## Requirements

Stata 17 or later with these packages from SSC:

```stata
ssc install reghdfe
ssc install ftools
ssc install estout
ssc install coefplot
ssc install ivreghdfe
ssc install ivreg2
ssc install ranktest
```

The Stata graphs use the Palatino Linotype font. Install the font, or change the `graph set window fontface` line in `03_tables_figures.do`.

## Data

The paper uses the Bangladesh Integrated Household Survey (BIHS), available from the IFPRI Dataverse (https://dataverse.harvard.edu/dataverse/IFPRI). The survey files are not shared here. Place these files in the `input` folders and keep the original file names.

`input/round3/`
- `009_bihs_r3_male_mod_a.dta`  household identification
- `010_bihs_r3_male_mod_b1.dta`  household roster
- `020_bihs_r3_male_mod_g.dta`  land
- `061_bihs_r3_male_mod_p1.dta`  non-food spending, monthly
- `062_bihs_r3_male_mod_p2.dta`  non-food spending, yearly
- `071_bihs_r3_male_mod_ua.dta`  Tk 10 rice programme
- `096_bihs_r3_female_mod_o1.dta`  food consumption
- `105_bihs_r3_female_mod_x1.dta`  24-hour food recall
- `111_bihs_r3_female_mod_x51.dta`  food insecurity
- `158_BIHS sampling weights_r3.dta`  sampling weights

Set the `root` folder at the top of `01_run_all` before running the paper's code.
