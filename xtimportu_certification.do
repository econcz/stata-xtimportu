* CERTIFICATION FILE for xtimportu 2.0.5
* (the files are written to temporary files; no download is needed)
version 16.0
clear all
set more off
tempname fh
tempfile base
local weo  "`base'_weo.xls"
local gdp  "`base'_gdp.csv"
local qx   "`base'_q.xlsx"
local lng  "`base'_long.csv"
local pos  "`base'_pos.csv"
local val  "`base'_val.csv"
local dta  "`base'_res.dta"
local sdm  "`base'_sdmx.csv"
local est  "`base'_es.tsv"
local cnb  "`base'_cnb.txt"
local enc  "`base'_enc.csv"
local fix  "`base'_fix.csv"

* weo: the layout of the IMF World Economic Outlook exports (tab-delimited
* text with an .xls extension, a footer below the data)
file open `fh' using "`weo'", write replace
file write `fh' "WEO Country Code" _tab "ISO" _tab "WEO Subject Code" _tab	///
	"Country" _tab "Subject Descriptor" _tab "Units" _tab "2020" _tab	///
	"2021" _tab "Estimates Start After" _n
file write `fh' "935" _tab "CZE" _tab "NGDP_RPCH" _tab "Czech Republic"	///
	_tab "Gross domestic product" _tab "Percent change" _tab "-5.5" _tab	///
	"3.5" _tab "2021" _n
file write `fh' "935" _tab "CZE" _tab "LUR" _tab "Czech Republic" _tab	///
	"Unemployment rate" _tab "Percent" _tab "2.6" _tab "2.8" _tab "2021" _n
file write `fh' "936" _tab "SVK" _tab "NGDP_RPCH" _tab "Slovak Republic"	///
	_tab "Gross domestic product" _tab "Percent change" _tab "-3.3" _tab	///
	"4.9" _tab "2021" _n
file write `fh' "936" _tab "SVK" _tab "LUR" _tab "Slovak Republic" _tab	///
	"Unemployment rate" _tab "Percent" _tab "6.7" _tab "n/a" _tab "2021" _n
file write `fh' _n "International Monetary Fund, World Economic Outlook" _n
file close `fh'
quietly xtimportu excel "`weo'", clear
assert r(N) == 8 & r(N_g) == 4 & r(T) == 2 & r(header) == 1
assert "`r(layout)'" == "wide" & "`r(freq)'" == "yearly"
assert "`r(panelvar)'" == "weocountrycode iso weosubjectcode"
assert "`r(delimiter)'" == "tab"
assert value == -5.5 if iso == "CZE" & weosubjectcode == "NGDP_RPCH" &	///
	year == 2020
assert mi(value) if iso == "SVK" & weosubjectcode == "LUR" & year == 2021
quietly xtimportu excel "`weo'", clear panelvar(iso) keep(country)			///
	series(weosubjectcode) labels(subjectdescriptor units)
assert r(N) == 4 & r(N_g) == 2 & "`r(varlist)'" == "lur ngdp_rpch"
assert "`r(panelvar)'" == "unit" & "`r(keep)'" == "country"
assert "`: variable label ngdp_rpch'" == "Gross domestic product; Percent change"
assert ngdp_rpch == 4.9 & lur >= . if unit == "SVK" & year == 2021
assert country == "Czech Republic" if unit == "CZE"
quietly xtimportu excel "`weo'", clear panelvar(B) series(C) regex("CZE")	///
	encode("Czechia")
assert r(N_g) == 1 & unit[1] == "Czechia" & lur[2] == 2.8

* delimited: a title, a semicolon, decimal commas, a code and a note
file open `fh' using "`gdp'", write replace
file write `fh' "Table 1. Real GDP growth, percent" _n _n
file write `fh' "Country;2020Q1;2020Q2;2020Q3" _n
file write `fh' "Austria;-2,4;-11,8;11,3" _n "Czechia;-3,1;-8,9;n/a" _n _n
file write `fh' "Note: preliminary" _n
file close `fh'
quietly xtimportu delimited "`gdp'", clear dpcomma
assert r(N) == 6 & r(header) == 2 & "`r(delimiter)'" == ";"
assert "`r(timevar)'" == "quarter" & "`r(first)'" == "2020q1"
assert value == -11.8 if unit == "Austria" & quarter == tq(2020q2)
assert mi(value) if unit == "Czechia" & quarter == tq(2020q3)
assert "`: format quarter'" == "%tq"

* excel: a header of two rows, years over quarters (merged cells)
quietly {
	putexcel set "`qx'", replace
	putexcel A1 = "Region" B1 = 2020 F1 = 2021
	putexcel B2 = "Q1" C2 = "Q2" D2 = "Q3" E2 = "Q4" F2 = "Q1" G2 = "Q2"
	putexcel A3 = "North" B3 = 1 C3 = 2 D3 = 3 E3 = 4 F3 = 5 G3 = 6
	putexcel A4 = "South" B4 = 7 C4 = 8 D4 = 9 E4 = 10 F4 = 11 G4 = 12
	putexcel save
}
quietly xtimportu excel "`qx'", clear
assert r(N) == 12 & r(T) == 6 & "`r(last)'" == "2021q2"
assert value == 10 if unit == "South" & quarter == tq(2020q4)
quietly xtimportu excel "`qx'", clear tstring
assert quarter[5] == "2021-Q1"

* long: first days of years become years; several value columns
file open `fh' using "`lng'", write replace
file write `fh' "iso,date,gdp,cpi" _n "CZE,1/1/2019,1.5,2" _n		///
	"CZE,1/1/2020,1.6,2.1" _n "SVK,1/1/2019,3,4" _n "SVK,1/1/2020,3.1,4.2" _n
file close `fh'
quietly xtimportu delimited "`lng'", clear
assert r(N) == 4 & "`r(layout)'" == "long" & "`r(freq)'" == "yearly"
assert "`r(varlist)'" == "gdp cpi" & cpi[4] == 4.2 & year[4] == 2020
quietly xtimportu delimited "`lng'", clear timevar(date) tformat(MDY)
assert "`r(freq)'" == "daily" & date[1] == mdy(1, 1, 2019)

* positions: quarters under repeated years with tfrequency()
file open `fh' using "`pos'", write replace
file write `fh' "Region,2020,2020,2020,2020,2021" _n "North,1,2,3,4,5" _n
file close `fh'
quietly xtimportu delimited "`pos'", clear tfrequency(Q)
assert r(T) == 5 & value == 5 if quarter == tq(2021q1)

* values: thousands, parentheses, flags, codes and missing()
file open `fh' using "`val'", write replace
file write `fh' "unit,2019,2020,2021,2022,2023" _n
file write `fh' `"A,"1,234.5",(12),7.5 p,--,NA"' _n "B,1,2,3,4,z" _n
file close `fh'
quietly xtimportu delimited "`val'", clear missing(z) noempty
assert value == 1234.5 if unit == "A" & year == 2019
assert value == -12 if unit == "A" & year == 2020
assert value == 7.5 if unit == "A" & year == 2021
assert r(N) == 7 & r(nonnumeric) == 0
quietly xtimportu delimited "`val'", clear tostring
assert value == "(12)" if unit == "A" & year == 2020

* sdmx: constant identifiers and attributes kept, aggregate() of months
file open `fh' using "`sdm'", write replace
file write `fh' "FREQ,GEO,TIME_PERIOD,OBS_VALUE,DECIMALS" _n
foreach g in CZ SK {
	forvalues m = 1/24 {
		local t = string(2019 + ceil(`m' / 12)) + "-" +				///
			string(mod(`m' - 1, 12) + 1, "%02.0f")
		file write `fh' "M,`g',`t',`m',`=1 + ("`g'" == "SK")'" _n
	}
}
file close `fh'
quietly xtimportu delimited "`sdm'", clear
assert "`r(panelvar)'" == "unit" & "`r(varlist)'" == "obs_value"
assert "`r(keep)'" == "freq decimals" & r(N) == 48
quietly xtimportu delimited "`sdm'", clear tfrequency(Y) aggregate(mean)
assert r(N) == 4 & r(duplicates) == 44
assert obs_value == 18.5 if unit == "SK" & year == 2021

* eurostat: a TSV file whose first column joins the identifiers
file open `fh' using "`est'", write replace
file write `fh' "freq,unit,geo\TIME_PERIOD" _tab "2020 " _tab "2021 " _n
file write `fh' "A,MIO_EUR,CZ" _tab "215.8 " _tab ": " _n
file write `fh' "A,MIO_EUR,SK" _tab "93.4 p" _tab "100.3 " _n
file close `fh'
quietly xtimportu delimited "`est'", clear
assert "`r(keep)'" == "freq unit_2" & r(N) == 4 & r(nonnumeric) == 0
assert value == 93.4 if unit == "SK" & year == 2020
assert missing(value) if unit == "CZ" & year == 2021

* detection: pipes and decimal commas (15,278 is 15.278), daily dates,
* names from the header (1 AUD), and UTF-8 with a no-break space, a Unicode
* minus and an en dash
file open `fh' using "`cnb'", write replace
file write `fh' "Datum|1 AUD|100 HUF" _n "02.01.2024|15,278|6,460" _n
file write `fh' "03.01.2024|15,201|6,480" _n
file close `fh'
quietly xtimportu delimited "`cnb'", clear
assert "`r(delimiter)'" == "|" & "`r(freq)'" == "daily" & r(N) == 2
assert reldif(aud[1], 15.278) < 1e-12 & reldif(huf[2], 6.48) < 1e-12
assert `"`: variable label aud'"' == "1 AUD" & date[1] == td(02jan2024)
file open `fh' using "`enc'", write replace
file write `fh' "id,2019,2020" _n
file write `fh' `"A,"1"' "`=uchar(160)'" `"234.5",`=uchar(8211)'"' _n
file write `fh' "B,`=uchar(8722)'2,(3)" _n
file close `fh'
quietly xtimportu delimited "`enc'", clear
assert "`r(encoding)'" == "utf-8" & r(nonnumeric) == 0
assert value == 1234.5 if unit == "A" & year == 2019
assert missing(value) if unit == "A" & year == 2020
assert value == -2 if unit == "B" & year == 2019
assert value == -3 if unit == "B" & year == 2020

* months as strings stay in time order; days shown as d-mmm-yy (Excel)
tempfile mon dmy
file open `fh' using "`mon'", write replace
file write `fh' "id,Jan 2020,Feb 2020,Mar 2020,Apr 2020,May 2020,Jun 2020,"	///
	"Jul 2020,Aug 2020,Sep 2020,Oct 2020,Nov 2020,Dec 2020" _n		///
	"A,1,2,3,4,5,6,7,8,9,10,11,12" _n
file close `fh'
quietly xtimportu delimited "`mon'", clear tstring
assert "`r(timevar)'" == "month" & r(T) == 12
assert month[10] == "2020-M10" & value[10] == 10 & value[2] == 2
file open `fh' using "`dmy'", write replace
file write `fh' "id,21-Mar-76,22-Mar-76,1-Apr-76" _n "A,1,2,3" _n
file close `fh'
quietly xtimportu delimited "`dmy'", clear
assert r(T) == 3 & "`r(freq)'" == "daily" & date[3] == mdy(4, 1, 1976)

* output: saving() and the subcommand use; the data in memory are kept
sysuse auto, clear
quietly xtimportu delimited "`gdp'", dpcomma saving("`dta'", replace)
assert _N == 74
quietly xtimportu use "`dta'", clear
assert r(N) == 6 & "`r(layout)'" == "long" & "`r(freq)'" == "quarterly"

* 2.0.2: one period of tfrequency(), no periods, header before the
* selection by frequency, weeks, line breaks within cells
file open `fh' using "`fix'", write replace
file write `fh' "id,2021Q1,2021Q2,2021" _n "E,1,2,3" _n "W,4,5,9" _n
file close `fh'
quietly xtimportu delimited "`fix'", clear tfrequency(Y)
assert _N == 2 & year[1] == 2021 & value[1] == 3 & value[2] == 9
file open `fh' using "`fix'", write replace
file write `fh' "id,obs,price" _n "X,alpha,1" _n "X,omega,2" _n
file close `fh'
capture xtimportu delimited "`fix'", clear timevar(obs)
assert _rc == 459
file open `fh' using "`fix'", write replace
file write `fh' "maker,obs,price" _n "K,20240228,3.5" _n "K,1963/07/23,4.5" _n
file close `fh'
capture xtimportu delimited "`fix'", clear timevar(obs)
assert _rc == 459
quietly xtimportu delimited "`fix'", clear timevar(obs) tformat(YMD)
assert _N == 2 & date[1] == td(23jul1963) & price[2] == 3.5
file open `fh' using "`fix'", write replace
file write `fh' "id,obs,price" _n "X,2019,1" _n "X,2020M1,2" _n "X,2020M2,3" _n
file close `fh'
quietly xtimportu delimited "`fix'", clear panel(id) timevar(obs) tfrequency(M)
assert _N == 2 & month[1] == tm(2020m1) & price[2] == 3
assert "`r(panelvar)'" == "unit" & r(header) == 1
file open `fh' using "`fix'", write replace
file write `fh' "id,obs,v" _n "A,2022W1,2" _n "A,2022W3,3" _n "A,2023W1,1" _n
file close `fh'
capture xtimportu delimited "`fix'", clear timevar(obs) tfrequency(Y)
assert _rc == 459
foreach e in lf crlf {
	local nl = cond("`e'" == "crlf", char(13) + char(10), char(10))
	file open `fh' using "`fix'", write replace
	file write `fh' "region,2020,2021`nl'" `"""' "South`nl'East" `"""'	///
		",1,2`nl'North,3,4`nl'"
	file close `fh'
	quietly xtimportu delimited "`fix'", clear
	assert unit[3] == "South`nl'East" & value[3] == 1
}
file open `fh' using "`fix'", write replace
file write `fh' "region,2020,2021" _char(13) _n `"""' "South" _n "East" `"""'	///
	",1,2" _char(13) _n "North,3,4" _char(13) _n
file close `fh'
quietly xtimportu delimited "`fix'", clear
assert unit[3] == "South" + char(10) + "East" & value[3] == 1

* 2.0.3: daily fallback by unit and period, below a long preamble
file open `fh' using "`fix'", write replace
forvalues i = 1/20 {
	file write `fh' "note,," _n
}
file write `fh' "id,Obs.,price" _n "X,2024-02-28,2" _n "X,2024-02-29,3" _n
file write `fh' "X,2024,5" _n "X,2025-03-04,8" _n "Y,2024-02-28,4" _n
file write `fh' "Y,2024-02-29,7" _n
file close `fh'
local opts "clear panel(id) timevar(obs) tfrequency(Y)"
quietly xtimportu delimited "`fix'", `opts' aggregate(sum)
assert r(header) == 21 & r(duplicates) == 1 & _N == 3
assert price[1] == 5 & price[2] == 8 & price[3] == 11
quietly xtimportu delimited "`fix'", `opts'
assert price[1] == 5 & price[3] == 4
foreach range in A0 B2:A2 A1:Z99 {
	capture xtimportu excel "`qx'", clear cellrange(`range')
	assert _rc == 198
}
file open `fh' using "`fix'", write replace
file write `fh' "region,2020,2021" _n `"""' "a" _char(13) "b" _char(13) _n ///
	_n "c" _n "d" _char(13) _char(13) _n "e" `"""' ",1,2" _n
file close `fh'
capture xtimportu delimited "`fix'", clear timevar(region) series(region)
assert _rc == 198
quietly xtimportu delimited "`fix'", clear
assert unit == "a" + char(13) + "b" + char(13) + char(10) + char(10) + ///
	"c" + char(10) + "d" + char(13) + char(13) + char(10) + "e"
capture xtimportu excel "`base'_absent.xlsx", clear
assert _rc == 601

* 2.0.4: a value is not a column name, even far below the header
* Both a date-like note and a plain note follow the false match.
foreach n in 0 22 {
	foreach note in 2021 memo {
		file open `fh' using "`fix'", write replace
		file write `fh' "id,obs,price,note" _n
		forvalues i = 1/`n' {
			file write `fh' "X,2019,2,ok" _n
		}
		file write `fh' "X,2024,5,ghost" _n "X,2025,9,`note'" _n
		file close `fh'
		capture xtimportu delimited "`fix'", clear timevar(ghost)
		assert _rc == 111
	}
}
file open `fh' using "`fix'", write replace
* A year alone above the real header is a title, not an observation.
file write `fh' "obs,comment,stale" _n ",2023," _n
file write `fh' "id,Obs.,price" _n "X,2024,5" _n
file close `fh'
quietly xtimportu delimited "`fix'", clear timevar(obs) panel(id)
assert r(header) == 3 & _N == 1 & price == 5 & year == 2024

* Worksheet addresses are absolute; the header is relative to the import.
quietly {
	putexcel set "`qx'", replace
	putexcel C5 = "id" D5 = 2022 E5 = 2023
	putexcel C6 = "Lyon" D6 = 11 E6 = 12
	putexcel C8 = "Nice" D8 = 21 E8 = 22
	putexcel save
}
foreach range in :E8 C5 C5:E8 {
	quietly xtimportu excel "`qx'", clear cellrange(`range') panel(C)
	assert r(header) == 1 & _N == 4 & value[1] == 11 & value[4] == 22
}
capture xtimportu excel "`qx'", clear cellrange(B4:E8)
assert _rc == 198
capture xtimportu excel "`qx'", clear cellrange(C5:E5)
assert _rc == 2000

* 2.0.5: formatting alone must not extend the populated rectangle.
foreach ext in xls xlsx {
	local book "`base'_styled.`ext'"
	quietly {
		putexcel set "`book'", replace sheet(Cover)
		putexcel A1 = "Contents" B1 = "Notes"
		putexcel save
		putexcel set "`book'", modify sheet("The data")
		putexcel A1, bold
		putexcel D5 = "ID" E5 = 2022 F5 = 2023
		putexcel D6 = "Lyon" E6 = 311 F6 = 312
		putexcel F7, bold
		putexcel D8 = "Nice" E8 = 321 F8 = 322
		putexcel AN33, bold
		putexcel save
		putexcel set "`book'", modify sheet(Empty)
		putexcel J9, bold
		putexcel save
	}
	quietly xtimportu excel "`book'", clear
	assert r(header) == 1 & _N == 4 & value[1] == 311 & value[4] == 322
	foreach range in :F8 D5 D5:F8 {
		quietly xtimportu excel "`book'", clear sheet("The data") ///
			cellrange(`range') panel(D)
		assert r(header) == 1 & unit[1] == "Lyon" & unit[4] == "Nice"
	}
	foreach range in D4 C5 A1 :F9 D5:G8 D5:AN33 {
		capture xtimportu excel "`book'", clear sheet("The data") ///
			cellrange(`range')
		assert _rc == 198
	}
	capture xtimportu excel "`book'", clear sheet("The data") cellrange(D7:F7)
	assert _rc == 2000
	capture xtimportu excel "`book'", clear sheet(Empty)
	assert _rc == 2000
	* With no populated rectangle, an explicit address is out of bounds.
	capture xtimportu excel "`book'", clear sheet(Empty) cellrange(J9)
	assert _rc == 198
	capture xtimportu excel "`book'", clear sheet(Cover)
	assert _rc == 459
}

di as res _n "xtimportu: all certification checks passed"
