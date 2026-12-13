{smcl}
{* *! version 2.0.2  13dec2026}{...}
{vieweralsosee "[D] import" "help import"}{...}
{vieweralsosee "[D] import excel" "help import excel"}{...}
{vieweralsosee "[D] import delimited" "help import delimited"}{...}
{vieweralsosee "[D] reshape" "help reshape"}{...}
{vieweralsosee "" "--"}{...}
{vieweralsosee "xtarimau" "help xtarimau"}{...}
{vieweralsosee "xtetsu" "help xtetsu"}{...}
{vieweralsosee "xtrevu" "help xtrevu"}{...}
{viewerjumpto "Syntax" "xtimportu##syntax"}{...}
{viewerjumpto "Description" "xtimportu##description"}{...}
{viewerjumpto "Methods" "xtimportu##methods"}{...}
{viewerjumpto "Remarks" "xtimportu##remarks"}{...}
{viewerjumpto "Examples" "xtimportu##examples"}{...}
{viewerjumpto "Stored results" "xtimportu##results"}{...}
{viewerjumpto "Warnings and troubleshooting" "xtimportu##warnings"}{...}
{viewerjumpto "Limitations" "xtimportu##limitations"}{...}
{viewerjumpto "What's new" "xtimportu##whatsnew"}{...}
{title:Title}

{phang}
{cmd:xtimportu} {hline 2} Import time series and panel data from
non-trivial spreadsheets and text files (Excel, delimited text, IMF World
Economic Outlook exports and other formats) as units, a time variable and
values

{title:Requirements}

{phang}
Stata 16 or later. No other packages are needed: the file is read with
{helpb import} (or {helpb use}), and the table is parsed in Mata.

{marker syntax}{...}
{title:Syntax}

{p 8 17 2}
{cmd:xtimportu} {it:subcommand} [{cmd:using}] {it:{help filename}}
[{cmd:,} {it:options}]

{pstd}
where {it:subcommand} is

{p2colset 9 26 28 2}{...}
{p2col:{cmdab:exc:el}}an Excel workbook (.xls or .xlsx); a text file with
an Excel extension, such as the .xls files of the IMF World Economic Outlook
(WEO) database, is read as delimited text{p_end}
{p2col:{cmdab:delim:ited}}delimited text (.csv, .tsv, .txt, ...){p_end}
{p2col:{cmd:use}}a Stata dataset; the variable names form the header{p_end}
{p2col:{it:other}}any other subcommand of {helpb import} that reads a file
({cmd:sas}, {cmd:spss}, {cmd:dbase}, ...); the variable names form the
header{p_end}
{p2colreset}{...}

{synoptset 32 tabbed}{...}
{synopthdr}
{synoptline}
{syntab:Reading the file}
{synopt :{it:import_options}}Options of {helpb import excel} or
        {helpb import delimited}, such as {opt sheet()}, {opt cellrange()},
        {opt encoding()} or {opt delimiters()}.{p_end}
{synopt :{opt pre:format(commands)}}Commands run on the grid of strings
        before it is parsed (variables {cmd:A}, {cmd:B}, ... of
        {cmd:import excel} or {cmd:v1}, {cmd:v2}, ... of
        {cmd:import delimited}).{p_end}
{synopt :{opt post:format(commands)}}Commands run on the result before it
        is exported or saved.{p_end}

{syntab:Layout}
{synopt :{opt panel:var(columns)}}Columns that identify the units (default:
        the shortest set of varying identifier columns, from the left, that
        identifies the rows).{p_end}
{synopt :{opt keep(columns)}}Other identifier columns kept as variables (one
        value per unit; default: the constant identifiers).{p_end}
{synopt :{opt ser:ies(column)}}A column whose values are the names of the
        series, e.g. the WEO Subject Code: each series becomes a
        variable.{p_end}
{synopt :{opt lab:els(columns)}}Columns whose values label the variables of
        {opt series()}, e.g. the Subject Descriptor and the Units.{p_end}
{synopt :{opt re:gex(regex)}}Keeps the rows whose identifiers match a
        regular expression.{p_end}
{synopt :{opt en:code(names)}}Replaces the identifiers matched by the
        alternatives of {opt regex()} with these names, in the same order,
        separated by {cmd:|}.{p_end}
{synopt :{opt time:var(column)}}The time column of a long table (default:
        found automatically).{p_end}
{synopt :{opt tfor:mat(mask)}}A {help datetime_translation:mask} for the
        periods, e.g. {cmd:YQ} or {cmd:DMY}, instead of the automatic
        recognition.{p_end}
{synopt :{opt tfreq:uency(f)}}The frequency: {cmd:Y}early, {cmd:H}alf-yearly,
        {cmd:Q}uarterly, {cmd:M}onthly, {cmd:W}eekly or {cmd:D}aily (default:
        the most frequent one).{p_end}
{synopt :{opt tstr:ing}}Stores the periods as strings ({cmd:2020},
        {cmd:2020-Q1}, {cmd:2020-M1}, ...), as version 1 did; the
        observations stay in time order.{p_end}

{syntab:Values}
{synopt :{opt g:enerate(name)}}The name of the value variable (default:
        {cmd:value}); with {opt series()} or several value columns, a
        prefix.{p_end}
{synopt :{opt float}}Stores the values as {cmd:float}.{p_end}
{synopt :{opt i:gnore("chars")}}Characters removed from the values.{p_end}
{synopt :{opt percent}}Divides the values by 100.{p_end}
{synopt :{opt dpcomma}}Reads the values with a decimal comma (also
        detected without it; see {it:Methods}).{p_end}
{synopt :{opt miss:ing(codes)}}Further codes of missing values (several
        codes are recognized by default; see {it:Methods}).{p_end}
{synopt :{opt noemp:ty}}Drops observations without any value.{p_end}
{synopt :{opt agg:regate(stat)}}Combines the repeated rows of a unit and
        period of a long table with {cmd:mean}, {cmd:sum}, {cmd:first},
        {cmd:last}, {cmd:min} or {cmd:max}, e.g. monthly data read with
        {cmd:tfrequency(Y)} (default: the first row is kept).{p_end}
{synopt :{opt to:string}}Keeps the values as strings.{p_end}

{syntab:Result}
{synopt :{opt clear}}Leaves the result in memory.{p_end}
{synopt :{opt export(export_command)}}Exports the result with
        {helpb export}, e.g.
        {cmd:export(delimited using f.csv, replace)}.{p_end}
{synopt :{opt sa:ving(filename[, replace])}}Saves the result as a Stata
        dataset.{p_end}
{synoptline}
{p2colreset}{...}
{p 4 6 2}
One or more of {opt clear}, {opt export()} and {opt saving()} is required.
Without {opt clear}, the data in memory are restored.{p_end}
{p 4 6 2}
{it:columns} are given by the names of the variables that {cmd:xtimportu}
creates from the header (lower case, without spaces, e.g.
{cmd:weosubjectcode}), by Excel letters ({cmd:A}, {cmd:B}, ...), or as
{cmd:v1}, {cmd:v2}, ... (the position in the file).{p_end}
{p 4 6 2}
The options {opt firstrow}, {opt varnames()}, {opt case()}, {opt force},
{opt replace}, {opt drop} and {opt tdestring} of version 1 are accepted and
ignored.{p_end}

{marker description}{...}
{title:Description}

{pstd}
{cmd:xtimportu} imports time series and panel data from tables that
{helpb import} alone does not turn into a panel: tables with titles, notes
and footers around the data, periods in the header ("wide" tables) or in a
column ("long" tables), headers of two rows (years over quarters or months),
merged cells, identifiers in several columns, several series in one table,
missing-value codes such as {cmd:n/a} or {cmd:--}, thousands separators and
decimal commas. Its first aim is the export files of the IMF World Economic
Outlook database, which are tab-delimited UTF-16 text with an .xls
extension.

{pstd}
The result has one observation per unit and period: the identifiers (a
single one is named {cmd:unit}), a time variable named {cmd:year},
{cmd:halfyear}, {cmd:quarter}, {cmd:month}, {cmd:week} or {cmd:date} with
the matching {cmd:%t} format, and one or more value variables. The data are
sorted by the units and the time variable, ready for {helpb xtset} (after
{helpb encode} of a string unit) or {helpb tsset}.

{pstd}
Version 2 is a complete redesign: the table is parsed in Mata, wide tables
need no transposition (the package {cmd:sxpose2} is no longer used), and the
periods are read from their labels rather than from their positions.

{marker methods}{...}
{title:Methods}

{pstd}
{bf:Reading.} The file is read as a grid of strings: {cmd:import excel} with
{opt allstring} or {cmd:import delimited} with {opt varnames(nonames)} and {opt
stringcols(_all)}. For delimited text, the encoding (UTF-8, UTF-16 with or
without a byte-order mark, Latin-1) and the delimiter (tab, semicolon, pipe or
comma) are detected unless {opt encoding()} or {opt delimiters()} is given;
quoted cells may contain line breaks ({opt bindquote(strict)}, or {opt
bindquote(loose)} if that fails). CR, LF and CR LF are kept as in the file.
A file with an Excel extension
that is not a workbook is read as delimited text, and an HTML or XML file (e.g.
an error page saved under the name of a data file) is rejected. Without {opt
sheet()}, if a cover or contents sheet gives r(459), the next sheet is tried.

{pstd}
{bf:Excel ranges.} The smallest rectangle enclosing cells with values sets
the limits. Formatting an empty cell does not extend them. Give the first
cell ({cmd:B2}), the last cell ({cmd::C3}) or both ({cmd:A1:C3}) in
{opt cellrange()}. Omitted endpoints use the limits of the rectangle.
Addresses and column letters are absolute. If only D5:F8 contains data,
{cmd::F8} starts at D5, {cmd:panelvar(D)} selects column D and {cmd:D5:G8}
gives r(198). The header is counted from the first selected row, including
blank rows within the selection. {opt preformat()} sees the selected grid.
An empty sheet gives r(2000) without a range. With an explicit address it
gives r(198), because no address lies inside a populated rectangle.

{pstd}
{bf:Periods.} A cell is a period if it reads as one of:

{phang2}{c -} a year: {cmd:2020}, {cmd:2020e}, {cmd:2020*}, a fiscal year
{cmd:2019/20} (the first year);{p_end}
{phang2}{c -} a half year: {cmd:2020H1}, {cmd:2020S2}, {cmd:H1 2020},
{cmd:1H 2020};{p_end}
{phang2}{c -} a quarter: {cmd:2020Q1}, {cmd:2020-Q1}, {cmd:Q1 2020},
{cmd:1Q2020}, {cmd:2020K1}, {cmd:2020T1}, {cmd:I 2020}, {cmd:2020 IV};{p_end}
{phang2}{c -} a month: {cmd:2020M01}, {cmd:2020-01}, {cmd:01/2020},
{cmd:Jan 2020}, {cmd:January 2020}, {cmd:Jan-20}, {cmd:2020 March};{p_end}
{phang2}{c -} a week: {cmd:2020W05}, {cmd:W5 2020};{p_end}
{phang2}{c -} a day: {cmd:2020-01-31}, {cmd:31/01/2020}, {cmd:1/31/2020},
{cmd:31.01.2020}, {cmd:31jan2020}, {cmd:January 31, 2020}, {cmd:21-Mar-76}
(as Excel shows {cmd:d-mmm-yy}; years 00-50 are 2000-2050).{p_end}

{pstd}
The order of day and month is taken from the cells that show it (a value
above 12); otherwise, day-month-year for dots (31.12.2020) and, for slashes
or dashes, the order that makes every date the first of a month, then
month-day-year. Days that are
all first (or all last) days of months become months, quarters, half years
or years, e.g. 1/1/1991, 1/1/1992, ... are years. With {opt tformat()}, the
cells are read with the mask instead; with {opt tfrequency()}, days are
converted to that frequency.

{pstd}
{bf:Layout.} Among the first 100 rows, the header is the row with the most
distinct periods, or a row of years with a row of sub-periods below it
({cmd:Q1}, {cmd:H1}, {cmd:M01}, {cmd:Jan}, {cmd:I}-{cmd:IV}), where a year
extends over the empty (merged) cells to its right. Among the first 500
rows, the time column is the column whose cells are mostly periods with the
most distinct ones. The table is wide if the header has at least two
periods and at least as many as the time column; otherwise it is long.
{opt timevar()} makes it long. There is no row limit for a named header.
Only rows with at least two nonempty cells are considered. The search
stops before the first such row containing a period in any column.
The last row with the requested name wins, using the leftmost match
in that row. A name found only in the data gives r(111). Use a column
letter or position if a title or a header itself contains a period.

{pstd}
{bf:Wide tables.} The columns of the chosen frequency are kept; columns of
other frequencies, such as annual totals next to quarters, are left out.
With {opt tfrequency(Q)} (or {cmd:H}, {cmd:M}) and a header of repeated or
merged years, the sub-periods are given by the position within each year.
The data rows are the rows below the header with at least one number (or
missing code) under the periods; titles, notes, footers and repeated headers
are left out. The other columns are identifiers; their names come from the
header (or the rows above it). A first column whose header joins several
identifiers and the time dimension, as in the Eurostat TSV files
({cmd:freq,unit,geo\TIME_PERIOD}), is split at the commas.

{pstd}
{bf:Long tables.} When {opt tfrequency()} requests years, half years,
quarters or months, a row reported at that frequency takes precedence
over daily rows for the same unit and period, regardless of row order.
Daily rows can still supply other units and periods. Only the remaining
rows count as duplicates or enter {opt aggregate()}. Days cannot be
converted to weeks.

{pstd}
The rows with a period of the chosen frequency are the data;
the header is the row above the first period of any frequency, or the row above
it that holds the name given in {opt timevar()}. Columns that are mostly numbers
become value variables; the other columns are identifiers, all of which are
kept. With {opt tfrequency()}, periods of a higher frequency (half years,
quarters or months, e.g. months for {cmd:Y}) become periods of that frequency,
and {opt aggregate()} combines them; weeks are not converted, since a week may
belong to two months or years. Columns of whole numbers that are constant within
each unit next to columns that vary, such as the decimals and the unit
multiplier of SDMX files, are kept as identifiers.

{pstd}
{bf:Units.} Without {opt panelvar()}, the units are given by the shortest
set of identifier columns that vary, from the left, that identifies the rows
(with {opt series()}, together with the series; in a long table, together
with the period); constant identifiers, such as the frequency or the unit of
an SDMX or Eurostat file, are kept as variables. A repeated row (a unit and
period, or a unit, series and period, seen before) is left out, and the
first one is kept; in a long table, {opt aggregate()} combines the repeated
rows instead. A wide table gives every unit all periods, with missing values
where there are none.

{pstd}
{bf:Values.} The default codes of missing values are an empty cell,
{cmd:.}, {cmd:n/a}, {cmd:na}, {cmd:n.a.}, {cmd:nan}, {cmd:null},
{cmd:none}, {cmd:-}, {cmd:--}, {cmd:---}, en and em dashes, {cmd:..},
{cmd:...}, {cmd:x}, {cmd::}, {cmd:ND} (no data) and the Excel errors
({cmd:#N/A}, {cmd:#VALUE!}, ...). Blanks (also non-breaking), apostrophes
and commas between groups of three digits are removed ({cmd:1,234.5},
{cmd:1 234.5}). Commas are decimal separators ({cmd:1,5}, {cmd:1.234,5})
under {opt dpcomma} or, with a note, when no number in the table has a
decimal point and either some number can only be read so ({cmd:1,5},
{cmd:0,123}) or the file is delimited by semicolons or pipes, where
{cmd:15,278} is 15.278. A Unicode minus is a minus,
{cmd:(12)} is -12, a trailing {cmd:%} is dropped, and a flag after the value
({cmd:12.3 p}, as in Eurostat tables) or a trailing {cmd:*} is ignored. Any
other text is a missing value; the number of such cells is reported.

{marker remarks}{...}
{title:Remarks}

{pstd}
{bf:IMF World Economic Outlook.} The WEO database
({browse "https://data.imf.org/en/datasets/IMF.RES:WEO"}) is exported as an
Excel workbook with a cover sheet and the sheets {it:Countries},
{it:Country Groups} and {it:Commodity Prices}, one row per series and one
column per year. The command

{p 8 8 2}
{cmd:. xtimportu excel WEOOct2026all.xlsx, clear}

{pstd}
skips the cover sheet, reads {it:Countries} and gives the variable
{cmd:unit} with the series codes (e.g. {cmd:CZE.NGDP_RPCH.A}) and one
variable {cmd:value}; with one variable per indicator,

{p 8 8 2}
{cmd:. xtimportu excel WEOOct2026all.xlsx, clear panelvar(countryid)}
{cmd:keep(country) series(indicatorid) labels(indicator)}

{pstd}
gives one observation per country and year, 1980-2031, and variables such
as {cmd:ngdp_rpch} and {cmd:lur} labeled with the indicator names; add
{cmd:sheet("Country Groups")} for the groups. Older exports, tab-delimited
text files with an {cmd:.xls} extension ({cmd:WEOOct2025all.xls}), have the
columns WEO Country Code, ISO, WEO Subject Code, Country, Subject
Descriptor, Units and so on, and are read by

{p 8 8 2}
{cmd:. xtimportu excel WEOOct2025all.xls, clear panelvar(iso) keep(country)}
{cmd:series(weosubjectcode) labels(subjectdescriptor units)}

{pstd}
The column "Estimates Start After" can be kept with
{cmd:keep(estimatesstartafter)}. Download files of a selection of countries
and subjects have the same layout.

{pstd}
{bf:Several sheets or files.} {cmd:xtimportu} reads one sheet of one file at
a time (the first sheet with periods unless {opt sheet()} is given). Loops
with {helpb append}, {helpb merge} or {helpb frames} combine them, e.g. with
{opt saving()} for each file.

{pstd}
{bf:Checking the result.} The summary line reports the layout, the header
row, the number of units and periods and the range of the periods; the
stored results add the number of non-numeric cells and of repeated rows. If
the header or the time column is not the intended one, {opt preformat()}
(e.g. {cmd:preformat(drop in 1/3)}), {opt cellrange()}, {opt timevar()},
{opt tformat()} or {opt tfrequency()} settle it.

{pstd}
{bf:Equivalents in other languages.} The same importer is available in R
({browse "https://github.com/econcz/rpanelimport":rpanelimport}), Python
({browse "https://github.com/econcz/pypanelimport":pypanelimport}), Julia
({browse "https://github.com/econcz/PanelImport.jl":PanelImport.jl}) and
MATLAB/GNU Octave
({browse "https://github.com/econcz/mpanelimport":mpanelimport}), each with
the function {cmd:panelimport()}. They read the same files into the same
units, periods, values and labels, e.g. for the second call of Example 5:

{p 8 8 2}
R: {cmd:panelimport("weo.xls", panel = "iso", keep = "country",}
{cmd:series = "weosubjectcode", labels = c("subjectdescriptor", "units"))}
{break}Python: {cmd:panelimport("weo.xls", panel="iso", keep="country",}
{cmd:series="weosubjectcode", labels=["subjectdescriptor", "units"])}
{break}Julia: {cmd:panelimport("weo.xls"; panel="iso", keep="country",}
{cmd:series="weosubjectcode", labels=["subjectdescriptor", "units"])}
{break}MATLAB/Octave: {cmd:panelimport('weo.xls', 'panel', 'iso', 'keep',}
{cmd:'country', 'series', 'weosubjectcode', 'labels',}
{cmd:{c -(}'subjectdescriptor', 'units'{c )-})}

{pstd}
Their READMEs contain similar examples with their output; a battery of 964
files and option sets (IMF, World Bank, Eurostat, OECD, ECB, FRED and other
sources, and generated tables) gives the same result in all five languages.

{marker examples}{...}
{title:Examples}

{pstd}
Run the examples in order in an empty working directory. They create or
replace files there. Example 1 uses {cmd:webuse} to download Grunfeld's
investment data. The other examples work offline. Run the {cmd:file}
commands in each example together so that the local file handle remains
defined.

        * Example 1: a wide Excel sheet, one column per year
        * sample (Grunfeld's investment data, 10 firms, 1935-1954)
        {cmd:. webuse grunfeld, clear}
        {cmd:. keep company year invest}
        {cmd:. reshape wide invest, i(company) j(year)}
        * the years become the labels of invest1935, ..., invest1954
        {cmd:. mata: v = st_varname(2..st_nvar()); for (j = 1; }{...}
{cmd:j <= cols(v); j++) st_varlabel(v[j], substr(v[j], 7, .))}
        {cmd:. export excel using grunfeld.xlsx, firstrow(varlabels) replace}

        * the sheet: company, 1935, 1936, ..., 1954
        {cmd:. xtimportu excel grunfeld.xlsx, clear generate(invest) float}
        {cmd:. xtset unit year}

        * Example 2: a semicolon-delimited file with a title, decimal commas,
        * a missing-value code and a note below the data
        {cmd:. tempname f}
        {cmd:. file open `f' using gdp.csv, write replace}
        {cmd:. file write `f' "Table 1. Real GDP growth, percent" _n _n}
        {cmd:. file write `f' "Country;2020Q1;2020Q2;2020Q3" _n}
        {cmd:. file write `f' "Austria;-2,4;-11,8;11,3" _n}
        {cmd:. file write `f' "Czechia;-3,1;-8,9;n/a" _n _n}
        {cmd:. file write `f' "Note: preliminary" _n}
        {cmd:. file close `f'}

        * quarters 2020q1-2020q3; Czechia's 2020q3 is missing
        {cmd:. xtimportu delimited gdp.csv, clear dpcomma}
        {cmd:. list}

        * Example 3: a header of two rows, years over quarters
        {cmd:. putexcel set quarters.xlsx, replace}
        {cmd:. putexcel A1 = "Region" B1 = 2020 F1 = 2021}
        {cmd:. putexcel B2 = "Q1" C2 = "Q2" D2 = "Q3" E2 = "Q4" F2 = "Q1" }{...}
{cmd:G2 = "Q2"}
        {cmd:. putexcel A3 = "North" B3 = 1 C3 = 2 D3 = 3 E3 = 4 F3 = 5 }{...}
{cmd:G3 = 6}
        {cmd:. putexcel A4 = "South" B4 = 7 C4 = 8 D4 = 9 E4 = 10 F4 = 11 }{...}
{cmd:G4 = 12}
        {cmd:. putexcel save}

        * 2020q1-2021q2 for North and South
        {cmd:. xtimportu excel quarters.xlsx, clear}
        {cmd:. list, sepby(unit)}

        * Example 4: a long table of daily data
        {cmd:. sysuse sp500, clear}
        {cmd:. export delimited date open close using sp500.csv, replace}

        * a single series: date (%td), open and close
        {cmd:. xtimportu delimited sp500.csv, clear}
        {cmd:. tsset date}

        * Example 5: the layout of the IMF World Economic Outlook database
        * (tab-delimited text with an .xls extension, as the WEO exports)
        {cmd:. tempname f}
        {cmd:. file open `f' using weo.xls, write replace}
        {cmd:. file write `f' "WEO Country Code" _tab "ISO" _tab }{...}
{cmd:"WEO Subject Code" _tab "Country" _tab "Subject Descriptor" _tab }{...}
{cmd:"Units" _tab "2020" _tab "2021" _tab "Estimates Start After" _n}
        {cmd:. file write `f' "935" _tab "CZE" _tab "NGDP_RPCH" _tab }{...}
{cmd:"Czech Republic" _tab "Gross domestic product, constant prices" _tab }{...}
{cmd:"Percent change" _tab "-5.5" _tab "3.5" _tab "2021" _n}
        {cmd:. file write `f' "935" _tab "CZE" _tab "LUR" _tab }{...}
{cmd:"Czech Republic" _tab "Unemployment rate" _tab }{...}
{cmd:"Percent of total labor force" _tab "2.6" _tab "2.8" _tab "2021" _n}
        {cmd:. file write `f' "936" _tab "SVK" _tab "NGDP_RPCH" _tab }{...}
{cmd:"Slovak Republic" _tab }{...}
{cmd:"Gross domestic product, constant prices" _tab }{...}
{cmd:"Percent change" _tab "-3.3" _tab "4.9" _tab "2021" _n}
        {cmd:. file write `f' "936" _tab "SVK" _tab "LUR" _tab }{...}
{cmd:"Slovak Republic" _tab "Unemployment rate" _tab }{...}
{cmd:"Percent of total labor force" _tab "6.7" _tab "n/a" _tab "2021" _n}
        {cmd:. file write `f' _n "International Monetary Fund, World }{...}
{cmd:Economic Outlook Database" _n}
        {cmd:. file close `f'}

        * one variable value; the units are weocountrycode, iso and
        * weosubjectcode
        {cmd:. xtimportu excel weo.xls, clear}

        * one variable per subject (lur, ngdp_rpch), labeled by the
        * descriptor and the units; the unit is the ISO code
        {cmd:. xtimportu excel weo.xls, clear panelvar(iso) keep(country) }{...}
{cmd:series(weosubjectcode) labels(subjectdescriptor units)}
        {cmd:. describe}
        {cmd:. encode unit, generate(id)}
        {cmd:. xtset id year}

        * Example 6: selecting and renaming units, and saving the result
        {cmd:. xtimportu excel weo.xls, regex("CZE|SVK") encode("Czechia|}{...}
{cmd:Slovakia") panelvar(iso) series(weosubjectcode) }{...}
{cmd:saving(weo.dta, replace)}
        {cmd:. return list}

{pstd}
{bf:Example 7. Reported totals and daily observations.} The file contains
daily sales for stores X and Y. Only X reports an annual total. Adding
every row would give 10 for X, twice its reported sales.

        {cmd:. tempname f}
        {cmd:. file open `f' using sales.csv, write replace}
        {cmd:. file write `f' "id,obs,sales" _n}
        {cmd:. file write `f' "X,2024-02-28,2" _n "X,2024-02-29,3" _n}
        {cmd:. file write `f' "X,2024,5" _n}
        {cmd:. file write `f' "Y,2024-02-28,4" _n "Y,2024-02-29,7" _n}
        {cmd:. file close `f'}
        {cmd:. xtimportu delimited sales.csv, clear timevar(obs) }{...}
{cmd:tfrequency(Y) aggregate(sum)}
        {cmd:. return list}
        {cmd:. isid unit year}
        {cmd:. assert _N == 2}
        {cmd:. assert sales == 5 if unit == "X"}
        {cmd:. assert sales == 11 if unit == "Y"}
        {cmd:. list, noobs}

{pstd}
The reported total replaces both daily rows for X. The daily rows for
Y become one annual observation. Only Y contributes to
{cmd:r(duplicates)}, which is 1. This choice is made for each unit and
period. For a stock instead of a flow, check the order of the rows and
consider {cmd:aggregate(last)}.

{pstd}
{bf:Example 8. An Excel range away from A1.} Here the table starts at
D5. The header is in row 1 of the selection. Formatting empty cells
outside D5:F8 does not extend the table.

        {cmd:. putexcel set stores.xlsx, replace}
        {cmd:. putexcel D5 = "Store" E5 = 2022 F5 = 2023}
        {cmd:. putexcel D6 = "Lyon" E6 = 11 F6 = 12}
        {cmd:. putexcel D8 = "Nice" E8 = 21 F8 = 22}
        {cmd:. putexcel save}
        {cmd:. xtimportu excel stores.xlsx, clear cellrange(:F8)}
        {cmd:. assert r(header) == 1 & r(N_g) == 2 & r(T) == 2}
        {cmd:. isid unit year}
        {cmd:. list, sepby(unit)}

{pstd}
The four observations are Lyon 2022 11, Lyon 2023 12, Nice 2022 21
and Nice 2023 22. The empty row between the stores adds no observations.
{cmd:cellrange(D5)} and {cmd:cellrange(D5:F8)} give the same result.
Column D remains D if a command in {cmd:preformat()} refers to it.

{pstd}
{bf:Example 9. Distinguishing an invalid range from an empty one.}
Use the workbook from Example 8. A1 is outside the populated rectangle;
row 7 is inside it but empty. Capture the expected errors and check
{cmd:_rc} immediately, before the next command changes it.

        {cmd:. capture xtimportu excel stores.xlsx, clear }{...}
{cmd:cellrange(A1:F8)}
        {cmd:. assert _rc == 198}
        {cmd:. capture xtimportu excel stores.xlsx, clear }{...}
{cmd:cellrange(D7:F7)}
        {cmd:. assert _rc == 2000}

{pstd}
{bf:Example 10. Reading compact dates.} Without a mask, the eight
digits in this time column are not interpreted as dates. A named
column with values but no recognized periods gives {cmd:r(459)}.

        {cmd:. tempname f}
        {cmd:. file open `f' using dates.csv, write replace}
        {cmd:. file write `f' "id,obs,sales" _n}
        {cmd:. file write `f' "X,20240228,2" _n "X,20240229,3" _n}
        {cmd:. file close `f'}
        {cmd:. capture xtimportu delimited dates.csv, clear timevar(obs)}
        {cmd:. assert _rc == 459}
        {cmd:. xtimportu delimited dates.csv, clear timevar(obs) }{...}
{cmd:tformat(YMD)}
        {cmd:. isid unit date}
        {cmd:. assert date[2] == td(29feb2024)}

{pstd}
{bf:Example 11. Check the key and the coverage.} Reuse the GDP file
from Example 2. A missing value is not a missing row. Save the returned
counts before running other commands that overwrite {cmd:r()}.

        {cmd:. xtimportu delimited gdp.csv, clear dpcomma}
        {cmd:. local cells = r(N_g) * r(T)}
        {cmd:. isid unit quarter}
        {cmd:. assert _N == `cells'}
        {cmd:. count if missing(value)}
        {cmd:. assert r(N) == 1}
        {cmd:. xtimportu delimited gdp.csv, clear dpcomma noempty}
        {cmd:. assert _N == 5}

{pstd}
The complete grid has six rows. {cmd:noempty} removes Czechia's last
quarter because it has no value. Do not treat the five remaining rows
as a balanced panel, or fill the gap with zero unless the source says
that a missing entry means zero.

{marker results}{...}
{title:Stored results}

{pstd}
{cmd:xtimportu} stores the following in {cmd:r()}:

{synoptset 23 tabbed}{...}
{p2col 5 23 26 2: Scalars}{p_end}
{synopt:{cmd:r(N)}}number of observations{p_end}
{synopt:{cmd:r(N_g)}}number of units{p_end}
{synopt:{cmd:r(T)}}number of periods{p_end}
{synopt:{cmd:r(header)}}header row in the selected grid (0 if absent);
empty lines in delimited text do not count{p_end}
{synopt:{cmd:r(nonnumeric)}}number of non-numeric cells set to
missing{p_end}
{synopt:{cmd:r(duplicates)}}repeated rows left out or combined{p_end}

{p2col 5 23 26 2: Macros}{p_end}
{synopt:{cmd:r(layout)}}{cmd:wide} or {cmd:long}{p_end}
{synopt:{cmd:r(freq)}}frequency: {cmd:yearly}, {cmd:half-yearly},
{cmd:quarterly}, {cmd:monthly}, {cmd:weekly} or {cmd:daily}{p_end}
{synopt:{cmd:r(first)}}first period{p_end}
{synopt:{cmd:r(last)}}last period{p_end}
{synopt:{cmd:r(panelvar)}}identifiers of the units{p_end}
{synopt:{cmd:r(timevar)}}time variable{p_end}
{synopt:{cmd:r(varlist)}}value variables{p_end}
{synopt:{cmd:r(keep)}}variables of {opt keep()} (and the other identifiers
of a long table){p_end}
{synopt:{cmd:r(encoding)}}detected encoding of delimited text{p_end}
{synopt:{cmd:r(delimiter)}}detected delimiter of delimited text{p_end}
{p2colreset}{...}

{marker warnings}{...}
{title:Warnings and troubleshooting}

{pstd}
{cmd:xtimportu} stops with an error message in the following cases:

{phang2}{c -} {it:no time periods found in the header or in a column}
(r(459)): the periods are not recognized; use {opt tformat()}, or
{opt preformat()} to bring them to a known form;{p_end}
{phang2}{c -} {it:no time periods found in the time column} (r(459)): no
cell of the column of {opt timevar()} is a period; use {opt tformat()},
e.g. {cmd:tformat(YMD)} for {cmd:20240229} or {cmd:1963/07/23};{p_end}
{phang2}{c -} {it:no ... periods in the header} (r(459)) or {it:in the time}
{it:column}: no period of the frequency of {opt tfrequency()};{p_end}
{phang2}{c -} {it:weekly periods cannot be converted to ... periods}
(r(459)): weeks are not aggregated to months, quarters, half years or
years;{p_end}
{phang2}{c -} {it:more than 4 columns for 2020; use preformat() to drop}
{it:totals} (r(198)): a year repeated more often than the periods of
{opt tfrequency()}, e.g. quarters and an annual total under the same
year;{p_end}
{phang2}{c -} {it:cellrange(...) invalid} (r(198)): malformed or reversed
addresses, or an endpoint outside the populated rectangle;{p_end}
{phang2}{c -} {it:no data found} (r(2000)): the sheet is empty or a valid
selection contains no values, even if some cells have formatting;{p_end}
{phang2}{c -} {it:no data rows below the header} (r(2000)): no numbers
under the periods;{p_end}
{phang2}{c -} {it:no rows match regex()} (r(2000));{p_end}
{phang2}{c -} {it:no value columns next to the time column} (r(459)): a
long table without numbers;{p_end}
{phang2}{c -} {it:... is an HTML or XML file, not a table} (r(610)): the
download returned a web page or an XML message (e.g. SDMX-ML) instead of a
table;{p_end}
{phang2}{c -} {it:panelvar(): column ... not found} (r(111)): see the names
of the columns under {it:Syntax};{p_end}
{phang2}{c -} {it:series() requires a wide table} (r(198)).{p_end}

{pstd}
Notes report the columns of other frequencies, repeated periods and rows
left out and the number of non-numeric cells, which may point to a missing
{opt dpcomma} or {opt missing()}.

{marker limitations}{...}
{title:Limitations}

{phang}{c -} {bf:One table per call.} Several tables stacked in one sheet
are read as one, with the header of the first; {opt cellrange()} or
{opt preformat()} selects one of them.{p_end}

{phang}{c -} {bf:Ambiguous labels.} A header such as {cmd:2000/01} is read
as a month (January 2000) unless the whole header is made of fiscal years;
a number between 1600 and 2299 in the header is a year.{p_end}

{phang}{c -} {bf:Times of day.} Clock times are not periods; dates with a
time keep the date.{p_end}

{phang}{c -} {bf:Labels.} Variable labels are cut at 80 characters, the
limit of Stata; the Python, R, Julia and MATLAB/Octave versions keep them
whole.{p_end}

{marker whatsnew}{...}
{title:What's new in version 2.0.2}

{pstd}
In long tables, {cmd:xtimportu} now identifies the header before selecting
rows by frequency. A year above a series of months no longer replaces the
header when {cmd:tfrequency(M)} is specified. The search for a named
{opt timevar()} continues past row 20 and uses the last matching header
before the data, even if the name moves to another column. An observation
cannot supply the column name.

{pstd}
A reported year, half year, quarter, or month takes precedence over daily
observations for the same unit and period. Days still contribute where no
such total is reported. A wide table with one selected period no longer
causes a Mata error.

{pstd}
Populated cells determine the Excel bounds. Formatting alone no longer
changes the header or extends the range. Column letters refer to the
original worksheet; header rows are counted from the selected grid.
Invalid ranges give r(198). An empty sheet, a blank selection within the
table, or a header without observations gives r(2000).

{pstd}
Quoted fields preserve CR, LF, and CR LF exactly. A missing file gives
r(601). A time column without recognizable periods (e.g. {cmd:20240229}
without {opt tformat()}) and unsupported conversions from weeks now give
clear r(459) messages.

{title:What's new in version 2.0.0}

{pstd}
Version 2.0.0 is a complete redesign in Mata:

{p 8 10 2}
- the file is read as a grid of strings, and the header, the time column,
the identifiers, the data rows and the values are found in it; wide tables
need no transposition, and {cmd:sxpose2} is no longer installed;{p_end}
{p 8 10 2}
- the IMF World Economic Outlook exports, both the current Excel
workbooks and the older UTF-16 text files with an .xls extension, and
delimited text in any common encoding and delimiter are read
directly;{p_end}
{p 8 10 2}
- periods are read from their labels at all frequencies (also weeks and
days), in many forms, from two-row headers and from Excel dates; the
frequency is found, and {opt tfrequency()} is optional;{p_end}
{p 8 10 2}
- long tables, several identifiers, {opt series()}, {opt labels()},
{opt keep()}, {opt missing()}, {opt noempty}, {opt aggregate()},
{opt postformat()} and the subcommands {cmd:use} and the other ones of
{helpb import} are new;{p_end}
{p 8 10 2}
- SDMX files (Eurostat, OECD, ECB) and Eurostat TSV files are read without
preparation: constant identifiers and attributes are kept as variables, and
joined identifiers are split;{p_end}
{p 8 10 2}
- the time variable is numeric with a {cmd:%t} format; {opt tstring} gives
the strings of version 1, in time order (version 1 sorted them as text, so
that {cmd:2020-M10} came before {cmd:2020-M2});{p_end}
{p 8 10 2}
- missing-value codes, thousands separators, negative values in parentheses
and flags are handled, decimal commas are detected, and the results are
stored in {cmd:r()};{p_end}
{p 8 10 2}
- column names drop leading digits ({cmd:1 AUD} gives {cmd:aud}), and the
original header is kept as the variable label.{p_end}

{title:Author}

{pstd}
{bf:Ilya Bolotov}
{break}Prague University of Economics and Business
{break}Prague, Czech Republic
{break}{browse "mailto:ilya.bolotov@vse.cz":ilya.bolotov@vse.cz}

{pstd}
Version 2.0.0 was prepared with the assistance of Claude (Anthropic), an AI
assistant.

{pstd}
    Thanks for citing this software and my works on the topic:

{p 8 8 2}
    Bolotov, I. (2020). XTIMPORTU: Stata module to import monthly, quarterly,
    half-yearly, or yearly time series and panel data as panelvar timevar
    valuevar from a supported file format to memory or a file. Available from
    {browse "https://ideas.repec.org/c/boc/bocode/s458880.html"}.
