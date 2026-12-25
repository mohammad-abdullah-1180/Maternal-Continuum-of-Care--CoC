clear all
set more off
set maxvar 30000

*-------------------------------------------------------
* 1. Load original BDHS 2022 Birth Recode dataset
*-------------------------------------------------------
use "C:/Users/hp/OneDrive/Desktop/coc-1/DATA/BDBR81FL.DTA", clear
*-------------------------------------------------------
* retain variable
*-------------------------------------------------------
keep v001 v002 v003 ///
     v005 v021 v022 ///
     bidx b19 bord ///
     m62 m63 m64 m66 m67 m68 ///
     m70 m71 m72 m73 m74 m75 m76 ///
     m14 m3a m3b m3c ///
     v012 v106 v190 v130 v714 v701 ///
     v212 v218 ///
     v157 v158 v159 ///
     v743a v743b v743d ///
     v024 v025
	 
describe
count
*-------------------------------------------------------
* select recent-birth observation
*-------------------------------------------------------
/*
Eligible births: child's age less than 36 months
*/
keep if !missing(b19) & b19 < 36
count
display "Sample after recent-birth restriction"
* Check child age
tab b19
*-------------------------------------------------------
* SURVEY WEIGHT
*-------------------------------------------------------
gen double wt = v005/1000000
label variable wt "Normalized DHS sampling weight"
summarize wt, detail
assert wt > 0 if !missing(wt)
*-------------------------------------------------------
* Missing
*-------------------------------------------------------
misstable summarize
/*
                                                               Obs<.
                                                +------------------------------
               |                                | Unique
      Variable |     Obs=.     Obs>.     Obs<.  | values        Min         Max
  -------------+--------------------------------+------------------------------
          v701 |     2,721               5,293  |      5          0           8
          v714 |     2,672               5,342  |      2          0           1
         v743a |     2,721               5,293  |      5          1           6
         v743b |     2,721               5,293  |      5          1           6
         v743d |     2,721               5,293  |      5          1           6
           m3a |     2,672               5,342  |      2          0           1
           m3b |     2,672               5,342  |      2          0           1
           m3c |     2,672               5,342  |      2          0           1
           m14 |     2,950               5,064  |     20          0          98
           m62 |     4,774               3,240  |      2          0           1
           m63 |     5,166               2,848  |     46        100         998
           m64 |     5,166               2,848  |     13         11          96
           m66 |     2,950        10     5,054  |      2          0           1
           m67 |     5,779               2,235  |     62        100         998
           m68 |     5,779               2,235  |     14         11          96
           m70 |     2,960               5,054  |      3          0           8
           m71 |     5,884               2,130  |     68        100         998
           m72 |     5,884               2,130  |     15         11          96
           m73 |     5,884               2,130  |     16         11          96
           m74 |     4,764        10     3,240  |      3          0           8
           m75 |     5,200               2,814  |     37        100         998
           m76 |     5,200               2,814  |     12         11          34
  -----------------------------------------------------------------------------


*/
*-------------------------------------------------------
* ANC make
*-------------------------------------------------------
tab m14, missing
replace m14 = . if m14 == 98
keep if m14 != .
*==here now 5063 observation retain.
generate byte anc4 = .
replace anc4 = 1 if m14 >= 4 & !missing(m14)
replace anc4 = 0 if m14 < 4 & !missing(m14)
label variable anc4 "At least four antenatal care visits"
label define anc4_lbl 0 "Fewer than four ANC visits" ///
                      1 "Four or more ANC visits"
label values anc4 anc4_lbl

tabulate anc4, missing
tabulate m14 anc4, missing
*-------------------------------------------------------
* SBC make
*-------------------------------------------------------
keep if m3a != .
keep if m3b != .
keep if m3c != .
* SBA:
*   1 = At least one of the listed skilled providers assisted delivery
*   0 = None of the listed providers assisted delivery
generate byte sba = 0
replace sba = 1 if m3a == 1 | m3b == 1 | m3c == 1
label variable sba "Skilled birth attendance"
label define sba_lbl 0 "No skilled birth attendance" ///
                     1 "Skilled birth attendance"
label values sba sba_lbl

tab sba, missing
*-------------------------------------------------------
* PNC48 make
*-------------------------------------------------------
codebook m62 m63 m64 m66 m67 m68
tab m63 if m62 == 1, missing
tab m67 if m66 == 1, missing

gen byte pnc_fac48 = .
* No check
replace pnc_fac48 = 0 if m62 == 0
* Qualifying check within 48 hours by qualified provider
replace pnc_fac48 = 1 if m62 == 1 & ///
    (inrange(m63, 100, 148) | inlist(m63, 201, 202)) & ///
    inlist(m64, 11, 12, 13, 14, 15)
* Check occurred after 48 hours
replace pnc_fac48 = 0 if m62 == 1 & ///
    (inrange(m63, 149, 199) | inrange(m63, 203, 399))
* Check by a non-qualified provider
replace pnc_fac48 = 0 if m62 == 1 & ///
    !missing(m64) & ///
    !inlist(m64, 11, 12, 13, 14, 15)

gen byte pnc_home48 = .
* No check
replace pnc_home48 = 0 if m66 == 0
* Qualifying check within 48 hours by qualified provider
replace pnc_home48 = 1 if m66 == 1 & ///
    (inrange(m67, 100, 148) | inlist(m67, 201, 202)) & ///
    inlist(m68, 11, 12, 13, 14, 15)
* Check occurred after 48 hours
replace pnc_home48 = 0 if m66 == 1 & ///
    (inrange(m67, 149, 199) | inrange(m67, 203, 399))
* Check by a non-qualified provider
replace pnc_home48 = 0 if m66 == 1 & ///
    !missing(m68) & ///
    !inlist(m68, 11, 12, 13, 14, 15)

gen byte pnc48 = .
* At least one qualifying pathway
replace pnc48 = 1 if pnc_fac48 == 1 | pnc_home48 == 1
* Both pathways confirm no qualifying PNC
replace pnc48 = 0 if pnc_fac48 == 0 & pnc_home48 == 0

label define yesno 0 "No" 1 "Yes", replace
label values pnc_fac48 yesno
label values pnc_home48 yesno
label values pnc48 yesno
label variable pnc_fac48  "Facility maternal PNC within 48 hours"
label variable pnc_home48 "Home-based maternal PNC within 48 hours"
label variable pnc48      "Maternal PNC within 48 hours"

tab pnc_fac48, missing
tab pnc_home48, missing
tab pnc48, missing

misstable summarize pnc_fac48 pnc_home48 pnc48
*-------------------------------------------------------
* Construct the maternal Continuum of Care (CoC) stages
*-------------------------------------------------------
/*
0	ANC4 = 0	Dropout before completing ANC4
1	ANC4 = 1, SBA = 0	Completed ANC4, but no skilled birth attendance
2	ANC4 = 1, SBA = 1, PNC48 = 0	Received ANC4 and SBA, but no timely PNC
3	ANC4 = 1, SBA = 1, PNC48 = 1	Complete continuum of care
*/
* Construct CoC stages
generate byte coc_stage = .

* Stage 0: Did not complete ANC4
replace coc_stage = 0 if anc4 == 0

* Stage 1: ANC4 completed, but no SBA
replace coc_stage = 1 if anc4 == 1 & sba == 0

* Stage 2: ANC4 and SBA completed, but no PNC48
replace coc_stage = 2 if anc4 == 1 & sba == 1 & pnc48 == 0

* Stage 3: Complete CoC
replace coc_stage = 3 if anc4 == 1 & sba == 1 & pnc48 == 1

* Labels
label variable coc_stage "Maternal Continuum of Care stage"

label define coc_lbl ///
    0 "ANC4 dropout" ///
    1 "Dropout before SBA" ///
    2 "Dropout before PNC48" ///
    3 "Complete CoC"

label values coc_stage coc_lbl
*-------------------------------------------------------
* missing handel
*-------------------------------------------------------
* Examine stage distribution
tabulate coc_stage, missing

* Check indicator combinations
tabulate anc4 coc_stage, missing
tabulate sba coc_stage, missing
tabulate pnc48 coc_stage, missing
keep if !missing(coc_stage)

misstable summarize
keep if !missing(v701)

************************************************************
* WOMEN'S AUTONOMY SCORE
************************************************************

* Decision-making indicators:
* 1 = respondent participates alone or jointly
* 0 = respondent does not participate

gen byte dec_health = .
replace dec_health = 1 if inlist(v743a, 1, 2)
replace dec_health = 0 if inlist(v743a, 4, 5, 6)

gen byte dec_purchase = .
replace dec_purchase = 1 if inlist(v743b, 1, 2)
replace dec_purchase = 0 if inlist(v743b, 4, 5, 6)

gen byte dec_visit = .
replace dec_visit = 1 if inlist(v743d, 1, 2)
replace dec_visit = 0 if inlist(v743d, 4, 5, 6)

egen autonomy = rowtotal(dec_health dec_purchase dec_visit)
replace autonomy = . if missing(dec_health, dec_purchase, dec_visit)

gen byte auto_cat = .
replace auto_cat = 1 if inrange(autonomy, 0, 1)
replace auto_cat = 2 if autonomy == 2
replace auto_cat = 3 if autonomy == 3

label define auto_lbl 1 "Low" 2 "Medium" 3 "High"
label values auto_cat auto_lbl

tab auto_cat


*******************************************************************************
* MEDIA EXPOSURE
*******************************************************************************

gen byte news = (v157 > 0) if !missing(v157)
gen byte radio = (v158 > 0) if !missing(v158)
gen byte tv = (v159 > 0) if !missing(v159)

egen media_score = rowtotal(news radio tv)
replace media_score = . if missing(news, radio, tv)

gen byte media_cat = .
replace media_cat = 0 if media_score == 0
replace media_cat = 1 if media_score == 1
replace media_cat = 2 if inrange(media_score, 2, 3)

label define media_lbl 0 "None" 1 "Low" 2 "High"
label values media_cat media_lbl

tab media_score
tab media_cat


*******************************************************************************
* COMMUNITY-LEVEL VARIABLES
*******************************************************************************

gen byte poor = (v190 <= 2) if !missing(v190)
gen byte secplus = (v106 >= 2) if !missing(v106)

bysort v001: egen comm_poverty = mean(poor)
bysort v001: egen comm_edu = mean(secplus)
bysort v001: egen comm_media = mean(media_score)

summarize comm_poverty comm_edu comm_media


*******************************************************************************
*  COMMUNITY-LEVEL CATEGORIES
*******************************************************************************

* Create cluster-level ranks without deleting observations
egen cluster_tag = tag(v001)

egen pov_rank = rank(comm_poverty) if cluster_tag == 1
egen edu_rank = rank(comm_edu) if cluster_tag == 1
egen media_rank = rank(comm_media) if cluster_tag == 1

count if cluster_tag == 1
local total_clusters = r(N)

gen byte comm_pov_cat = .
replace comm_pov_cat = 1 if cluster_tag == 1 & ///
    pov_rank <= `total_clusters'/3
replace comm_pov_cat = 2 if cluster_tag == 1 & ///
    pov_rank > `total_clusters'/3 & ///
    pov_rank <= 2*`total_clusters'/3
replace comm_pov_cat = 3 if cluster_tag == 1 & ///
    pov_rank > 2*`total_clusters'/3

gen byte comm_edu_cat = .
replace comm_edu_cat = 1 if cluster_tag == 1 & ///
    edu_rank <= `total_clusters'/3
replace comm_edu_cat = 2 if cluster_tag == 1 & ///
    edu_rank > `total_clusters'/3 & ///
    edu_rank <= 2*`total_clusters'/3
replace comm_edu_cat = 3 if cluster_tag == 1 & ///
    edu_rank > 2*`total_clusters'/3

gen byte comm_media_cat = .
replace comm_media_cat = 1 if cluster_tag == 1 & ///
    media_rank <= `total_clusters'/3
replace comm_media_cat = 2 if cluster_tag == 1 & ///
    media_rank > `total_clusters'/3 & ///
    media_rank <= 2*`total_clusters'/3
replace comm_media_cat = 3 if cluster_tag == 1 & ///
    media_rank > 2*`total_clusters'/3

* Give each cluster's category to all its observations
bysort v001: egen pov_category = max(comm_pov_cat)
bysort v001: egen edu_category = max(comm_edu_cat)
bysort v001: egen media_category = max(comm_media_cat)

drop comm_pov_cat comm_edu_cat comm_media_cat
rename pov_category comm_pov_cat
rename edu_category comm_edu_cat
rename media_category comm_media_cat

drop cluster_tag pov_rank edu_rank media_rank

tab comm_pov_cat
tab comm_edu_cat
tab comm_media_cat
*******************************************************************************
*DEMOGRAPHIC VARIABLES
*******************************************************************************

* Age at first birth
gen byte agefb_cat = .
replace agefb_cat = 1 if inrange(v212, 12, 17)
replace agefb_cat = 2 if inrange(v212, 18, 24)
replace agefb_cat = 3 if v212 >= 25 & v212 < 96

label define agefb_lbl 1 "Below 18" 2 "18-24" 3 "25 or older"
label values agefb_cat agefb_lbl


* Number of living children
gen byte child_cat = .
replace child_cat = 1 if inrange(v218, 0, 1)
replace child_cat = 2 if v218 == 2
replace child_cat = 3 if v218 >= 3 & v218 < 95

label define child_lbl 1 "0-1" 2 "2" 3 "3 or more"
label values child_cat child_lbl


* Birth order
gen byte bord_cat = .
replace bord_cat = 1 if bord == 1
replace bord_cat = 2 if bord == 2
replace bord_cat = 3 if bord >= 3 & bord < 95

label define bord_lbl 1 "First" 2 "Second" 3 "Third or higher"
label values bord_cat bord_lbl


* Mother's age
gen age = v012


* Religion
gen byte religion = .
replace religion = 1 if v130 == 1
replace religion = 2 if inlist(v130, 2, 3, 4)

label define religion_lbl 1 "Muslim" 2 "Other religions"
label values religion religion_lbl


* Age of child
gen byte child_age_cat = .
replace child_age_cat = 1 if inrange(b19, 0, 11)
replace child_age_cat = 2 if inrange(b19, 12, 23)
replace child_age_cat = 3 if inrange(b19, 24, 35)

label define childage_lbl 1 "0-11 months" 2 "12-23 months" 3 "24-35 months"
label values child_age_cat childage_lbl


* Check constructed variables
tab agefb_cat, missing
tab child_cat, missing
tab bord_cat, missing
tab religion, missing
tab child_age_cat, missing

save "C:/Users/hp/OneDrive/Desktop/coc-1/analytical.dta",replace
*-------------------------------------------------------
*Load original BDHS 2022 GPS dataset
*-------------------------------------------------------
clear all
set more off
use "C:/Users/hp/OneDrive/Desktop/coc-1/DATA/BDGE81FL.DTA", clear
* Keep required GPS variables
keep v001 LONGNUM LATNUM
* Check cluster identification
describe v001
count
duplicates report v001
isid v001
* Save cleaned GPS data temporarily
save "C:/Users/hp/OneDrive/Desktop/coc-1/gps_clean.dta",replace
*-------------------------------------------------------
* Merge recent births with GPS coordinates
*-------------------------------------------------------
clear all
set more off
use "C:/Users/hp/OneDrive/Desktop/coc-1/analytical.dta", clear
* Merge GPS coordinates
merge m:1 v001 using "C:/Users/hp/OneDrive/Desktop/coc-1/gps_clean.dta"

*check cluster cout
egen cluster_tag = tag(v001)
count if cluster_tag == 1
drop cluster_tag

tabulate _merge
* Examine unmatched observations before exclusion
list v001 if _merge != 3
* Retain successfully matched observations
keep if _merge == 3
drop _merge

assert !missing(LATNUM, LONGNUM)
summarize LATNUM LONGNUM
duplicates report v001

egen cluster_tag = tag(v001)
count if cluster_tag == 1
drop cluster_tag

************************************************************
* STEP 4: VALIDATE COC OUTCOME
************************************************************

assert inrange(coc_stage, 0, 3)

tabulate coc_stage, missing

tabulate anc4 coc_stage
tabulate sba coc_stage
tabulate pnc48 coc_stage

svyset v021 [pweight=wt], strata(v022)
svydescribe

save "C:/Users/hp/OneDrive/Desktop/coc-1/analytical_gps_merged.dta", replace


*=============================Descriptive statistical analysis===============================================
misstable summarize ///
    age v106 v190 v025 religion ///
    agefb_cat child_cat bord_cat child_age_cat ///
    auto_cat media_cat ///
    comm_poverty comm_edu comm_media ///
    comm_pov_cat comm_edu_cat comm_media_cat ///
    coc_stage anc4 sba pnc48
/*
*-----------------------------------------------------------
* TABLE 1:
* CHARACTERISTICS OF THE STUDY POPULATION AND COMMUNITY CONTEXT
*-----------------------------------------------------------
 */
* Continuous individual and community characteristics
svy: mean age comm_poverty comm_edu comm_media

* Categorical individual-level characteristics
local individual_vars ///
    v106 v190 v025 religion ///
    agefb_cat child_cat bord_cat child_age_cat ///
    auto_cat media_cat v714

foreach var of local individual_vars {
    * Unweighted frequency and percentage
    tabulate `var', missing
    * Survey-weighted percentage and 95% CI
    svy: tabulate `var', percent ci
}

* Categorical community-level characteristics
local community_vars ///
    comm_pov_cat comm_edu_cat comm_media_cat

foreach var of local community_vars {
    * Unweighted frequency and percentage
    tabulate `var', missing
    * Survey-weighted percentage and 95% CI
    svy: tabulate `var', percent ci
}
*-----------------------------------------------------------
* TABLE 2:
* MATERNAL CONTINUUM OF CARE STAGE-SPECIFIC DROPOUT
*-----------------------------------------------------------
tab coc_stage,missing
*======================cluster_spatial (Cluster-level spatial dataset preparation)=======================================================
generate byte stage0 = (coc_stage == 0)
generate byte stage1 = (coc_stage == 1)
generate byte stage2 = (coc_stage == 2)
generate byte stage3 = (coc_stage == 3)

label variable stage0 "ANC4 dropout"
label variable stage1 "Dropout before SBA"
label variable stage2 "Dropout before PNC48"
label variable stage3 "Complete CoC"

* Check that every woman belongs to one CoC stage
egen stage_sum = rowtotal(stage0 stage1 stage2 stage3)
assert stage_sum == 1
drop stage_sum

bysort v001: generate long cluster_n = _N

collapse (mean) stage0 stage1 stage2 stage3 ///
    comm_poverty comm_edu comm_media ///
    (first) cluster_n, ///
    by(v001 LATNUM LONGNUM) cw

* One observation per cluster
isid v001

* Number of clusters
count

* Check stage proportions
summarize stage0 stage1 stage2 stage3

* The four stage proportions should sum to one
egen cluster_stage_sum = rowtotal(stage0 stage1 stage2 stage3)

assert abs(cluster_stage_sum - 1) < 0.000001

drop cluster_stage_sum

* Check community indicators
summarize comm_poverty comm_edu comm_media

assert inrange(comm_poverty, 0, 1) if !missing(comm_poverty)
assert inrange(comm_edu, 0, 1) if !missing(comm_edu)
assert inrange(comm_media, 0, 3) if !missing(comm_media)

* Check cluster sample sizes
summarize cluster_n, detail

label variable v001 "DHS cluster ID"
label variable LATNUM "Cluster latitude"
label variable LONGNUM "Cluster longitude"
label variable cluster_n "Number of women in cluster"

label variable stage0 "Cluster proportion: ANC4 dropout"
label variable stage1 "Cluster proportion: dropout before SBA"
label variable stage2 "Cluster proportion: dropout before PNC48"
label variable stage3 "Cluster proportion: complete CoC"

label variable comm_poverty "Community poverty proportion"
label variable comm_edu "Community secondary education proportion"
label variable comm_media "Community mean media exposure score"

order v001 LATNUM LONGNUM cluster_n ///
    stage0 stage1 stage2 stage3 ///
    comm_poverty comm_edu comm_media

save "C:/Users/hp/OneDrive/Desktop/coc-1/cluster_spatial.dta", replace
describe
summarize
*===========================================================================================================================
use "C:/Users/hp/OneDrive/Desktop/coc-1/cluster_spatial.dta", clear



