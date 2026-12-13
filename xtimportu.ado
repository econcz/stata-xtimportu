*! version 2.0.2  13dec2026  I I Bolotov
program define xtimportu, rclass
	version 16.0
	/*
		Imports time series and panel data from non-trivial spreadsheets and
		text files (Excel, delimited text, IMF WEO exports, Stata datasets and
		other formats read by import) as a panel of units, a time variable and
		one or more value variables. The file is read as a grid of strings;
		Mata finds the header with the time periods (or the time column of a
		long table), the identifiers, the data rows and the values, and builds
		the panel. Wide data need no transposition and no package from SSC.

		Author: Ilya Bolotov, MBA, Ph.D.
		Date: 13 December 2026
	*/
	// subcommand (abbreviations as in import)
	gettoken sub 0 : 0, parse(" ,")
	loc sub = strlower(`"`sub'"')
	loc n   = strlen(`"`sub'"')
	if `n' >= 3 & `"`sub'"' == substr("excel", 1, `n') loc sub "excel"
	else if `n' >= 5 & `"`sub'"' == substr("delimited", 1, `n')		///
		loc sub "delimited"
	else if `"`sub'"' == "" {
		di as err "subcommand required"
		exit 198
	}
	// syntax (using is optional, as in import)
	gettoken w : 0, parse(" ,")
	if `"`w'"' == "using" gettoken w 0 : 0, parse(" ,")
	syntax anything(name=file id="filename") [,							///
		FIRSTrow VARNames(string) case(string) force replace drop TDEstring	///
		PREformat(string asis) POSTformat(string asis)						///
		PANELvar(string) KEEP(string) SERies(string) LABels(string)			///
		REgex(string asis) ENcode(string asis)								///
		TIMEvar(string) TFORmat(string) TFREQuency(string) TSTRing			///
		Generate(string) float Ignore(string asis) percent dpcomma TOstring	///
		MISSing(string asis) NOEMPty AGGregate(string)						///
		clear export(string asis) SAving(string asis) *]
	if `"`clear'`export'`saving'"' == "" {
		di as err "must specify one or more of clear, export or saving options"
		exit 198
	}
	loc aggregate = strlower(strtrim(`"`aggregate'"'))
	if ! inlist(`"`aggregate'"', "", "mean", "sum", "first", "last", "min",	///
		"max") {
		di as err "aggregate() must be mean, sum, first, last, min or max"
		exit 198
	}
	if `"`aggregate'"' != "" & `"`tostring'"' != "" {
		di as err "option aggregate() may not be combined with tostring"
		exit 198
	}
	if `"`tostring'"' != "" & `"`float'`ignore'`percent'`dpcomma'"' != "" {
		di as err "options float, ignore(), percent and dpcomma may not be"	///
			" combined with tostring"
		exit 198
	}
	loc raw `"`file'"'
	gettoken file rest : file
	if `"`rest'"' != "" & inlist("`sub'", "excel", "delimited", "use") {
		di as err "only one file name allowed"
		exit 198
	}
	foreach o in regex encode ignore missing {
		mata: st_local("`o'", _xu_unquote(st_local("`o'")))
	}
	// read the file as a grid of strings
	if `"`clear'"' == "" preserve
	loc hdr 0
	loc enc
	loc dlm
	if inlist("`sub'", "excel", "delimited") {
		confirm file `"`file'"'
		mata: st_local("kind", _xu_kind(st_local("file")))
		if "`kind'" == "markup" {
			di as err `"`file' is an HTML or XML file, not a table"'
			exit 610
		}
	}
	if "`sub'" == "excel" {
		if "`kind'" == "text" {
			di as txt `"note: `file' is a text file; it is read as delimited"'
			loc sub "delimited"
		}
		else {
			// The stored range gives the origin, not the populated bounds.
			loc 0 `", `options'"'
			syntax [, SHeet(string) CELLRAnge(string) *]
			qui import excel using `"`file'"', describe
			loc nsh 0
			forv i = 1/`r(N_worksheet)' {
				if `"`sheet'"' != "" & `"`sheet'"' != `"`r(worksheet_`i')'"' continue
				loc ++nsh
				loc sh`nsh' `"`r(worksheet_`i')'"'
				loc rg`nsh' "`r(range_`i')'"
			}
			if !`nsh' {
				di as err `"worksheet `sheet' not found"'
				exit 601
			}
		}
	}
	if "`sub'" == "delimited" {
		loc lo = strlower(`"`options'"')
		if ! ustrregexm(`"`lo'"', "(^| )(encod|charset)") {
			mata: st_local("enc", _xu_enc(st_local("file")))
			loc encopt encoding("`enc'")
		}
		if ! ustrregexm(`"`lo'"', "(^| )delim") {
			mata: st_local("dlm", _xu_delim(st_local("file"), st_local("enc")))
			loc delopt = cond("`dlm'" == "tab", "delimiters(tab)",		///
				`"delimiters("`dlm'")"')
		}
		// quoted cells may contain line breaks (loose binding if it fails);
		// import delimited can read both CR LF and CR as CR. When a cell
		// contains CR, compare with a copy in which lone CR becomes LF.
		loc bq = cond(ustrregexm(`"`lo'"', "(^| )bind"), "", "bindquote(strict)")
		loc opts `"varnames(nonames) stringcols(_all) `encopt' `delopt' clear `options'"'
		cap qui import delimited using `"`file'"', `bq' `opts'
		if _rc {
			loc bq
			qui import delimited using `"`file'"', `opts'
		}
		mata: _xu_breaks()
	}
	else if "`sub'" == "use" {
		qui use `"`file'"', clear
		loc hdr 1
	}
	else if "`sub'" != "excel" {
		qui import `sub' `raw', clear `options'
		loc hdr 1
	}
	// find the header, the identifiers, the periods and the values
	loc _xu_hdr `hdr'
	tempvar _xu_tord
	loc _xu_dc
	loc i 1
	while 1 {
		if "`sub'" == "excel" {
			loc read `"import excel using `"`file'"', sheet(`"`sh`i''"')"'
			loc read `"`read' allstring clear `options'"'
			// A bounded request with values on all four edges proves its
			// own validity. Avoid importing the rest of a large sheet.
			loc tight 0
			loc addr "[A-Z]{1,3}0*[1-9][0-9]{0,6}"
			if ustrregexm(strupper(`"`cellrange'"'), "^`addr':`addr'$") {
				qui `read' cellrange(`cellrange')
				mata: st_local("tight", strofreal(_xu_bounds() ==		///
					(1, 1, st_nobs(), st_nvar())))
			}
			if !`tight' {
				qui `read'
				mata: _xu_window(st_local("rg`i'"), st_local("cellrange"))
			}
		}
		// preformat() sees the selected grid, with its original column names
		`preformat'
		if `i' >= 0`nsh' {
			mata: _xu_main()
			continue, break
		}
		cap mata: _xu_main()
		if _rc != 459 {
			if _rc mata: _xu_main()
			continue, break
		}
		loc ++i
		di as txt `"note: no time periods in sheet "`sh`=`i'-1''"; "'	///
			`"sheet "`sh`i''" is read"'
	}
	if "`_xu_dc'" != "" di as txt "note: commas were read as decimal "	///
		"separators (no cell has a decimal point)"
	if "`_xu_sort'" != "" sort `_xu_sort'
	cap drop `_xu_tord'
	`postformat'
	// export and save
	if `"`export'"' != "" export `export'
	if `"`saving'"' != "" save `saving'
	// stored results
	foreach s in N N_g T header nonnumeric duplicates {
		return scalar `s' = `_xu_`s''
	}
	foreach m in first last freq layout varlist timevar panelvar keep	///
		encoding delimiter {
		return local `m' `"`_xu_`m''"'
	}
end

version 16.0
mata:
/* ------------------------------------------------------------------------- */
/* file type, encoding and delimiter                                         */
/* ------------------------------------------------------------------------- */
string scalar _xu_unquote(string scalar s)
{
	string scalar t
	t = strtrim(s)
	if (usubstr(t, 1, 2) == char(96) + char(34) &
		usubstr(t, -2, 2) == char(34) + char(39))
		return(usubstr(t, 3, ustrlen(t) - 4))
	if (ustrlen(t) >= 2 & usubstr(t, 1, 1) == char(34) &
		usubstr(t, -1, 1) == char(34))
		return(usubstr(t, 2, ustrlen(t) - 2))
	return(t)
}

real rowvector _xu_bytes(string scalar f, real scalar n)
{
	real scalar fh
	string scalar b
	fh = fopen(f, "r")
	b  = fread(fh, n)
	fclose(fh)
	if (b == J(0, 0, "") | b == "") return(J(1, 0, .))
	return(ascii(b))
}

string scalar _xu_kind(string scalar f)
{
	real rowvector a
	real scalar i
	a = _xu_bytes(f, 512)
	if (cols(a) >= 4) {
		if (a[1..4] == (208, 207, 17, 224)) return("excel")	/* xls (OLE)  */
		if (a[1..4] == (80, 75, 3, 4))      return("excel")	/* xlsx (zip) */
	}
	/* HTML or XML, e.g. an error page saved under the name of a data file  */
	for (i = 1; i <= cols(a); i++) {
		if (anyof((0, 9, 10, 13, 32, 187, 191, 239, 254, 255), a[i])) continue
		return(a[i] == 60 ? "markup" : "text")
	}
	return("text")
}

string scalar _xu_enc(string scalar f)
{
	real rowvector a
	real scalar n, k, z1, z2
	string scalar b
	a = _xu_bytes(f, 8192)
	n = cols(a)
	if (n >= 2) {
		if (a[1..2] == (255, 254)) return("utf-16le")
		if (a[1..2] == (254, 255)) return("utf-16be")
	}
	if (n >= 3) if (a[1..3] == (239, 187, 191)) return("utf-8")
	if (n >= 4) {
		z1 = sum(a[range(2, n - mod(n, 2), 2)] :== 0)
		z2 = sum(a[range(1, n - 1, 2)] :== 0)
		if (z1 > n / 8 & z1 > 3 * z2) return("utf-16le")
		if (z2 > n / 8 & z2 > 3 * z1) return("utf-16be")
	}
	/* invalid UTF-8 means latin1; a character cut at the end of a sample  */
	/* of 8192 bytes is left out                                           */
	k = n
	if (n == 8192) {
		while (k > 1 & a[k] >= 128 & a[k] < 192 & n - k < 3) k--
		if (a[k] >= 192) k--
	}
	if (k) {
		b = char(a[1..k])
		if (ustrinvalidcnt(b)) return("latin1")
	}
	return("utf-8")
}

string scalar _xu_delim(string scalar f, string scalar enc)
{
	real rowvector a
	real colvector c
	real scalar i, j, k, best, bj
	string scalar b
	string colvector L
	string rowvector d
	a = _xu_bytes(f, 16384)
	if (!cols(a)) return(",")
	b = char(a)
	if (enc != "" & enc != "utf-8") b = ustrfrom(b, enc, 1)
	b = ustrregexra(b, char(34) + "[^" + char(34) + "]*" + char(34), "")
	b = usubinstr(b, char(13), "", .)
	L = tokens(b, char(10))'
	L = select(L, L :!= char(10))
	L = select(L, strtrim(L) :!= "")
	if (rows(L) > 50) L = L[1..50]
	if (!rows(L)) return(",")
	d = (char(9), ";", "|", ",")
	best = 0
	bj = 4
	/* the delimiter whose most common (nonzero) count per line is shared    */
	/* by the most lines; ties: tab, semicolon, pipe, comma                  */
	for (j = 1; j <= 4; j++) {
		c = J(rows(L), 1, 0)
		for (i = 1; i <= rows(L); i++) c[i] = cols(tokens(L[i], d[j])) > 1 ?
			sum(tokens(L[i], d[j]) :== d[j]) : 0
		c = select(c, c :> 0)
		if (!rows(c)) continue
		k = 0
		for (i = 1; i <= rows(c); i++) k = max((k, sum(c :== c[i])))
		if (k > best) {
			best = k
			bj = j
		}
	}
	return(bj == 1 ? "tab" : d[bj])
}

/* Recover CR LF without changing a lone CR. Only a file with CR in a cell
   needs a second read. Work in bytes so the original encoding is preserved. */
void _xu_breaks()
{
	real scalar j, i, k, fi, fo, n, p, other
	real rowvector a, pos, pairs
	real colvector ix
	string matrix G
	string scalar s, t, cr, lf, enc, tmp, tail, b
	cr = char(13)
	lf = char(10)
	for (j = 1; j <= st_nvar(); j++) {
		if (any(strpos(st_sdata(., j), cr))) break
	}
	if (j > st_nvar()) return
	G = st_sdata(., .)
	enc = _xu_enc(st_local("file"))
	other = enc == "utf-16be" ? -1 : 1
	if (substr(enc, 1, 6) == "utf-16") {
		cr = ustrto(cr, enc, 1)
	}
	tmp = st_tempfilename()
	fi = fopen(st_local("file"), "r")
	fo = fopen(tmp, "w")
	tail = ""
	n = strlen(cr)
	while ((b = fread(fi, 1048576)) != J(0, 0, "")) {
		b = tail + b
		p = strlen(b) - n
		tail = ascii(substr(b, p + 1, n)) == ascii(cr) ? cr : ""
		if (tail != "") b = substr(b, 1, p)
		/* Mark only lone CR. Keeping CR LF intact avoids joining a
		   preceding CR to its LF or losing a following blank line. */
		if (strlen(b)) {
			a = ascii(b), J(1, n, 0)
			pos = selectindex(a :== 13)
			if (n == 2 & cols(pos)) {
				pos = select(pos, mod(pos, 2) :== (other == 1))
				if (cols(pos)) pos = select(pos, a[pos :+ other] :== 0)
			}
			if (cols(pos)) {
				pairs = select(pos, a[pos :+ n] :== 10)
				if (n == 2 & cols(pairs))
					pairs = select(pairs, a[pairs :+ n :+ other] :== 0)
				a[pos] = J(1, cols(pos), 10)
				if (cols(pairs)) a[pairs] = J(1, cols(pairs), 13)
				b = char(a[1..strlen(b)])
			}
		}
		fwrite(fo, b)
	}
	if (tail != "") fwrite(fo, n == 1 ? lf : ustrto(lf, enc, 1))
	fclose(fi)
	fclose(fo)
	stata("quietly import delimited using " + char(34) + tmp + char(34) +
		", " + st_local("bq") + " " + st_local("opts"))
	cr = char(13)
	lf = char(10)
	for (j = 1; j <= cols(G); j++) {
		ix = selectindex(strpos(G[., j], cr))
		for (i = 1; i <= length(ix); i++) {
			s = G[ix[i], j]
			t = st_sdata(ix[i], j)
			for (k = strlen(s); k >= 1; k--) {
				if (substr(s, k, 1) == cr & substr(t, k, 1) == cr)
					s = substr(s, 1, k) + lf + substr(s, k + 1, .)
			}
			G[ix[i], j] = s
		}
	}
	for (j = 1; j <= cols(G); j++) {
		if (any(strpos(G[., j], cr))) {
			stata("quietly recast strL " + st_varname(j))
			st_sstore(., j, G[., j])
		}
	}
}

/* ------------------------------------------------------------------------- */
/* the grid                                                                  */
/* ------------------------------------------------------------------------- */
/* Convert a worksheet address to a position in the imported sheet. The
   variables still have their physical Excel letters. */
real rowvector _xu_address(string scalar cell, real scalar offset)
{
	if (!ustrregexm(cell, "^([A-Z]{1,3})0*([0-9]{1,7})$")) return((., .))
	return((strtoreal(ustrregexs(2)) - offset, _st_varindex(ustrregexs(1))))
}

/* A formatted blank can extend either edge of import excel's stored range.
   Scan one column at a time; the result is in grid coordinates. */
real rowvector _xu_bounds()
{
	real rowvector lo, hi
	real vector ix
	real scalar j
	lo = (., .)
	hi = (0, 0)
	for (j = 1; j <= st_nvar(); j++) {
		ix = selectindex(st_sdata(., j) :!= "")
		if (!length(ix)) continue
		if (lo[2] == .) lo[2] = j
		hi[2] = j
		if (ix[1] < lo[1]) lo[1] = ix[1]
		if (ix[length(ix)] > hi[1]) hi[1] = ix[length(ix)]
	}
	return((lo, hi))
}

/* Resolve omitted endpoints against the populated rectangle. Do not trim
   blank rows or columns within the requested rectangle. */
void _xu_window(string scalar stored, string scalar spec)
{
	real rowvector bounds, lo, hi, a, b
	real scalar p, offset
	string scalar s
	bounds = _xu_bounds()
	lo = bounds[1..2]
	hi = bounds[3..4]
	a = lo
	b = hi
	if (spec != "") {
		if (!ustrregexm(stored, "^[A-Z]+([0-9]+)")) {
			errprintf("cellrange(%s) invalid\n", spec)
			exit(198)
		}
		offset = strtoreal(ustrregexs(1)) - 1
		s = strupper(strtrim(spec))
		p = strpos(s, ":")
		if (!p) a = _xu_address(s, offset)
		else {
			if (p > 1) a = _xu_address(substr(s, 1, p - 1), offset)
			b = _xu_address(substr(s, p + 1, .), offset)
		}
		if (any(a :< lo) | any(a :> b) | any(b :> hi)) {
			errprintf("cellrange(%s) invalid\n", spec)
			exit(198)
		}
	}
	if (!hi[1]) {
		errprintf("no data found\n")
		exit(2000)
	}
	if (a[1] > 1 | b[1] < st_nobs())
		stata("quietly keep in " + strofreal(a[1]) + "/" + strofreal(b[1]))
	if (a[2] > 1 | b[2] < st_nvar())
		stata("quietly keep " + st_varname(a[2]) + "-" + st_varname(b[2]))
}

string matrix _xu_grid(real scalar hdr, string rowvector vn)
{
	real scalar i, j, k
	string matrix G
	string colvector s
	string scalar f
	k  = st_nvar()
	vn = J(1, k, "")
	G  = J(st_nobs(), k, "")
	for (j = 1; j <= k; j++) {
		vn[j] = st_varname(j)
		if (st_isstrvar(j)) G[., j] = st_sdata(., j)
		else {
			f = st_varformat(j)
			if (!ustrregexm(f, "^%-?t")) f = "%21.0g"
			s = strofreal(st_data(., j), f)
			for (i = 1; i <= rows(s); i++) if (strtrim(s[i]) == ".") s[i] = ""

			G[., j] = s
		}
	}
	if (hdr) G = vn \ G
	return(ustrtrim(G))
}

/* ------------------------------------------------------------------------- */
/* time periods                                                              */
/* ------------------------------------------------------------------------- */
real scalar _xu_mon(string scalar m)
{
	string rowvector M
	real scalar i
	M = ("january", "february", "march", "april", "may", "june", "july",
		"august", "september", "october", "november", "december")
	if (m == "sept") return(9)
	if (ustrlen(m) < 3) return(0)
	for (i = 1; i <= 12; i++) if (strpos(M[i], m) == 1) return(i)
	return(0)
}

real scalar _xu_roman(string scalar r)
{
	if (r == "i")   return(1)
	if (r == "ii")  return(2)
	if (r == "iii") return(3)
	if (r == "iv")  return(4)
	return(.)
}

real scalar _xu_mk(real scalar y, real scalar f, real scalar k)
{
	if (y >= . | k >= .) return(.)
	if (f == 1)  return(y)
	if (f == 2)  return(k >= 1 & k <= 2  ? yh(y, k) : .)
	if (f == 4)  return(k >= 1 & k <= 4  ? yq(y, k) : .)
	if (f == 12) return(k >= 1 & k <= 12 ? ym(y, k) : .)
	if (f == 52) return(k >= 1 & k <= 52 ? yw(y, k) : .)
	return(.)
}

real scalar _xu_freq(string scalar s)
{
	string scalar t
	t = ustrlower(usubstr(ustrtrim(s), 1, 1))
	if (t == "")              return(.)
	if (t == "y" | t == "a")  return(1)
	if (t == "h" | t == "s")  return(2)
	if (t == "q")             return(4)
	if (t == "m")             return(12)
	if (t == "w")             return(52)
	if (t == "d")             return(365)
	errprintf("tfrequency() must be Y, H, Q, M, W or D\n")
	exit(198)
}

string scalar _xu_fname(real scalar f)
{
	if (f == 1)  return("year")
	if (f == 2)  return("halfyear")
	if (f == 4)  return("quarter")
	if (f == 12) return("month")
	if (f == 52) return("week")
	return("date")
}

string scalar _xu_fadj(real scalar f)
{
	if (f == 1)  return("yearly")
	if (f == 2)  return("half-yearly")
	if (f == 4)  return("quarterly")
	if (f == 12) return("monthly")
	if (f == 52) return("weekly")
	return("daily")
}

string scalar _xu_tfmt(real scalar f)
{
	if (f == 1)  return("%ty")
	if (f == 2)  return("%th")
	if (f == 4)  return("%tq")
	if (f == 12) return("%tm")
	if (f == 52) return("%tw")
	return("%td")
}

real rowvector _xu_mask(string scalar s, string scalar mask)
{
	string scalar M
	real scalar t
	M = strupper(mask)
	if (strpos(M, "D"))      return(((t = date(s, mask)) < . ? (t, 365) : (., .)))
	if (strpos(M, "W"))      return(((t = weekly(s, mask)) < . ? (t, 52) : (., .)))
	if (strpos(M, "M"))      return(((t = monthly(s, mask)) < . ? (t, 12) : (., .)))
	if (strpos(M, "Q"))      return(((t = quarterly(s, mask)) < . ? (t, 4) : (., .)))
	if (strpos(M, "H"))      return(((t = halfyearly(s, mask)) < . ? (t, 2) : (., .)))
	return(((t = yearly(s, mask)) < . ? (t, 1) : (., .)))
}

/* day-month order of a set of cells: 1 DMY, 2 MDY                          */
real scalar _xu_dmy(string colvector s0)
{
	string colvector s
	real colvector a, b, m
	real scalar i, dot
	s = ustrtrim(s0)
	m = ustrregexm(s, "^\d{1,2}[/.-]\d{1,2}[/.-]\d{4}")
	if (!any(m)) return(2)
	s = select(s, m)
	a = b = J(rows(s), 1, .)
	dot = 0
	for (i = 1; i <= rows(s); i++) {
		if (ustrregexm(s[i], "^(\d{1,2})([/.-])(\d{1,2})")) {
			a[i] = strtoreal(ustrregexs(1))
			b[i] = strtoreal(ustrregexs(3))
			dot  = dot + (ustrregexs(2) == ".")
		}
	}
	if (any(a :> 12)) return(1)
	if (any(b :> 12)) return(2)
	/* dots mean day first (31.12.2020), as in Europe                       */
	if (dot) return(1)
	/* the order that makes every date the first of a month                 */
	if (all(a :== 1) & !all(b :== 1)) return(1)
	if (all(b :== 1) & !all(a :== 1)) return(2)
	return(2)
}

real rowvector _xu_per(string scalar s0, real scalar dmy, string scalar mask)
{
	string scalar s, Y, sp
	real scalar y, k, m, d, a, b
	if (mask != "") return(_xu_mask(ustrtrim(s0), mask))
	s = ustrlower(ustrtrim(s0))
	if (s == "") return((., .))
	s  = ustrregexra(s, "\s+", " ")
	s  = ustrregexra(s, "\s*(\*+|\([^)]*\)|\[[^\]]*\])$", "")
	Y  = "(1[6-9]\d\d|2[0-2]\d\d)"
	sp = "\s?[-/._]?\s?"
	/* years, possibly marked as estimates or forecasts: 2020, 2020e        */
	if (ustrregexm(s, "^" + Y + "(\.0+)?(\s?[epf])?$"))
		return((strtoreal(ustrregexs(1)), 1))
	/* fiscal years 2013/14 and months 2020-01, 2020/1                       */
	if (ustrregexm(s, "^" + Y + "\s?[/-]\s?(\d{1,2})$")) {
		y = strtoreal(ustrregexs(1))
		k = strtoreal(ustrregexs(2))
		if ((k > 12 | k == 0) & k == mod(y + 1, 100)) return((y, 1))
		if (k >= 1 & k <= 12) return((ym(y, k), 12))
		return((., .))
	}
	/* half years                                                            */
	if (ustrregexm(s, "^" + Y + sp + "[hs]([12])$"))
		return((yh(strtoreal(ustrregexs(1)), strtoreal(ustrregexs(2))), 2))
	if (ustrregexm(s, "^[hs]([12])" + sp + Y + "$"))
		return((yh(strtoreal(ustrregexs(2)), strtoreal(ustrregexs(1))), 2))
	if (ustrregexm(s, "^([12])[hs]" + sp + Y + "$"))
		return((yh(strtoreal(ustrregexs(2)), strtoreal(ustrregexs(1))), 2))
	/* quarters                                                              */
	if (ustrregexm(s, "^" + Y + sp + "[qkt]([1-4])$"))
		return((yq(strtoreal(ustrregexs(1)), strtoreal(ustrregexs(2))), 4))
	if (ustrregexm(s, "^[qkt]([1-4])" + sp + Y + "$"))
		return((yq(strtoreal(ustrregexs(2)), strtoreal(ustrregexs(1))), 4))
	if (ustrregexm(s, "^([1-4])[qkt]" + sp + Y + "$"))
		return((yq(strtoreal(ustrregexs(2)), strtoreal(ustrregexs(1))), 4))
	if (ustrregexm(s, "^" + Y + sp + "([1-4])[qkt]$"))
		return((yq(strtoreal(ustrregexs(1)), strtoreal(ustrregexs(2))), 4))
	if (ustrregexm(s, "^(iv|iii|ii|i)" + sp + Y + "$"))
		return((yq(strtoreal(ustrregexs(2)), _xu_roman(ustrregexs(1))), 4))
	if (ustrregexm(s, "^" + Y + sp + "(iv|iii|ii|i)$"))
		return((yq(strtoreal(ustrregexs(1)), _xu_roman(ustrregexs(2))), 4))
	/* weeks                                                                 */
	if (ustrregexm(s, "^" + Y + sp + "w(\d{1,2})$"))
		return(((k = _xu_mk(strtoreal(ustrregexs(1)), 52,
			strtoreal(ustrregexs(2)))) < . ? (k, 52) : (., .)))
	if (ustrregexm(s, "^w(\d{1,2})" + sp + Y + "$"))
		return(((k = _xu_mk(strtoreal(ustrregexs(2)), 52,
			strtoreal(ustrregexs(1)))) < . ? (k, 52) : (., .)))
	/* months                                                                */
	if (ustrregexm(s, "^" + Y + sp + "m(\d{1,2})$"))
		return(((k = _xu_mk(strtoreal(ustrregexs(1)), 12,
			strtoreal(ustrregexs(2)))) < . ? (k, 12) : (., .)))
	if (ustrregexm(s, "^m(\d{1,2})" + sp + Y + "$"))
		return(((k = _xu_mk(strtoreal(ustrregexs(2)), 12,
			strtoreal(ustrregexs(1)))) < . ? (k, 12) : (., .)))
	if (ustrregexm(s, "^(\d{1,2})[-/.]" + Y + "$"))
		return(((k = _xu_mk(strtoreal(ustrregexs(2)), 12,
			strtoreal(ustrregexs(1)))) < . ? (k, 12) : (., .)))
	if (ustrregexm(s, "^([a-z]+)\.?" + sp + "(\d{4}|\d\d)$")) {
		m = _xu_mon(ustrregexs(1))
		y = strtoreal(ustrregexs(2))
		if (y < 100) y = y + (y <= 50 ? 2000 : 1900)
		if (m) return((ym(y, m), 12))
	}
	if (ustrregexm(s, "^" + Y + sp + "([a-z]+)\.?$")) {
		m = _xu_mon(ustrregexs(2))
		if (m) return((ym(strtoreal(ustrregexs(1)), m), 12))
	}
	/* days                                                                  */
	if (ustrregexm(s, "^" + Y + "-(\d{1,2})-(\d{1,2})([ t].*)?$")) {
		d = mdy(strtoreal(ustrregexs(2)), strtoreal(ustrregexs(3)),
			strtoreal(ustrregexs(1)))
		return(d < . ? (d, 365) : (., .))
	}
	if (ustrregexm(s, "^(\d{1,2})([/.-])(\d{1,2})[/.-]" + Y + "( .*)?$")) {
		a = strtoreal(ustrregexs(1))
		b = strtoreal(ustrregexs(3))
		y = strtoreal(ustrregexs(4))
		if (dmy == 0) dmy = a > 12 ? 1 : (b > 12 ? 2 :
			(ustrregexs(2) == "." ? 1 : 2))
		d = dmy == 1 ? mdy(b, a, y) : mdy(a, b, y)
		return(d < . ? (d, 365) : (., .))
	}
	if (ustrregexm(s, "^(\d{1,2})[-/ ]?([a-z]+)\.?[-/ ]?" + Y + "$")) {
		m = _xu_mon(ustrregexs(2))
		if (m) {
			d = mdy(m, strtoreal(ustrregexs(1)), strtoreal(ustrregexs(3)))
			return(d < . ? (d, 365) : (., .))
		}
	}
	/* a day with a two-digit year, as Excel shows d-mmm-yy (21-Mar-76)     */
	if (ustrregexm(s, "^(\d{1,2})[-/ ]([a-z]+)\.?[-/ ](\d\d)$")) {
		m = _xu_mon(ustrregexs(2))
		y = strtoreal(ustrregexs(3))
		y = y + (y <= 50 ? 2000 : 1900)
		if (m) {
			d = mdy(m, strtoreal(ustrregexs(1)), y)
			return(d < . ? (d, 365) : (., .))
		}
	}
	if (ustrregexm(s, "^([a-z]+)\.? (\d{1,2}),? " + Y + "$")) {
		m = _xu_mon(ustrregexs(1))
		if (m) {
			d = mdy(m, strtoreal(ustrregexs(2)), strtoreal(ustrregexs(3)))
			return(d < . ? (d, 365) : (., .))
		}
	}
	return((., .))
}

/* sub-period labels under a row of years: Q1, 1Q, I-IV, H1, S2, M01, Jan    */
real rowvector _xu_sub(string scalar s0)
{
	string scalar s
	real scalar m
	s = ustrregexra(ustrlower(ustrtrim(s0)), "[\s.]+", "")
	if (s == "") return((., .))
	if (ustrregexm(s, "^[qkt]([1-4])$")) return((4, strtoreal(ustrregexs(1))))
	if (ustrregexm(s, "^([1-4])[qkt]$")) return((4, strtoreal(ustrregexs(1))))
	if (ustrregexm(s, "^(iv|iii|ii|i)$")) return((4, _xu_roman(s)))
	if (ustrregexm(s, "^[hs]([12])$"))   return((2, strtoreal(ustrregexs(1))))
	if (ustrregexm(s, "^([12])[hs]$"))   return((2, strtoreal(ustrregexs(1))))
	if (ustrregexm(s, "^m(\d{1,2})$")) {
		m = strtoreal(ustrregexs(1))
		return(m >= 1 & m <= 12 ? (12, m) : (., .))
	}
	if (ustrregexm(s, "^[a-z]+$")) if ((m = _xu_mon(s))) return((12, m))
	return((., .))
}

/* days that are all first (or all last) days of months become months,     */
/* quarters, half years or years; tfrequency() converts days directly       */
real matrix _xu_days(real matrix P, real scalar F)
{
	real colvector i, t, d, m, y, nx
	real scalar first, last
	i = selectindex(P[., 2] :== 365)
	if (!rows(i)) return(P)
	t = P[i, 1]
	m = month(t)
	y = year(t)
	if (F < . & F != 365) {
		if (F == 1)  P[i, .] = (y, J(rows(i), 1, 1))
		if (F == 2)  P[i, .] = (yh(y, ceil(m :/ 6)), J(rows(i), 1, 2))
		if (F == 4)  P[i, .] = (yq(y, ceil(m :/ 3)), J(rows(i), 1, 4))
		if (F == 12) P[i, .] = (ym(y, m), J(rows(i), 1, 12))
		return(P)
	}
	if (F == 365 | st_local("tformat") != "") return(P)
	d  = day(t)
	nx = day(t :+ 1)
	first = all(d :== 1)
	last  = all(nx :== 1)
	if (!first & !last) return(P)
	if (first) {
		if (all(m :== 1))                P[i, .] = (y, J(rows(i), 1, 1))
		else if (all(m :== 1 :| m :== 7)) P[i, .] = (yh(y, ceil(m :/ 6)),
			J(rows(i), 1, 2))
		else if (all(mod(m, 3) :== 1))   P[i, .] = (yq(y, ceil(m :/ 3)),
			J(rows(i), 1, 4))
		else                             P[i, .] = (ym(y, m), J(rows(i), 1, 12))
	}
	else {
		if (all(m :== 12))                P[i, .] = (y, J(rows(i), 1, 1))
		else if (all(m :== 6 :| m :== 12)) P[i, .] = (yh(y, ceil(m :/ 6)),
			J(rows(i), 1, 2))
		else if (all(mod(m, 3) :== 0))   P[i, .] = (yq(y, ceil(m :/ 3)),
			J(rows(i), 1, 4))
		else                             P[i, .] = (ym(y, m), J(rows(i), 1, 12))
	}
	return(P)
}

real matrix _xu_perv(string colvector s, string scalar mask, real scalar F)
{
	real matrix P
	real scalar i, dmy, k
	real colvector fy
	P   = J(rows(s), 2, .)
	dmy = _xu_dmy(s)
	for (i = 1; i <= rows(s); i++) if (s[i] != "") P[i, .] = _xu_per(s[i],
		dmy, mask)
	/* fiscal years: every YYYY/YY cell is followed by the next year        */
	if (mask == "") {
		fy = ustrregexm(ustrtrim(s), "^(1[6-9]|2[0-2])\d\d\s?[/-]\s?\d\d$")
		if (sum(fy) >= 2) {
			k = 1
			for (i = 1; i <= rows(s); i++) {
				if (fy[i]) k = k & (mod(strtoreal(usubstr(ustrtrim(s[i]), 1,
					4)) + 1, 100) == strtoreal(usubstr(ustrtrim(s[i]), -2, 2)))
			}
			if (k) {
				for (i = 1; i <= rows(s); i++) if (fy[i]) P[i, .] =
					(strtoreal(usubstr(ustrtrim(s[i]), 1, 4)), 1)
			}
		}
	}
	return(_xu_days(P, F))
}

real scalar _xu_ndist(real matrix P)
{
	real colvector i
	i = selectindex(P[., 2] :< .)
	return(rows(i) ? rows(uniqrows(P[i, .])) : 0)
}

/* periods from a row of years and the row of sub-labels below it           */
real matrix _xu_hdr2(string rowvector a, string rowvector b, string scalar mask)
{
	real matrix P
	real rowvector pa, sb
	real scalar c, y
	P = J(cols(a), 2, .)
	y = .
	for (c = 1; c <= cols(a); c++) {
		pa = a[c] != "" ? _xu_per(a[c], 0, mask) : (., .)
		if (pa[2] == 1) y = pa[1]
		else if (a[c] != "") y = .
		sb = _xu_sub(b[c])
		if (sb[1] < . & y < .) P[c, .] = (_xu_mk(y, sb[1], sb[2]), sb[1])
		else if (pa[2] == 1 & b[c] == "") P[c, .] = pa
	}
	return(P)
}

/* ------------------------------------------------------------------------- */
/* values                                                                    */
/* ------------------------------------------------------------------------- */
/* commas are decimal separators in the whole table if no cell has a       */
/* decimal point and some cell can only be read so (1,5; 0,123; 1.234,5),   */
/* or in a file delimited by semicolons or pipes, where 15,278 is 15.278   */
void _xu_dcscan(string matrix G)
{
	string colvector s
	real scalar dot, dc
	st_local("_xu_dc", "")
	if (st_local("dpcomma") != "" | !length(G)) return
	s = ustrregexra(ustrtrim(vec(G)), "[\s\x{00A0}\x{202F}'%]", "")
	s = select(s, ustrregexm(s, "^[(+-]?\d*[.,]\d"))
	if (!rows(s)) return
	dot = any(ustrregexm(s, "^[(+-]?(\d*\.(\d{1,2}|\d{4,})|0\.\d+|\d{1,3}(,\d{3})+\.\d+)\)?$"))
	dc  = any(ustrregexm(s, "^[(+-]?(\d*,(\d{1,2}|\d{4,})|0,\d+|\d{1,3}(\.\d{3})+,\d+)\)?$"))
	if (!dc & anyof((";", "|"), st_local("dlm")))
		dc = any(ustrregexm(s, "^[(+-]?\d{1,3}(,\d{3})+\)?$"))
	if (dc & !dot) st_local("_xu_dc", "1")
}

real colvector _xu_num(string colvector s0, real colvector miss)
{
	string colvector s
	string rowvector codes, ign
	real colvector x, m
	real scalar i
	s = ustrtrim(s0)
	/* flags after the value (12.3 p, : c) and footnote marks (12.3*)       */
	s = ustrregexra(s, "^(\S+)\s+[A-Za-z]{1,3}$", "$1")
	s = ustrregexra(s, "\*+$", "")
	codes = (".", "n/a", "na", "n.a.", "nan", "null", "none", "-", "--",
		"---", uchar(8211), uchar(8212), "..", "...",
		"x", ":", "#n/a", "#value!", "#div/0!", "#ref!", "#num!", "nd")
	codes = codes, tokens(ustrlower(st_local("missing")))
	miss = J(rows(s), 1, 0)
	for (i = 1; i <= cols(codes); i++) miss = miss :| (ustrlower(s) :== codes[i])
	m = selectindex(miss)
	if (length(m)) s[m] = J(length(m), 1, "")
	s = usubinstr(s, uchar(8722), "-", .)
	ign = st_local("ignore")
	for (i = 1; i <= ustrlen(ign); i++) s = usubinstr(s, usubstr(ign, i, 1),
		"", .)
	s = ustrregexra(s, "[\s\x{00A0}\x{202F}']", "")
	s = ustrregexra(s, "^\((.+)\)$", "-$1")
	s = ustrregexra(s, "%$", "")
	if (st_local("dpcomma") != "") {
		s = usubinstr(s, ".", "", .)
		s = usubinstr(s, ",", ".", .)
	}
	else if (st_local("_xu_dc") == "1") {
		/* decimal commas found in the table by _xu_dcscan() (1,5; 1.234,5)  */
		m = selectindex(ustrregexm(s, "^[+-]?\d{1,3}(\.\d{3})+(,\d*)?$"))
		if (length(m)) s[m] = usubinstr(s[m], ".", "", .)
		s = usubinstr(s, ",", ".", .)
	}
	else {
		m = selectindex(ustrregexm(s, "^[+-]?\d{1,3}(,\d{3})+(\.\d*)?$"))
		if (length(m)) s[m] = usubinstr(s[m], ",", "", .)
	}
	x = strtoreal(s)
	if (st_local("percent") != "") x = x :/ 100
	return(x)
}

/* ------------------------------------------------------------------------- */
/* names, columns and groups                                                 */
/* ------------------------------------------------------------------------- */
string scalar _xu_name(string scalar s, string scalar fb)
{
	string scalar n
	string rowvector res
	n = ustrregexra(ustrlower(s), "[^\p{L}\p{N}_]", "")
	n = ustrregexra(n, "^[\p{N}_]+(?=\p{L})", "")
	n = usubstr(n, 1, 32)
	res = ("_all", "_b", "byte", "_coef", "_cons", "double", "float", "if",
		"in", "int", "long", "_n", "_N", "_pi", "_pred", "_rc", "_skip",
		"strl", "using", "with")
	if (n == "" | !st_isname(n) | anyof(res, n) | ustrregexm(n, "^str\d+$"))
		return(fb)
	return(n)
}

string rowvector _xu_dedup(string rowvector n0, string rowvector taken)
{
	string rowvector n, u
	string scalar b
	real scalar i, k
	n = n0
	u = taken
	for (i = 1; i <= cols(n); i++) {
		b = n[i]
		k = 1
		while (anyof(u, n[i])) {
			k++
			n[i] = usubstr(b, 1, 32 - strlen(strofreal(k)) - 1) + "_" +
				strofreal(k)
		}
		u = u, n[i]
	}
	return(n)
}

/* positions (in the list of candidate columns) named in an option          */
real rowvector _xu_cols(string scalar spec, string rowvector nm,
	string rowvector hd, string rowvector lt, real rowvector cn,
	string scalar opt)
{
	string rowvector t
	real rowvector r
	real scalar i, j, k
	t = tokens(ustrlower(spec))
	r = J(1, 0, .)
	for (i = 1; i <= cols(t); i++) {
		k = 0
		for (j = 1; j <= cols(nm); j++) {
			if (t[i] == ustrlower(nm[j]) | t[i] == ustrlower(lt[j]) |
				t[i] == _xu_name(hd[j], "") | t[i] == "v" + strofreal(cn[j]) |
				(ustrregexm(lt[j], "^v\d+$") & t[i] == _xu_letter(cn[j]))) {
				k = j
				break
			}
		}
		if (!k) {
			errprintf("%s: column %s not found\n", opt, t[i])
			exit(111)
		}
		r = r, k
	}
	return(r)
}

/* Excel letters of the columns of a text file: 1 a, 27 aa                 */
string scalar _xu_letter(real scalar c)
{
	string scalar l
	real scalar n
	l = ""
	n = c
	while (n > 0) {
		l = char(97 + mod(n - 1, 26)) + l
		n = floor((n - 1) / 26)
	}
	return(l)
}

string colvector _xu_key(string matrix S)
{
	string colvector k
	real scalar j
	k = J(rows(S), 1, "")
	for (j = 1; j <= cols(S); j++) k = k :+ char(31) :+ S[., j]
	return(k)
}

real colvector _xu_group(string colvector k, real scalar ng)
{
	real colvector o, g
	real scalar i
	g  = J(rows(k), 1, .)
	ng = 0
	if (!rows(k)) return(g)
	o  = order(k, 1)
	ng = 1
	g[o[1]] = 1
	for (i = 2; i <= rows(k); i++) {
		if (k[o[i]] != k[o[i - 1]]) ng++
		g[o[i]] = ng
	}
	return(g)
}

/* the shortest prefix of the columns that, with x, identifies the rows    */
real scalar _xu_prefix(string matrix S, string colvector x)
{
	real scalar k, ng
	for (k = 1; k <= cols(S); k++) {
		(void) _xu_group(_xu_key((S[., 1..k], x)), ng)
		if (ng == rows(S)) return(k)
	}
	return(cols(S))
}

/* regex() keeps the rows where a cell matches; encode() relabels them       */
real colvector _xu_regex(string matrix S)
{
	string scalar re
	string rowvector alt, enc
	real colvector keep
	real scalar i, j, k
	re = st_local("regex")
	if (re == "") return(J(rows(S), 1, 1))
	keep = rowsum(ustrregexm(S, re)) :> 0
	if (st_local("encode") != "") {
		alt = tokens(re, "|")
		alt = select(alt, alt :!= "|")
		enc = tokens(st_local("encode"), "|")
		enc = strtrim(select(enc, enc :!= "|"))
		for (i = 1; i <= min((cols(alt), cols(enc))); i++) {
			for (j = 1; j <= cols(S); j++) {
				for (k = 1; k <= rows(S); k++) {
					if (ustrregexm(S[k, j], alt[i])) S[k, j] = enc[i]
				}
			}
		}
	}
	return(keep)
}

/* ------------------------------------------------------------------------- */
/* output                                                                    */
/* ------------------------------------------------------------------------- */
void _xu_addstr(string scalar n, string colvector s, string scalar lab,
	real scalar auto)
{
	real scalar v, L
	real colvector x
	string colvector t
	t = select(s, s :!= "")
	if (auto & rows(t)) {
		x = strtoreal(t)
		if (!hasmissing(x) & !any(ustrregexm(t, "^0\d"))) {
			v = st_addvar("double", n)
			st_store(., v, strtoreal(s))
			st_varlabel(v, usubstr(lab, 1, 80))
			return
		}
	}
	L = max((1, max(strlen(s))))
	v = st_addvar(L > 2045 ? "strL" : "str" + strofreal(L), n)
	st_sstore(., v, s)
	st_varlabel(v, usubstr(lab, 1, 80))
}

void _xu_addnum(string scalar n, real colvector x, string scalar lab)
{
	real scalar v
	v = st_addvar(st_local("float") != "" ? "float" : "double", n)
	st_store(., v, x)
	st_varlabel(v, usubstr(lab, 1, 80))
}

void _xu_addtime(string scalar n, real colvector t, real scalar F)
{
	real scalar v
	string colvector s
	if (st_local("tstring") != "") {
		if (F == 1)        s = strofreal(t)
		else if (F == 365) s = strofreal(t, "%tdCCYY-NN-DD")
		else {
			s = strofreal(t, _xu_tfmt(F))
			s = ustrregexra(s, "^(\d{4})([hqmw])(\d+)$", "$1-$2$3")
			s = strupper(s)
		}
		v = st_addvar("str" + strofreal(max((1, max(strlen(s))))), n)
		st_sstore(., v, s)
	}
	else {
		v = st_addvar(F == 365 ? "long" : "int", n)
		st_store(., v, t)
		st_varformat(v, _xu_tfmt(F))
	}
}

/* ------------------------------------------------------------------------- */
/* main                                                                      */
/* ------------------------------------------------------------------------- */
/* the frequency: tfrequency() or the most frequent one (ties: higher)      */
real scalar _xu_mode(real colvector f)
{
	real rowvector Fh
	real scalar i, cnt, F
	Fh  = (1, 2, 4, 12, 52, 365)
	cnt = 0
	F   = .
	for (i = 1; i <= 6; i++) {
		if (sum(f :== Fh[i]) & sum(f :== Fh[i]) >= cnt) {
			cnt = sum(f :== Fh[i])
			F   = Fh[i]
		}
	}
	return(F)
}

real rowvector _xu_seq(real scalar n)
{
	return(n ? (1..n) : J(1, 0, .))
}

real rowvector _xu_range(real rowvector v, real scalar a, real scalar b)
{
	return(b >= a ? v[a..b] : J(1, 0, .))
}

string rowvector _xu_srange(string rowvector v, real scalar a, real scalar b)
{
	return(b >= a ? v[a..b] : J(1, 0, ""))
}

/* Eurostat TSV: a first column "a,b,c\time" joins the identifiers          */
void _xu_esplit(string matrix G, string rowvector vn, real rowvector cc)
{
	string matrix H, L, Q
	string rowvector v0, v1, v2
	string scalar bs, re
	real rowvector c0, c2
	real scalar c, r, h, k, n, ok, j
	bs = char(92)
	re = "^[^" + bs + bs + ",]+(,[^" + bs + bs + ",]+)+" + bs + bs + "[^" +
		bs + bs + "]*$"
	for (c = 1; c <= min((cols(G), 3)); c++) {
		h = 0
		for (r = 1; r <= min((rows(G), 100)) & !h; r++) {
			if (ustrregexm(G[r, c], re)) h = r
		}
		if (!h) continue
		k = _xu_ncomma(G[h, c])
		n = ok = 0
		for (r = h + 1; r <= rows(G); r++) {
			if (G[r, c] == "") continue
			n++
			ok = ok + (_xu_ncomma(G[r, c]) == k)
		}
		if (!n | ok < 0.9 * n) continue
		H = J(rows(G), k + 1, "")
		for (r = 1; r <= rows(G); r++) {
			if (r == h) H[r, .] = _xu_split(substr(G[r, c], 1,
				strpos(G[r, c], bs) - 1), k)
			else if (r > h & _xu_ncomma(G[r, c]) == k) H[r, .] =
				_xu_split(G[r, c], k)
			else H[r, 1] = G[r, c]
		}
		L  = J(rows(G), 0, "")
		Q  = J(rows(G), 0, "")
		v0 = v2 = J(1, 0, "")
		c0 = c2 = J(1, 0, .)
		if (c > 1) {
			L  = G[., 1..c - 1]
			v0 = vn[1..c - 1]
			c0 = cc[1..c - 1]
		}
		if (c < cols(G)) {
			Q  = G[., c + 1..cols(G)]
			v2 = vn[c + 1..cols(vn)]
			c2 = cc[c + 1..cols(cc)]
		}
		v1 = vn[c] :+ ("", "_" :+ strofreal(2..k + 1))
		G  = L, H, Q
		vn = v0, v1, v2
		cc = c0, J(1, k + 1, cc[c]), c2
		printf("{txt}note: the identifiers joined in column %g are split " +
			"at the commas\n", c)
		return
	}
}

real scalar _xu_ncomma(string scalar s)
{
	return(strlen(s) - strlen(subinstr(s, ",", "")))
}

string rowvector _xu_split(string scalar s0, real scalar k)
{
	string rowvector p
	string scalar s
	real scalar j, i
	s = s0
	p = J(1, k + 1, "")
	for (j = 1; j <= k; j++) {
		i    = strpos(s, ",")
		p[j] = strtrim(substr(s, 1, i - 1))
		s    = substr(s, i + 1, .)
	}
	p[k + 1] = strtrim(s)
	return(p)
}

/* columns with more than one distinct value                                */
real rowvector _xu_varies(string matrix S)
{
	real rowvector v
	real scalar j
	v = J(1, cols(S), 0)
	for (j = 1; j <= cols(S); j++) v[j] = rows(uniqrows(S[., j])) > 1
	return(v)
}

/* periods of a higher frequency (months, quarters, half years) converted   */
/* to the lower frequency F of tfrequency() in a long table                 */
real matrix _xu_down(real matrix P0, real scalar F)
{
	real matrix P
	real scalar i, f, y, k
	P = P0
	for (i = 1; i <= rows(P); i++) {
		f = P[i, 2]
		if (f >= . | f <= F | f > 12) continue
		if (mod(f, F)) continue
		y = floor(P[i, 1] / f) + 1960
		k = mod(P[i, 1], f)
		if (F == 1) P[i, .] = (y, 1)
		else        P[i, .] = ((y - 1960) * F + floor(k * F / f), F)
	}
	return(P)
}

/* whole numbers, constant within each group (missing values aside)        */
real scalar _xu_fixed(real colvector x, real colvector g)
{
	real colvector f
	real scalar i
	if (!any(x :< .)) return(0)
	f = J(max(g), 1, .)
	for (i = 1; i <= rows(x); i++) {
		if (x[i] >= .) continue
		if (x[i] != floor(x[i])) return(0)
		if (f[g[i]] >= .) f[g[i]] = x[i]
		else if (f[g[i]] != x[i]) return(0)
	}
	return(1)
}

/* aggregate(): repeated rows of a unit and period combined                 */
real matrix _xu_agg(real matrix X, real colvector u, real scalar ng,
	string scalar a)
{
	real matrix A, Nn
	real scalar i, j, x, g
	A  = J(ng, cols(X), .)
	Nn = J(ng, cols(X), 0)
	for (i = 1; i <= rows(X); i++) {
		g = u[i]
		for (j = 1; j <= cols(X); j++) {
			x = X[i, j]
			if (x >= .) continue
			if (a == "first") {
				if (!Nn[g, j]) A[g, j] = x
			}
			else if (a == "last") A[g, j] = x
			else if (a == "min") A[g, j] = Nn[g, j] ? min((A[g, j], x)) : x
			else if (a == "max") A[g, j] = Nn[g, j] ? max((A[g, j], x)) : x
			else A[g, j] = Nn[g, j] ? A[g, j] + x : x
			Nn[g, j] = Nn[g, j] + 1
		}
	}
	if (a == "mean") A = A :/ Nn
	return(A)
}

void _xu_main()
{
	string matrix G, S, Xs, Vs
	string rowvector vn, hd, nm, lt, tk, vnames, pnm, knm
	string colvector key, sv
	string scalar mask, gen, tn, lab, agg
	real matrix P, Ph, P2, X, M, V, Fl
	real rowvector cc, pc, sel, ic, pcol, kcol, idx, ord, tt, kv
	real colvector rr, Dr, ok, u, s, rep, srep, base, keep, isnum, miss, tv,
		ne, ot, daily, reported
	real scalar hdr, F, R, C, nr, r, best, h, two, lc, tcol, j, c, cnt, wide,
		ng, ns, nT, N, i, k, dup, nonnum, d0, sc, n1, nl, tos, nk
	hdr  = strtoreal(st_local("_xu_hdr"))
	mask = st_local("tformat")
	F    = _xu_freq(st_local("tfrequency"))
	gen  = st_local("generate")
	tos  = st_local("tostring") != ""
	G    = _xu_grid(hdr, vn)
	rr = selectindex(rowsum(G :!= "") :> 0)
	/* A single empty row yields a 1 by 0 index vector. */
	if (!length(rr)) {
		errprintf("no data found\n")
		exit(2000)
	}
	cc = selectindex(colsum(G :!= "") :> 0)
	G  = G[rr, cc]
	vn = vn[cc]
	_xu_esplit(G, vn, cc)
	_xu_dcscan(G)
	R  = rows(G)
	C  = cols(G)
	/* wide: a header row (or two) with periods; long: a column of periods  */
	best = h = two = 0
	Ph   = J(C, 2, .)
	if (st_local("timevar") == "") {
		nr = min((R, 100))
		for (r = 1; r <= nr; r++) {
			P   = _xu_perv(G[r, .]', mask, F)
			cnt = _xu_ndist(P)
			if (cnt > best) {
				best = cnt
				h    = r
				two  = 0
				Ph   = P
			}
			if (r < R & mask == "") {
				P2  = _xu_hdr2(G[r, .], G[r + 1, .], mask)
				cnt = _xu_ndist(select(P2, P2[., 2] :> 1))
				if (cnt >= 2 & _xu_ndist(P2) > best) {
					best = _xu_ndist(P2)
					h    = r
					two  = 1
					Ph   = P2
				}
			}
		}
	}
	lc = tcol = 0
	nl = min((R, 500))
	if (st_local("timevar") != "") {
		if (st_local("series") != "") {
			errprintf("series() requires a wide table\n")
			exit(198)
		}
		/* Only search the heading, never the observations. A lone title
		   is not a table row. The last matching row wins across columns. */
		hd = J(1, C, "")
		tn = _xu_name(st_local("timevar"), "-")
		for (r = 1; r <= R; r++) {
			if (sum(G[r, .] :!= "") < 2) continue
			P = _xu_perv(G[r, .]', mask, 365)
			if (any(P[., 2] :< .)) break
			for (j = 1; j <= C; j++) {
				if (_xu_name(G[r, j], "") == tn) {
					h = r
					hd = J(1, C, "")
					hd[j] = G[r, j]
					break
				}
			}
		}
		kv = _xu_cols(st_local("timevar"), vn, hd, vn, cc, "timevar()")
		if (cols(kv) != 1) {
			errprintf("timevar(): one column required\n")
			exit(198)
		}
		tcol = kv[1]
		if (hd[tcol] == "") h = 0
	}
	else {
		for (j = 1; j <= C; j++) {
			P = _xu_perv(G[1..nl, j], mask, F)
			k = sum(P[., 2] :< .)
			if (k >= 2 & k >= sum(G[1..nl, j] :!= "") / 2) {
				cnt = _xu_ndist(P)
				if (cnt > lc) {
					lc   = cnt
					tcol = j
				}
			}
		}
	}
	wide = st_local("timevar") == "" & best >= 2 & best >= lc
	if (!wide & !tcol) {
		errprintf("no time periods found in the header or in a column\n")
		exit(459)
	}
	nonnum = dup = 0
	if (wide) {
		d0 = h + 1 + two
		if (d0 > R) {
			errprintf("no data rows below the header\n")
			exit(2000)
		}
		Dr = (d0::R)
		/* positional periods: years repeated (or merged) and tfrequency()  */
		if (F < . & F > 1 & F < 52 & !any(Ph[., 2] :== F)) {
			k = 0
			for (c = 1; c <= C; c++) {
				if (Ph[c, 2] == 1) k = c
				else if (k & G[h, c] == "") {
					if (any(_xu_num(G[Dr, c], miss) :< .)) Ph[c, .] = (Ph[k, 1], 1)
				}
				else if (G[h, c] != "") k = 0
			}
			pc = selectindex(Ph[., 2] :== 1)'
			if (cols(pc) > rows(uniqrows(Ph[pc, 1]))) {
				tt = Ph[pc, 1]'
				i  = 1
				for (j = 1; j <= cols(pc); j++) {
					if (j > 1) {
						i = (tt[j] == tt[j - 1] & pc[j] == pc[j - 1] + 1) ?
							i + 1 : 1
					}
					if (i > F) {
						errprintf("more than %g columns for %g; use preformat()" +
							" to drop totals\n", F, tt[j])
						exit(198)
					}
					Ph[pc[j], .] = (_xu_mk(tt[j], F, i), F)
				}
			}
		}
		pc = selectindex(Ph[., 2] :< .)'
		if (F >= .) F = _xu_mode(Ph[pc, 2])
		sel = select(pc, Ph[pc, 2]' :== F)
		if (!cols(sel)) {
			errprintf("no %s periods in the header\n", _xu_fadj(F))
			exit(459)
		}
		if (cols(sel) < cols(pc)) printf("{txt}note: %g column(s) of other " +
			"frequencies (e.g. totals) left out\n", cols(pc) - cols(sel))
		/* one column per period, in time order                             */
		ord = sel[1]
		for (j = 2; j <= cols(sel); j++) {
			if (!anyof(Ph[ord, 1], Ph[sel[j], 1])) ord = ord, sel[j]
		}
		if (cols(ord) < cols(sel)) printf("{txt}note: %g column(s) with a " +
			"repeated period left out\n", cols(sel) - cols(ord))
		sel = ord
		ot  = order(Ph[sel, 1], 1)
		sel = sel[ot']
		tt  = Ph[sel, 1]'
		nT  = cols(sel)
		/* data rows: values (or missing codes) under the periods            */
		X = J(rows(Dr), nT, .)
		M = J(rows(Dr), nT, 0)
		for (j = 1; j <= nT; j++) {
			X[., j] = _xu_num(G[Dr, sel[j]], miss)
			M[., j] = miss
		}
		ok = rowsum((X :< .) :| M) :> 0
		ok = ok :& (rowsum(G[Dr, sel] :== G[h, sel]) :< nT / 2)
		if (two) ok = ok :& (rowsum(G[Dr, sel] :== G[h + 1, sel]) :< nT / 2)
		Dr = select(Dr, ok)
		X  = select(X, ok)
		M  = select(M, ok)
		if (!rows(Dr)) {
			errprintf("no data rows below the header\n")
			exit(2000)
		}
		Xs = G[Dr, sel]
		if (!tos) nonnum = sum((X :>= .) :& (Xs :!= "") :& !M)
		/* identifiers                                                       */
		ic = J(1, 0, .)
		for (c = 1; c <= C; c++) {
			if (Ph[c, 2] >= . & any(G[Dr, c] :!= "")) ic = ic, c
		}
		hd = J(1, cols(ic), "")
		nm = J(1, cols(ic), "")
		for (j = 1; j <= cols(ic); j++) {
			hd[j] = G[h, ic[j]]
			if (hd[j] == "" & two) hd[j] = G[h + 1, ic[j]]
			for (r = h - 1; r >= max((1, h - 3)) & hd[j] == ""; r--)
				hd[j] = G[r, ic[j]]
			nm[j] = _xu_name(hd[j], "v" + strofreal(cc[ic[j]]))
		}
		nm = _xu_dedup(nm, J(1, 0, ""))
		lt = vn[ic]
		S  = G[Dr, ic]
		/* series(), panelvar(), keep()                                      */
		sc = 0
		if (st_local("series") != "") {
			kv = _xu_cols(st_local("series"), nm, hd, lt, cc[ic], "series()")
			if (cols(kv) != 1) {
				errprintf("series(): one column required\n")
				exit(198)
			}
			sc = kv[1]
		}
		if (st_local("panelvar") != "") {
			pcol = _xu_cols(st_local("panelvar"), nm, hd, lt, cc[ic],
				"panelvar()")
			pcol = select(pcol, pcol :!= sc)
		}
		else pcol = select(_xu_seq(cols(ic)), _xu_seq(cols(ic)) :!= sc)
		/* regex() and encode(): panel (and series) columns, or all ids      */
		if (st_local("regex") != "") {
			if (st_local("panelvar") != "") kv = sc ? (pcol, sc) : pcol
			else kv = _xu_seq(cols(ic))
			keep = _xu_regex(S[., kv])
			if (st_local("encode") != "") {
				for (j = 1; j <= cols(kv); j++) (void) _xu_regex1(S, kv[j])
			}
			Dr = select(Dr, keep)
			X  = select(X, keep)
			Xs = select(Xs, keep)
			S  = select(S, keep)
			if (!rows(Dr)) {
				errprintf("no rows match regex()\n")
				exit(2000)
			}
		}
		sv = sc ? S[., sc] : J(rows(Dr), 1, "")
		kcol = J(1, 0, .)
		if (st_local("panelvar") == "" & cols(pcol)) {
			kv = select(pcol, _xu_varies(S[., pcol]))
			if (!cols(kv)) kv = pcol[1]
			/* constant identifiers (e.g. the unit of a Eurostat table) kept */
			if (st_local("keep") == "") kcol = select(pcol, !_xu_in(pcol, kv))
			pcol = kv[1.._xu_prefix(S[., kv], sv)]
		}
		if (st_local("keep") != "") {
			kcol = _xu_cols(st_local("keep"), nm, hd, lt, cc[ic], "keep()")
			kcol = select(kcol, !_xu_in(kcol, (pcol, sc)))
		}
		/* the panel: units x periods (x series)                            */
		if (cols(pcol)) key = _xu_key(S[., pcol])
		else            key = strofreal(1::rows(Dr))
		u = _xu_group(key, ng)
		if (sc) s = _xu_group(sv, ns)
		else {
			s  = J(rows(Dr), 1, 1)
			ns = 1
		}
		N    = ng * nT
		V    = J(N, ns, .)
		Vs   = J(tos ? N : 0, ns, "")
		Fl   = J(N, ns, 0)
		rep  = J(ng, 1, 0)
		srep = J(ns, 1, 0)
		for (i = 1; i <= rows(Dr); i++) {
			if (!rep[u[i]])  rep[u[i]]  = i
			if (!srep[s[i]]) srep[s[i]] = i
			base = (u[i] - 1) * nT :+ (1::nT)
			if (Fl[base[1], s[i]]) {
				dup++
				continue
			}
			if (tos) Vs[base, s[i]] = Xs[i, .]'
			else     V[base, s[i]]  = X[i, .]'
			Fl[base, s[i]] = J(nT, 1, 1)
		}
		if (dup) printf("{txt}note: %g repeated row(s) left out\n", dup)
		/* names                                                             */
		if (cols(pcol) == 1 | !cols(pcol)) pnm = "unit"
		else pnm = nm[pcol]
		knm = cols(kcol) ? nm[kcol] : J(1, 0, "")
		tn  = _xu_fname(F)
		if (sc) {
			vnames = J(1, ns, "")
			for (j = 1; j <= ns; j++) vnames[j] = usubstr(gen +
				_xu_name(sv[srep[j]], "v" + strofreal(j)), 1, 32)
		}
		else vnames = gen != "" ? gen : "value"
		tk = _xu_dedup((pnm, knm, tn, vnames), J(1, 0, ""))
		n1 = cols(pnm)
		nk = cols(knm)
		/* the dataset                                                       */
		stata("quietly clear")
		st_addobs(N)
		idx = (1::N)'
		u   = ceil(idx' :/ nT)
		tv  = colshape(tt[mod(idx :- 1, nT) :+ 1], 1)
		if (cols(pcol)) {
			for (j = 1; j <= n1; j++) _xu_addstr(tk[j], S[rep[u], pcol[j]],
				hd[pcol[j]], 1)
		}
		else _xu_addstr(tk[1], strofreal(u), "", 1)
		for (j = 1; j <= nk; j++) _xu_addstr(tk[n1 + j], S[rep[u], kcol[j]],
			hd[kcol[j]], 1)
		_xu_addtime(tk[n1 + nk + 1], tv, F)
		for (j = 1; j <= ns; j++) {
			lab = _xu_label(S, srep[j], st_local("labels"), nm, hd, lt, cc[ic])
			if (tos) _xu_addstr(tk[n1 + nk + 1 + j], Vs[., j], lab, 0)
			else     _xu_addnum(tk[n1 + nk + 1 + j], V[., j], lab)
		}
		_xu_finish(_xu_srange(tk, 1, n1), _xu_srange(tk, n1 + 1, n1 + nk),
			tk[n1 + nk + 1], _xu_srange(tk, n1 + nk + 2, cols(tk)),
			"wide", rr[h] - hdr, F, ng, nT, nonnum, dup, tv)
		return
	}
	/* long layout ------------------------------------------------------- */
	if (st_local("series") != "") {
		errprintf("series() requires a wide table\n")
		exit(198)
	}
	/* A year in a title above a named header is not an observation. */
	if (st_local("timevar") != "" & h) G[|1,tcol \ h,tcol|] = J(h, 1, "")
	P = _xu_perv(G[., tcol], mask, 365)
	daily = P[., 2] :== 365
	P = _xu_days(P, F)
	/* the header is the row above the first period of any frequency, or   */
	/* the row of the name of timevar() above it                           */
	Dr = selectindex(P[., 2] :< .)
	if (!rows(Dr)) {
		errprintf("no time periods found in the time column\n")
		exit(459)
	}
	if (st_local("timevar") == "" | !h) h = Dr[1] - 1
	if (F < . & F <= 12 & !any(P[., 2] :== F)) P = _xu_down(P, F)
	if (F >= .) F = _xu_mode(P[., 2])
	Dr = F < . ? selectindex(P[., 2] :== F) : J(0, 1, .)
	if (!rows(Dr)) {
		if (F < . & F <= 12 & any(P[., 2] :> 12 :& P[., 2] :< .))
			errprintf("%s periods cannot be converted to %s periods\n",
				_xu_fadj(max(select(P[., 2], P[., 2] :< .))), _xu_fadj(F))
		else errprintf("no %s periods in the time column\n", _xu_fadj(F))
		exit(459)
	}
	if (rows(Dr) < sum(P[., 2] :< .)) printf("{txt}note: %g row(s) of other " +
		"frequencies left out\n", sum(P[., 2] :< .) - rows(Dr))
	ic = J(1, 0, .)
	for (c = 1; c <= C; c++) if (c != tcol & any(G[Dr, c] :!= "")) ic = ic, c
	if (!cols(ic)) {
		errprintf("no columns besides the time column\n")
		exit(2000)
	}
	hd = J(1, cols(ic), "")
	nm = J(1, cols(ic), "")
	for (j = 1; j <= cols(ic); j++) {
		if (h) hd[j] = G[h, ic[j]]
		nm[j] = _xu_name(hd[j], "v" + strofreal(cc[ic[j]]))
	}
	nm = _xu_dedup(nm, J(1, 0, ""))
	lt = vn[ic]
	S  = G[Dr, ic]
	tv = P[Dr, 1]
	/* numeric columns (values) and text columns                            */
	isnum = J(cols(ic), 1, 0)
	X     = J(rows(Dr), cols(ic), .)
	for (j = 1; j <= cols(ic); j++) {
		X[., j]  = _xu_num(S[., j], miss)
		ne       = (S[., j] :!= "") :& !miss
		isnum[j] = sum(X[., j] :< .) >= max((1, sum(ne) / 2))
		if (isnum[j] & !tos) nonnum = nonnum + sum((X[., j] :>= .) :& ne)
	}
	if (st_local("panelvar") != "") pcol = _xu_cols(st_local("panelvar"), nm,
		hd, lt, cc[ic], "panelvar()")
	else pcol = select(_xu_seq(cols(ic)), !isnum')
	if (!cols(pcol)) pcol = J(1, 0, .)
	if (st_local("regex") != "" & cols(pcol)) {
		keep = _xu_regex(S[., pcol])
		if (st_local("encode") != "") {
			for (j = 1; j <= cols(pcol); j++) (void) _xu_regex1(S, pcol[j])
		}
		Dr = select(Dr, keep)
		S  = select(S, keep)
		X  = select(X, keep)
		tv = select(tv, keep)
		if (!rows(Dr)) {
			errprintf("no rows match regex()\n")
			exit(2000)
		}
	}
	if (st_local("panelvar") == "" & cols(pcol)) {
		kv = select(pcol, _xu_varies(S[., pcol]))
		if (!cols(kv)) kv = pcol[1]
		pcol = kv[1.._xu_prefix(S[., kv], strofreal(tv))]
	}
	/* one row per unit and period (aggregate() combines repeated rows)     */
	if (cols(pcol)) key = _xu_key(S[., pcol])
	else            key = J(rows(Dr), 1, "")
	u   = _xu_group(key :+ char(31) :+ strofreal(tv, "%12.0f"), ng)
	/* A reported total supersedes converted days only for its own key. */
	if (F <= 12 & any(daily[Dr]) & !all(daily[Dr])) {
		reported = J(ng, 1, 0)
		for (i = 1; i <= rows(Dr); i++) if (!daily[Dr[i]]) reported[u[i]] = 1
		keep = !daily[Dr] :| !reported[u, .]
		Dr = select(Dr, keep)
		S  = select(S, keep)
		X  = select(X, keep)
		tv = select(tv, keep)
		u  = select(u, keep)
	}
	rep = J(ng, 1, 0)
	for (i = 1; i <= rows(Dr); i++) if (!rep[u[i]]) rep[u[i]] = i
	dup = rows(Dr) - ng
	agg = st_local("aggregate")
	if (dup & agg != "") {
		X[rep, .] = _xu_agg(X, u, ng, agg)
		printf("{txt}note: %g repeated row(s) combined by aggregate(%s)\n",
			dup, agg)
	}
	else if (dup) printf("{txt}note: %g repeated row(s) left out; " +
		"aggregate() combines them\n", dup)
	rep = sort(rep, 1)
	S   = S[rep, .]
	X   = X[rep, .]
	tv  = tv[rep]
	N   = rows(rep)
	kcol = select(_xu_seq(cols(ic)), !_xu_in(_xu_seq(cols(ic)), pcol) :&
		!isnum')
	idx  = select(_xu_seq(cols(ic)), isnum' :& !_xu_in(_xu_seq(cols(ic)), pcol))
	if (!cols(idx)) {
		errprintf("no value columns next to the time column\n")
		exit(459)
	}
	/* whole numbers constant within the units next to varying values (e.g. */
	/* the decimals or the unit multiplier of SDMX files) are attributes    */
	if (cols(idx) > 1 & N > 2) {
		if (cols(pcol)) s = _xu_group(_xu_key(S[., pcol]), ns)
		else            s = J(N, 1, 1)
		kv = J(1, cols(idx), 0)
		for (j = 1; j <= cols(idx); j++) kv[j] = _xu_fixed(X[., idx[j]], s)
		if (any(kv) & any(!kv)) {
			printf("{txt}note: %g column(s) of whole numbers constant within " +
				"the units kept as identifiers\n", sum(kv))
			kcol = sort((kcol, select(idx, kv))', 1)'
			idx  = select(idx, !kv)
		}
	}
	if (cols(pcol) == 1) pnm = "unit"
	else pnm = cols(pcol) ? nm[pcol] : J(1, 0, "")
	knm = cols(kcol) ? nm[kcol] : J(1, 0, "")
	vnames = cols(idx) ? nm[idx] : J(1, 0, "")
	if (gen != "" & cols(idx)) vnames = cols(idx) == 1 ? gen :
		usubstr(gen :+ vnames, 1, 32)
	tn = _xu_fname(F)
	tk = _xu_dedup((pnm, knm, tn, vnames), J(1, 0, ""))
	n1 = cols(pnm)
	nk = cols(knm)
	stata("quietly clear")
	st_addobs(N)
	for (j = 1; j <= n1; j++) _xu_addstr(tk[j], S[., pcol[j]], hd[pcol[j]], 1)
	for (j = 1; j <= nk; j++) _xu_addstr(tk[n1 + j], S[., kcol[j]],
		hd[kcol[j]], 1)
	_xu_addtime(tk[n1 + nk + 1], tv, F)
	for (j = 1; j <= cols(idx); j++) {
		if (tos) _xu_addstr(tk[n1 + nk + 1 + j], S[., idx[j]], hd[idx[j]], 0)
		else     _xu_addnum(tk[n1 + nk + 1 + j], X[., idx[j]], hd[idx[j]])
	}
	(void) _xu_group(strofreal(tv, "%12.0f"), nT)
	if (cols(pcol)) (void) _xu_group(_xu_key(S[., pcol]), ng)
	else ng = 1
	_xu_finish(_xu_srange(tk, 1, n1), _xu_srange(tk, n1 + 1, n1 + nk),
		tk[n1 + nk + 1], _xu_srange(tk, n1 + nk + 2, cols(tk)),
		"long", h ? rr[h] - hdr : 0, F, ng, nT, nonnum, dup, tv)
}

real colvector _xu_regex1(string matrix S, real scalar j)
{
	string matrix T
	real colvector k
	T = S[., j]
	k = _xu_regex(T)
	S[., j] = T
	return(k)
}

real rowvector _xu_in(real rowvector a, real matrix b)
{
	real rowvector r
	real scalar i
	r = J(1, cols(a), 0)
	if (!length(b)) return(r)
	for (i = 1; i <= cols(a); i++) r[i] = anyof(b, a[i])
	return(r)
}

string scalar _xu_label(string matrix S, real scalar i, string scalar spec,
	string rowvector nm, string rowvector hd, string rowvector lt,
	real rowvector cn)
{
	real rowvector k
	string scalar l
	real scalar j
	if (spec == "") return("")
	k = _xu_cols(spec, nm, hd, lt, cn, "labels()")
	l = ""
	for (j = 1; j <= cols(k); j++) {
		if (S[i, k[j]] != "") l = l + (l != "" ? "; " : "") + S[i, k[j]]
	}
	return(l)
}

void _xu_finish(string rowvector pv, string rowvector kv, string scalar tv,
	string rowvector vv, string scalar lay, real scalar hrow, real scalar F,
	real scalar ng, real scalar nT, real scalar nonnum, real scalar dup,
	real colvector tnum)
{
	real colvector t, all
	real scalar N, j
	string scalar fmt
	if (st_local("noempty") != "" & cols(vv)) {
		all = J(st_nobs(), 1, 1)
		for (j = 1; j <= cols(vv); j++) {
			if (st_isstrvar(vv[j])) all = all :& (st_sdata(., vv[j]) :== "")
			else                   all = all :& (st_data(., vv[j]) :>= .)
		}
		if (any(all)) {
			printf("{txt}note: %g observation(s) without values dropped\n",
				sum(all))
			st_dropobsif(all)
			tnum = select(tnum, !all)
		}
	}
	N   = st_nobs()
	fmt = _xu_tfmt(F)
	t   = tnum
	/* with tstring, the order is that of the periods, not of their labels  */
	if (st_local("tstring") != "" & st_local("_xu_tord") != "") {
		(void) st_addvar("double", st_local("_xu_tord"))
		st_store(., st_local("_xu_tord"), tnum)
		st_local("_xu_sort", invtokens((pv, st_local("_xu_tord"))))
	}
	else st_local("_xu_sort", invtokens((pv, tv)))
	st_local("_xu_N",          strofreal(N))
	st_local("_xu_N_g",        strofreal(ng))
	st_local("_xu_T",          strofreal(nT))
	st_local("_xu_header",     strofreal(hrow))
	st_local("_xu_nonnumeric", strofreal(nonnum))
	st_local("_xu_duplicates", strofreal(dup))
	st_local("_xu_first",      rows(t) ? strofreal(min(t), fmt) : "")
	st_local("_xu_last",       rows(t) ? strofreal(max(t), fmt) : "")
	st_local("_xu_freq",       _xu_fadj(F))
	st_local("_xu_layout",     lay)
	st_local("_xu_varlist",    invtokens(vv))
	st_local("_xu_timevar",    tv)
	st_local("_xu_panelvar",   invtokens(pv))
	st_local("_xu_keep",       invtokens(kv))
	st_local("_xu_encoding",   st_local("enc"))
	st_local("_xu_delimiter",  st_local("dlm"))
	printf("{txt}(%s table", lay)
	if (hrow) printf(", header in row %g", hrow)
	printf(": %g unit(s), %g %s period(s)", ng, nT, _xu_fadj(F))
	if (rows(t)) printf(" %s-%s", st_local("_xu_first"), st_local("_xu_last"))
	printf(", %g variable(s), %g observations)\n", cols(vv), N)
	if (nonnum) printf("{txt}note: %g cell(s) not numeric, set to missing\n",
		nonnum)
}
end
