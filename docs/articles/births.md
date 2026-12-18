# NCHS Birth Database: How Does Low Birth Weight Prevalence Vary by Maternal Age?

## Reviewing prior studies

A US study of full-term first births ([Teasdale et al.
2026](#ref-Teasdale2026)) examined differences at the extremes of
maternal age. In Finland, Goisis et al. ([2017](#ref-Goisis2017)) found
that comparisons within families changed the apparent association with
older maternal age. These findings motivated two questions. Does the age
pattern appear in a broader US singleton cohort, and how does it change
after accounting for measured characteristics?

A regional study in China also examined maternal age and adverse birth
weight outcomes ([Huang et al. 2025](#ref-Huang2025)). The populations
and eligibility rules differ across studies. Here I include singleton
births of all birth orders and gestational durations in one US calendar
year. This lets me compare the observed burden across age groups and
examine whether the pattern persists when groups are compared at similar
measured characteristics.

## Defining the population

The [NCHS public-use
files](https://www.cdc.gov/nchs/data_access/Vitalstatsonline.htm) record
individual live births. I used the 2025 US occurrence file,
`Nat2025PublicUS.c20260624.r20260922.txt`. The geographic target is
births occurring in the 50 states and DC, including births to
nonresidents. Resident-based totals can differ.

## Parsing birth records

Each variable occupies a specified range of positions. The [2025 user
guide](https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2025.pdf)
was the coding reference ([National Center for Health Statistics,
n.d.](#ref-BirthGuide)). The file check reported CRLF endings and 1,345
characters per sampled record versus 1,330 documented. I kept the
original file intact and inspected 1,000 records before conversion. The
length discrepancy is a reason to check extracted values. Matching row
counts alone cannot establish correct field positions.

[nchsNatality](https://github.com/vjcitn/nchsNatality) packed the
records into 12 monthly Parquet files. DuckDB could then read selected
columns directly. The original record count, Parquet count and sum of
monthly counts all equaled 3,619,990. The query returned 236 columns. A
row represents one live birth. The file is national, so a restriction on
one state’s reporting can affect the completeness of a particular field
across the whole file.

The extracted text occupied about 4.5 GiB. The 12 Parquet files together
occupied about 82 MiB on my machine. Fixed-width records reserve space
for every field, including blanks. Parquet stores values by column, so
repeated codes can compress efficiently. The smaller disk footprint does
not measure peak memory use. I checked the monthly counts separately to
look for missing partitions.

The following example counts all records before applying eligibility
criteria. The monthly missingness table below uses only singleton
births.

``` sql
SELECT DOB_MM, COUNT(*) AS births
FROM read_parquet('natality_2025_parquet/*.parquet')
GROUP BY DOB_MM ORDER BY DOB_MM
```

## Selecting the cohort

I restricted the analysis to singletons (`DPLURAL = 1`) because multiple
births have a different birth weight distribution. Maternal age
(`MAGER`) uses codes 12–50 with grouped endpoints. Valid birth weights
(`DBWT`) range from 227 to 8,165 g. Code 9999 means unknown. A birth
weighing exactly 2,500 g is outside the low birth weight group.

| step | stage                               |         n | excluded | retained pct |
|-----:|:------------------------------------|----------:|---------:|-------------:|
|    1 | All live births                     | 3,619,990 |       NA |       100.00 |
|    2 | Singleton live births               | 3,510,063 |  109,927 |        96.96 |
|    3 | Valid maternal age and birth weight | 3,506,671 |    3,392 |        96.87 |
|    4 | Complete regression covariates      | 3,414,673 |   91,998 |        94.33 |
|    5 | Valid gestational age               | 3,413,512 |    1,161 |        94.30 |

The third row defines the prevalence denominator. The next row requires
recorded maternal race and Hispanic origin (`MRACEHISP` 1–7), education
(`MEDUC` 1–8 with `F_MEDUC = 1`), live birth order (`LBO_REC` 1–8) and
infant sex (M or F). The last row additionally requires an obstetric
estimate of 17–47 weeks.

Among all births, 109,927 were part of multiple deliveries. The
singleton file had no missing maternal age codes. Its 3,392 unusable
weights account for the entire next reduction in sample size. The age
codes at the endpoints pool ages 10–12 and 50 or older, which limits
interpretation at the extremes.

## Assessing missing weights

Of 3,510,063 singletons, 3,392 lacked usable weight (0.097%).
Missingness ranged from 0.0803% in January to 0.1227% in November. Both
sets of margins reconcile to the same totals.

| age group | total births | missing weight | missing pct |
|:----------|-------------:|---------------:|------------:|
| Under 20  |      125,467 |             90 |      0.0717 |
| 20-24     |      574,113 |            596 |      0.1038 |
| 25-29     |      961,691 |          1,025 |      0.1066 |
| 30-34     |    1,079,124 |            913 |      0.0846 |
| 35-39     |      620,102 |            605 |      0.0976 |
| 40+       |      149,566 |            163 |      0.1090 |

### Checking monthly counts

| birth month | total births | missing weight | missing pct |
|------------:|-------------:|---------------:|------------:|
|           1 |      295,217 |            237 |      0.0803 |
|           2 |      267,358 |            232 |      0.0868 |
|           3 |      289,486 |            257 |      0.0888 |
|           4 |      281,277 |            246 |      0.0875 |
|           5 |      295,291 |            266 |      0.0901 |
|           6 |      289,825 |            276 |      0.0952 |
|           7 |      312,546 |            338 |      0.1081 |
|           8 |      310,629 |            308 |      0.0992 |
|           9 |      301,439 |            318 |      0.1055 |
|          10 |      297,298 |            249 |      0.0838 |
|          11 |      273,096 |            335 |      0.1227 |
|          12 |      296,601 |            330 |      0.1113 |

Even if all missing weights were above the threshold or all were below
it, overall singleton prevalence would fall between **6.92% and 7.02%**.
These bounds address missing weight only.

\
[`round`](https://rdrr.io/r/base/Round.html)`(``prevalence_pct``(`[`c`](https://rdrr.io/r/base/c.html)`(``242848``, ``242848`` ``+`` ``3392``)``, `[`rep`](https://rdrr.io/r/base/rep.html)`(``3510063``, ``2``)``)``, ``2``)`

    [1] 6.92 7.02

Age-specific missingness ranged from 0.0717% below age 20 to 0.1090% at
age 40 or older. The largest missing count was at ages 25–29 (1,025), a
much larger group. Comparing percentages prevents that count from being
mistaken for the highest rate of missingness.

## Handling missing covariates

I omitted marital status because 394,391 records in the full file lacked
this field. The user guide describes restrictions on reporting marital
status for California. Requiring this variable could change the
geographic composition of the sample.

Following the emphasis on transparent reporting in the TARMOS framework
([Lee et al. 2021](#ref-Lee2021)), I kept all eligible births for
prevalence and reported the additional 91,998 exclusions for regression.
Hughes et al. ([2019](#ref-Hughes2019)) explain why the pattern of
missingness matters. Complete cases may differ systematically from
excluded births, even when the excluded proportion is small.

## Comparing prevalence

The cohort selection yielded 3,506,671 eligible births. Of these,
242,848 weighed less than 2,500 g (6.93%).

| age group | total births | lbw births | lbw percentage |
|:----------|-------------:|-----------:|---------------:|
| Under 20  |      125,377 |     12,896 |          10.29 |
| 20-24     |      573,517 |     43,280 |           7.55 |
| 25-29     |      960,666 |     60,581 |           6.31 |
| 30-34     |    1,078,211 |     67,807 |           6.29 |
| 35-39     |      619,497 |     44,275 |           7.15 |
| 40+       |      149,403 |     14,009 |           9.38 |

![](figures/lbw_prevalence.png)

Observed prevalence by maternal age. The dashed line marks overall
prevalence.

Mothers aged 30–34 had the lowest observed percentage but accounted for
the largest number of low birth weight births (67,807). This group also
had the most births overall.

The absolute difference between mothers under 20 and those aged 25–29
was 3.98 percentage points, about 40 additional low birth weight births
per 1,000 observed births. At ages 40 or older the corresponding
difference was 3.07 points. The two groups aged 25–29 and 30–34 differed
by only 0.02 points.

## Estimating odds ratios

Both logistic models used the same 3,414,673 complete cases. I grouped
births with identical predictors and modeled counts of low and other
birth weights using a binomial likelihood. The adjusted model included
maternal race and Hispanic origin, education, live birth order and
infant sex as categorical variables. They describe differences in social
context, reproductive history and infant characteristics. Race and
ethnicity are social categories.

Using the same complete cases for both models avoids changing the sample
when covariates enter the model. This excludes 2.62% of the descriptive
cohort. The crude odds ratios can therefore differ slightly from odds
ratios reconstructed from the prevalence table. For each combination of
predictors, the binomial response contains the number of cases and the
number of noncases. Each birth contributes once, even when thousands of
records share a row.

The table gives odds ratios and 95% Wald confidence intervals relative
to ages 25–29 (OR 1). These are model-based intervals and do not capture
systematic error.

| Age      | Unadjusted          | Adjusted            |
|:---------|:--------------------|:--------------------|
| Under 20 | 1.708 (1.674–1.743) | 1.036 (1.013–1.059) |
| 20-24    | 1.216 (1.200–1.232) | 0.958 (0.945–0.971) |
| 30-34    | 0.996 (0.984–1.007) | 1.128 (1.115–1.142) |
| 35-39    | 1.142 (1.127–1.157) | 1.348 (1.329–1.366) |
| 40+      | 1.535 (1.505–1.566) | 1.748 (1.713–1.785) |

![](figures/maternal_age_forest.png)

Age group odds ratios with 95% confidence intervals.

For mothers under 20 the OR fell from 1.708 to 1.036. For those aged 40
or older it rose from 1.535 to 1.749. The latter corresponds to about
75% higher adjusted odds. Differences between crude and adjusted ORs can
reflect both covariate distributions and the noncollapsibility of odds
ratios. They cannot quantify the fraction explained by confounding.

The 30–34 group illustrates why the two summaries answer different
questions. The crude OR was 0.996 (95% CI 0.984–1.007), close to equal
odds. The adjusted OR was 1.128 (1.115–1.142). At ages 20–24, the
estimate moved from 1.216 to 0.958. Education and birth order are
closely tied to age, so some adjusted comparisons involve groups with
quite different life histories.

## Modeling nonlinear associations

Natural cubic splines allow the slope to change with age. The curves
display predictions at ages 15–45. The unadjusted curve reached its
lowest displayed value around 29, while the adjusted curve was nearly
flat at ages 23–25. Some combinations of education, birth order and
young age may have little support in the data. The curves cannot
identify an optimal age for pregnancy.

![](figures/maternal_age_spline.png)

Model predictions across maternal age.

At age 24, the predicted percentages were 6.89% before adjustment and
6.04% after adjustment. At age 40 they were 8.37% and 9.53%. These are
model predictions for single ages, whereas the bars summarize observed
births within age bands. The difference matters particularly for the
open-ended 40+ category.

## Adjusting for gestational age

I refitted the adjusted model in 3,413,512 births with valid gestation
and then added gestational week as a categorical predictor.

| Age      | Adjusted restricted | Gestational age adjusted |
|:---------|:--------------------|:-------------------------|
| Under 20 | 1.036 (1.013–1.059) | 1.180 (1.146–1.215)      |
| 20-24    | 0.959 (0.946–0.972) | 1.074 (1.055–1.093)      |
| 30-34    | 1.128 (1.115–1.141) | 1.011 (0.995–1.026)      |
| 35-39    | 1.347 (1.329–1.366) | 1.036 (1.018–1.055)      |
| 40+      | 1.747 (1.712–1.784) | 1.059 (1.030–1.088)      |

Restricting the sample barely changed the OR for ages 40 and older
(1.749 to 1.748). Adding gestational week reduced it to 1.059.
Gestational duration may lie on a pathway between age and birth weight.
Conditioning on it changes the question and may introduce bias ([Wilcox
et al. 2011](#ref-Wilcox2011)). This comparison does not establish
mediation.

The change went in the opposite direction below age 20. On the same
restricted sample, the OR rose from 1.036 to 1.180 after adding
gestational week. Birth weight reflects both time in gestation and fetal
growth. Comparing births delivered in the same week cannot isolate
growth or establish what would happen if delivery were delayed.

## Summarizing findings

Observed prevalence was higher at both ends of the age distribution. The
adjusted association was strongest among older mothers. Selection into
the complete-case sample and unmeasured differences in maternal health
limit causal interpretation.

## References

Goisis, Alice, Hanna Remes, Kieron Barclay, Pekka Martikainen, and Mikko
Myrskylä. 2017. “Advanced Maternal Age and the Risk of Low Birth Weight
and Preterm Delivery: A Within-Family Analysis Using Finnish Population
Registers.” *American Journal of Epidemiology* 186 (11): 1219–26.
<https://doi.org/10.1093/aje/kwx177>.

Huang, Zhi, Yan Zhang, Jinlian Wang, Xia Tan, and Aiping Zhang. 2025.
“Impact of Maternal Age on Birth Weight-Related Adverse Outcomes in
Newborns: A Retrospective Study in South-Central China.” *BMC Pregnancy
and Childbirth* 25: 92. <https://doi.org/10.1186/s12884-025-07199-7>.

Hughes, Rachael A., Jon Heron, Jonathan A. C. Sterne, and Kate Tilling.
2019. “Accounting for Missing Data in Statistical Analyses: Multiple
Imputation Is Not Always the Answer.” *International Journal of
Epidemiology* 48 (4): 1294–304. <https://doi.org/10.1093/ije/dyz032>.

Lee, Katherine J., Kate M. Tilling, Rosie P. Cornish, et al. 2021.
“Framework for the Treatment and Reporting of Missing Data in
Observational Studies: The Treatment and Reporting of Missing Data in
Observational Studies Framework.” *Journal of Clinical Epidemiology*
134: 79–88. <https://doi.org/10.1016/j.jclinepi.2021.01.008>.

National Center for Health Statistics. n.d. *User Guide to the 2025
Natality Public Use File*. Centers for Disease Control; Prevention.
<https://ftp.cdc.gov/pub/Health_Statistics/NCHS/Dataset_Documentation/DVS/natality/UserGuide2025.pdf>.

Teasdale, Chloe A., Sean Locke, Zachary Shahn, et al. 2026.
“Age-Period-Cohort Analysis of Low Birth Weight, Early-Term Delivery,
Induction, and Cesarean-Section, US Births 1990-2019.” *American Journal
of Epidemiology* 195 (10): 2640–47.
<https://doi.org/10.1093/aje/kwag147>.

Wilcox, Allen J., Clarice R. Weinberg, and Olga Basso. 2011. “On the
Pitfalls of Adjusting for Gestational Age at Birth.” *American Journal
of Epidemiology* 174 (9): 1062–68. <https://doi.org/10.1093/aje/kwr230>.
