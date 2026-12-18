# finalproject

## Exploring public health disparities in the United States

Explore two questions about US health data. The birth records study examines how an association changes after adjustment. The adult survey study tests whether more flexible models improve classification when the predictors stay the same.

### [NCHS Birth Database: How Does Low Birth Weight Prevalence Vary by Maternal Age?](https://qiliuxi767-eng.github.io/finalproject/articles/births.html)

Among 3,506,671 singleton births in the 2025 US natality file with usable age and weight, 6.93% weighed less than 2,500 g. Prevalence was highest below age 20 (10.29%), yet the largest number of cases occurred at ages 30–34. Follow the records from a fixed-width file to monthly Parquet files, then see how adjustment changed the age comparisons.

### [NHANES: How Do Logistic Regression, Support Vector Machines, and Random Forests Compare in Classifying Adult Obesity?](https://qiliuxi767-eng.github.io/finalproject/articles/income.html)

Using the same income and demographic predictors, logistic regression achieved a test AUC of 0.612, random forest 0.608 and the radial basis function SVM 0.565. See how the models were tuned and why a small difference on one test set offers limited evidence for choosing a classifier.

## Reproducing the site


With R 4.5 or later, Quarto CLI and the R packages pkgdown, quarto, knitr and rmarkdown installed, run these commands in a terminal.

~~~sh
git clone https://github.com/qiliuxi767-eng/finalproject.git
cd finalproject
R CMD INSTALL .
Rscript -e 'pkgdown::build_site(preview = FALSE)'
~~~

Open `docs/index.html`. The articles use saved aggregate tables and plots. Rebuilding them does not require downloading individual birth records.

To regenerate results, install the analysis packages in DESCRIPTION, including [nchsNatality](https://github.com/vjcitn/nchsNatality). In [the scripts](https://github.com/qiliuxi767-eng/finalproject/tree/main/inst/scripts), set NATALITY_DIR to the folder containing the extracted US file and the natality_2025_parquet directory. The default is two levels above the repository root. Run scripts 01–09 followed by 14 for births and 10, 11, 12, 12b and 13 for NHANES from the repository root. Reinstall and rebuild after updating results. Keep individual records outside the repository.
