# NHANES: How Do Logistic Regression, Support Vector Machines, and Random Forests Compare in Classifying Adult Obesity?

## Defining the comparison

With the same four predictors, does either a radial basis function
support vector machine (RBF SVM) or a random forest distinguish adults
with and without obesity better than logistic regression? I compared the
models using the area under the receiver operating characteristic curve
(AUC) on held-out participants. Each participant’s BMI was measured
during the survey, so the task is to classify current obesity.

A systematic review compared logistic regression with machine learning
in obesity prediction ([Boakye et al. 2025](#ref-Boakye2025)). In an
age-specific study, Jeon et al. ([2023](#ref-Jeon2023)) evaluated
several classifiers, including an SVM with a radial basis function
kernel. These studies motivated a narrower comparison in the NHANES
teaching data. I held the predictor set fixed to examine what changing
the model could achieve. Differences in study populations and available
measurements make published AUCs poor benchmarks for this sample.

The planned comparison was logistic regression versus RBF SVM. I added
random forest as an exploratory analysis after seeing the initial test
results. The test set therefore provides a less independent check on the
expanded comparison.

## Selecting participants

The [NHANES teaching dataset](https://cran.r-project.org/package=NHANES)
resamples participants from 2009–2010 and 2011–2012 ([NHANES package
maintainers, n.d.](#ref-TeachingData)). I retained one record per adult
ID before splitting the data to avoid including the same participant in
training and testing.

| stage                         |      n | excluded |
|:------------------------------|-------:|---------:|
| Original NHANES observations  | 10,000 |       NA |
| Adults aged 20 years or older |  7,235 |    2,765 |
| Unique adult participants     |  4,654 |    2,581 |
| Known pregnancies excluded    |  4,605 |       49 |
| Complete analytical sample    |  4,206 |      399 |

Each survey cycle contributed 5,000 rows. Among 7,235 adult observations
aged 20 or older, 4,654 IDs were unique. Keeping one record per ID
removed 2,581 repeated observations. This choice trades the teaching
dataset’s resampling frequencies for a clear participant-level analysis.

I excluded 49 known pregnancies and retained unknown or unavailable
pregnancy status. Pregnancy status was unavailable for many
participants, so some pregnancies may remain. A further 399 participants
lacked required measurements or predictors. The 4,206 remaining
participants had a mean age of 47.4 years and a mean BMI of 28.9 kg/m².
Of these, 1,539 (36.6%) had a BMI of at least 30 kg/m².

Pregnancy status was unavailable for 3,535 unique adults, including
people for whom the question was inapplicable. Requiring an explicit
negative response would exclude many otherwise eligible participants.
Before the pregnancy exclusion, 359 adults lacked PIR and 45 lacked BMI.
These counts refer to individual variables and may overlap. The cohort
table reports exclusions sequentially, so the 399 complete-case
exclusions are counted only once. If income reporting varies with
obesity, complete-case percentages may differ from those in all eligible
adults.

## Exploring income patterns

Ogden et al. ([2017](#ref-Ogden2017)) found that income patterns in
adult obesity varied by sex. I used their income categories to check
whether a single income trend might obscure different patterns in the
teaching sample. Their nationally weighted, age-adjusted estimates for
2011–2014 have a different target from the raw percentages below.

Following Ogden et al. ([2017](#ref-Ogden2017)), I grouped the family
income-to-poverty ratio (PIR) as low (≤1.30), middle (\>1.30 to 3.50
inclusive) and high (\>3.50). A ratio of 1 represents the family poverty
threshold. These cutoffs express income relative to family needs and are
fixed across groups. A ratio of 1.30 belongs to the low group and 3.50
to the middle group. The highest recorded value of 5 pools higher
incomes. For classification I retained the recorded numeric ratio to
preserve variation within groups.

| income group | total | obesity cases | obesity pct |
|:-------------|------:|--------------:|------------:|
| Low          | 1,161 |           456 |        39.3 |
| Middle       | 1,489 |           566 |        38.0 |
| High         | 1,556 |           517 |        33.2 |

Across income groups, prevalence fell from 39.3% to 38.0% to 33.2%. The
breakdown by sex shows which participants contributed to this pooled
pattern.

| Sex    | income group | total | obesity cases | obesity pct |
|:-------|:-------------|------:|--------------:|------------:|
| female | Low          |   635 |           302 |        47.6 |
| female | Middle       |   761 |           288 |        37.8 |
| female | High         |   746 |           236 |        31.6 |
| male   | Low          |   526 |           154 |        29.3 |
| male   | Middle       |   728 |           278 |        38.2 |
| male   | High         |   810 |           281 |        34.7 |

![](figures/nhanes_obesity_income.png)

Sample obesity percentages by sex and family income.

Among women, prevalence fell from 47.6% to 31.6% across income groups.
Among men it peaked in the middle group (38.2%). These unweighted
percentages describe unique participants in this teaching sample.
Deduplication changes the original resampling frequencies, and the
results cannot be interpreted as national estimates or as a formal test
of interaction.

The low-to-high difference among women was about 16 percentage points.
Among men, prevalence rose from 29.3% to 38.2% and then fell to 34.7%. A
single overall contrast conceals that change in direction. The
sex-specific patterns are descriptive and may also reflect differences
in age composition.

## Comparing classifiers

I used logistic regression as a baseline because it gives a score from a
simple combination of predictors. The RBF SVM can fit curved boundaries
by comparing each observation with nearby training examples ([Cortes and
Vapnik 1995](#ref-CortesVapnik1995); [Jeon et al. 2023](#ref-Jeon2023)).
Random forest combines trees fitted to resampled training data and
considers a random subset of predictors at each split ([Breiman
2001](#ref-Breiman2001)). A tree can split first by sex and then at
different income levels within each branch. This gives one concrete
reason to test a tree-based model alongside a kernel method.

Age, sex and the survey’s race and ethnicity categories describe
demographic composition that can vary across income groups. The
comparison tests whether that flexibility helps when individual
characteristics overlap across the two outcome groups.

The predictors were continuous PIR, age, sex and race/ethnicity. I
excluded BMI because it defines the outcome. The training set contained
3,364 adults and the test set contained 842. Cross-validation on the
training data selected cost 1 and gamma 1 for the SVM and one candidate
predictor per split for random forest.

### Tuning models

The training sample had an obesity prevalence of 37.5%, compared with
33.0% in the test sample. I selected settings by mean cross-validation
AUC within the training set. The SVM grid included nine pairs of cost
and gamma. Cost controls the penalty for classification errors, while
gamma controls how local each observation’s influence is. For random
forest, mtry determines the number of candidate predictors at each
split.

| cost | gamma | mean cv auc |
|-----:|------:|------------:|
|  1.0 |  1.00 |      0.5954 |
|  0.1 |  1.00 |      0.5923 |
| 10.0 |  1.00 |      0.5827 |
|  0.1 |  0.10 |      0.5783 |
| 10.0 |  0.10 |      0.5774 |
|  1.0 |  0.10 |      0.5740 |
|  1.0 |  0.01 |      0.5738 |
|  0.1 |  0.01 |      0.5725 |
| 10.0 |  0.01 |      0.5696 |

| mtry | mean cv auc |
|-----:|------------:|
|    1 |      0.5915 |
|    2 |      0.5772 |
|    3 |      0.5612 |
|    4 |      0.5568 |

The best mean validation AUCs were 0.5954 for the SVM and 0.5915 for
random forest. They were close, and their order reversed on the test
set. This illustrates why the highest tuning score alone provides
limited evidence about performance on new participants.

### Evaluating test performance

| Model               | Test AUC | Training N | Test N |
|:--------------------|---------:|-----------:|-------:|
| Logistic Regression |    0.612 |      3,364 |    842 |
| Random Forest       |    0.608 |      3,364 |    842 |
| RBF SVM             |    0.565 |      3,364 |    842 |

![](figures/nhanes_roc.png)

Receiver operating characteristic curves on the test set.

AUC measures how well a score ranks cases relative to noncases ([Hanley
and McNeil 1982](#ref-Hanley1982)). Logistic regression achieved an AUC
of 0.612. In a randomly selected pair with one case and one noncase, the
model ranked the case higher about 61% of the time, counting ties as
half. Random forest was close (0.608), and the RBF SVM scored 0.565.

The diagonal represents chance ranking. Curves near it indicate
considerable overlap in scores between cases and noncases. AUC
summarizes ranking across thresholds. It does not tell us whether
predicted probabilities are calibrated or which threshold would be
appropriate for screening.

## Interpreting model differences

The predictors describe broad demographic groups. For example, 302 of
635 women in the lowest income group had obesity, leaving 333 without
obesity. Even the group with the highest observed prevalence contains
many people in both categories. A model can fit differences between
groups and still struggle to rank individuals within them. The test
results cannot distinguish limited predictor information from
sensitivity to the training split or tuning grid.

## Summarizing findings

Neither flexible classifier improved on the logistic regression test AUC
in this sample. All three showed limited discrimination. The 0.004 gap
between logistic regression and random forest is too small to claim
superiority from this split alone. Repeated participant-level splits or
an independent validation sample would help assess how stable the
ranking is. This cross-sectional analysis cannot establish temporal
order or predict future obesity. The comparison also cannot isolate the
incremental contribution of income without a model omitting it.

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

Hanley, James A., and Barbara J. McNeil. 1982. “The Meaning and Use of
the Area Under a Receiver Operating Characteristic (ROC) Curve.”
*Radiology* 143 (1): 29–36.
<https://doi.org/10.1148/radiology.143.1.7063747>.

Jeon, Junhwi, Sunmi Lee, and Chunyoung Oh. 2023. “Age-Specific Risk
Factors for the Prediction of Obesity Using a Machine Learning
Approach.” *Frontiers in Public Health* 10: 998782.
<https://doi.org/10.3389/fpubh.2022.998782>.

NHANES package maintainers. n.d. *NHANES Package Documentation and
Resampling Notes*.
<https://cran.r-project.org/web/packages/NHANES/readme/README.html>.

Ogden, Cynthia L., Tala H. Fakhouri, Margaret D. Carroll, et al. 2017.
“Prevalence of Obesity Among Adults, by Household Income and Education —
United States, 2011–2014.” *MMWR Morbidity and Mortality Weekly Report*
66 (50): 1369–73. <https://doi.org/10.15585/mmwr.mm6650a1>.
