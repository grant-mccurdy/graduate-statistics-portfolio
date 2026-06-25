.PHONY: all data reports validate clean

RSCRIPT ?= Rscript --vanilla

all: data reports validate

data:
	$(RSCRIPT) R/generate_public_data.R

reports: data
	$(RSCRIPT) R/nonlinear_signal_modeling.R
	$(RSCRIPT) R/clinical_risk_glm.R

validate:
	$(RSCRIPT) R/validate_public_safety.R

clean:
	rm -f data/public/nonlinear_signal_public.csv
	rm -f figures/*.png
	rm -f reports/*.csv reports/*.md

