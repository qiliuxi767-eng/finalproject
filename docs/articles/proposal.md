# BST260 Final Project Proposal

**Prepared for the BST260 Teaching Team, Fall 2026**

This document retains the original analysis plan under updated study
titles. The notes below each research question describe changes made
during analysis.

## 1. NCHS Birth Database: How Does Low Birth Weight Prevalence Vary by Maternal Age?

### Research Question

How is maternal age associated with low birth weight among singleton
live births in the United States in 2025?

**Update, December 18, 2026.** The final models omitted marital status
because reporting was incomplete. Both primary logistic models used the
same complete cases. I added natural cubic splines to explore how the
association varied across age without imposing age groups. For the
gestational age analysis, I refitted the adjusted model on the
restricted sample before adding gestational week.

### Data and Study Population

This analysis will use the 2025 Natality Public-Use File from NCHS. Each
record represents one live birth. The analysis will include only
singleton births. The NCHS user guide will be used to check the file
layout and missing-value codes before the data are read with
`nchsNatality`.

### Exposure and Outcome

The exposure is maternal age (`MAGER`). Age will be grouped as under 20,
20–24, 25–29, 30–34, 35–39, and 40 or older. The reference group will be
ages 25–29.

The outcome is low birth weight, which is defined as a recorded birth
weight (`DBWT`) below 2,500 g. It will be coded as a binary variable.
Missing-value codes will be changed to `NA`. Births with missing
maternal age or birth weight will be excluded. The number of excluded
records will be reported.

### Adjustment Variables

The adjusted model will include maternal race and Hispanic origin,
education, marital status, and live-birth order. These variables were
chosen in advance because they may be related to both maternal age at
delivery and birth weight. The model will also include infant sex
because it is related to birth weight. Only records with complete data
for these variables will be included in the adjusted model.

A sensitivity analysis will add gestational age, which may be on the
pathway between maternal age and birth weight.

### Data Processing

### Step 1. Build and Check the Analysis Dataset

The 2025 Natality file will be checked against the NCHS user guide and
converted to Parquet with `nchsNatality`. The number of records in the
original file and the Parquet files will be compared to check that all
records were retained during conversion.

DuckDB will read the fields needed for the analysis and select singleton
live births. Missing-value codes will be recoded using the NCHS user
guide. Maternal age will be grouped as described above. Low birth weight
will be coded as 1 for a recorded birth weight below 2,500 g and 0 for a
recorded birth weight of 2,500 g or more. Records with missing birth
weight will keep a missing outcome.

Before exclusions for missing age or birth weight, a quality control
table will show the number of singleton births and the number with
missing birth weight by birth month and maternal age group. Records with
missing maternal age will be counted separately. A second table will
show how many records are kept or excluded at each step, including the
additional exclusions for missing covariates in the adjusted model.

### Step 2. Compare Low Birth Weight Percentages by Maternal Age

DuckDB will summarize the number of births with known birth weight and
the number with low birth weight in each maternal age group. The
percentage with low birth weight will be calculated by dividing the
second count by the first.

The results table will show both counts and the percentage for each age
group. This will show which age groups had higher or lower observed
percentages of low birth weight among singleton births with known
maternal age and birth weight.

### Step 3. Estimate the Association Before and After Adjustment

Goisis et al. ([2017](#ref-Goisis2017)) used Finnish birth records to
examine whether the association between maternal age and low birth
weight was still present when births within the same family were
compared. The analysis of the 2025 U.S. Natality data will examine how
the association changes after adjustment for the characteristics listed
above.

Two logistic regression models will be fitted. The first model will
include maternal age group only. The second model will also include the
prespecified adjustment variables. Both models will use the same
complete-case sample so that changes in the estimates can be compared on
the same set of births.

The results table will report unadjusted and adjusted odds ratios with
95% confidence intervals. Each maternal age group will be compared with
the 25–29 age group. A sensitivity analysis will add gestational age to
the adjusted model and report how the estimates change.

### Interpretation

The results will describe an association among singleton live births.
Some information on birth certificates may be recorded incorrectly.
Maternal characteristics that are not measured in the file may also
affect the results.

## 2. NHANES: How Do Logistic Regression, Support Vector Machines, and Random Forests Compare in Classifying Adult Obesity?

### Research Question

How well do logistic regression and a radial basis function support
vector machine distinguish adults with and without obesity using the
family income-to-poverty ratio and demographic variables in the
2009–2012 NHANES teaching data?

**Update, December 18, 2026.** The final analysis focuses on classifier
performance with a common set of predictors ([Boakye et al.
2025](#ref-Boakye2025); [Jeon et al. 2023](#ref-Jeon2023)). After
examining the test results for the two planned classifiers, I added
random forest ([Breiman 2001](#ref-Breiman2001)) as an exploratory
comparison. The same test set was used again, so this comparison should
be interpreted cautiously.

### Data and Study Population

This analysis will use data from the 2009–2010 and 2011–2012 survey
cycles in the `NHANES` R package. The unit of analysis is one adult
participant. The analysis will include adults aged 20 years or older.
Participant IDs will be checked because the resampled teaching dataset
may include more than one record for the same person. Pregnant
participants will be excluded if pregnancy status is available.

### Exposure and Outcome

The main predictor is the family income-to-poverty ratio (`Poverty`).
For the descriptive table and figure, the ratio will be divided into
three groups: 1.30 or below, above 1.30 through 3.50, and above 3.50.
These cutoffs come from Ogden et al. ([2017](#ref-Ogden2017)). Both
models will use the original continuous ratio.

The outcome is obesity, which is defined as a measured BMI of at least
30 kg/m². BMI will be left out of the set of predictors because it is
used to define the outcome. Both models will use the same records with
complete data for the outcome and all predictors. The number of records
excluded due to missing data will be reported.

### Prespecified Covariates

Both models will include age, sex, and race and ethnicity. These
variables were chosen in advance because they may be related to both
income and obesity. Ogden et al. ([2017](#ref-Ogden2017)) reported that
the relationship between income and obesity prevalence varied across
demographic groups.

### Analysis and Planned Outputs

A table and figure will show the percentage of participants with obesity
in each income group, separately by sex. Logistic regression will serve
as the baseline model. The second model will be a support vector machine
with a radial basis function kernel (RBF SVM), which can learn a
nonlinear boundary between the two groups ([Cortes and Vapnik
1995](#ref-CortesVapnik1995)).

Both models will use the same predictors and the same test set. All
records from the same participant will stay together when the data are
split into training and test sets. The same rule will apply to the
cross-validation folds used for SVM tuning. Scaling and tuning will use
only the training data. The models will be compared using ROC AUC on the
held-out test set.

### Interpretation

The results will show how well each model distinguishes adults with and
without obesity in the teaching dataset. Income and obesity were
measured in the same survey, so the analysis cannot establish which came
first. Missing data and resampling may affect how broadly the results
apply.

## Deliverables

The `finalproject` R package will contain two Quarto vignettes, one for
each dataset. The `README.md` will summarize the project and link to the
public site at <https://qiliuxi767-eng.github.io/finalproject/>.

## References

Boakye, Nancy Fosua, Ciarán Courtney O’Toole, Amirhossein Jalali, and
Ailish Hannigan. 2025. “Comparing Logistic Regression and Machine
Learning for Obesity Risk Prediction: A Systematic Review and
Meta-Analysis.” *International Journal of Medical Informatics* 199:
105887. <https://doi.org/10.1016/j.ijmedinf.2025.105887>.

Breiman, Leo. 2001. “Random Forests.” *Machine Learning* 45 (1): 5–32.
<https://doi.org/10.1023/A:1010933404324>.

Cortes, Corinna, and Vladimir Vapnik. 1995. “Support-Vector Networks.”
*Machine Learning* 20 (3): 273–97. <https://doi.org/10.1007/BF00994018>.

Goisis, Alice, Hanna Remes, Kieron Barclay, Pekka Martikainen, and Mikko
Myrskylä. 2017. “Advanced Maternal Age and the Risk of Low Birth Weight
and Preterm Delivery: A Within-Family Analysis Using Finnish Population
Registers.” *American Journal of Epidemiology* 186 (11): 1219–26.
<https://doi.org/10.1093/aje/kwx177>.

Jeon, Junhwi, Sunmi Lee, and Chunyoung Oh. 2023. “Age-Specific Risk
Factors for the Prediction of Obesity Using a Machine Learning
Approach.” *Frontiers in Public Health* 10: 998782.
<https://doi.org/10.3389/fpubh.2022.998782>.

Ogden, Cynthia L., Tala H. Fakhouri, Margaret D. Carroll, et al. 2017.
“Prevalence of Obesity Among Adults, by Household Income and Education —
United States, 2011–2014.” *MMWR Morbidity and Mortality Weekly Report*
66 (50): 1369–73. <https://doi.org/10.15585/mmwr.mm6650a1>.
