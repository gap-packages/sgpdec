SetPackageInfo(rec(

PackageName := "SgpDec",

Subtitle := "Hierarchical Decompositions of Finite Groups and Semigroups",

Version := "1.3.2",

Date := "12/12/2026", # dd/mm/yyyy format
License := "GPL-2.0-or-later",

Persons := [
  rec(
    LastName      := "Egri-Nagy",
    FirstNames    := "Attila",
    IsAuthor      := true,
    IsMaintainer  := false,
    Email         := "attila@egri-nagy.hu",
    WWWHome       := "http://www.egri-nagy.hu",
    PostalAddress := Concatenation( [
                       "Akita Internationl University\n",
                       "Yuwa, Akita-City\n",
                       "010-1292\n",
                       "JAPAN" ] ),
    Place         := "Akita",
    Institution   := "AIU"
  ),
  rec(
    LastName      := "Nehaniv",
    FirstNames    := "Chrystopher L.",
    IsAuthor      := true,
    IsMaintainer  := true,
    Email         := "chrystopher.nehaniv@uwaterloo.ca",
    WWWHome       := "https://uwaterloo.ca/systems-design-engineering/profile/cnehaniv",
    PostalAddress := Concatenation( [
                       "Waterloo Algebraic Intelligence &amp; Computation Lab\n",
                       "University of Waterloo" ] ),
    Place         := "Waterloo, Canada",
    Institution   := "UW"
  ),
  rec(
    LastName      := "Mitchell",
    FirstNames    := "J. D.",
    IsAuthor      := true,
    IsMaintainer  := true,
    Email         := "jdm3@st-and.ac.uk",
    WWWHome       := "https://jdbm.me/",
    PostalAddress := Concatenation( [
                       "Mathematical Institute,",
                       " North Haugh,", " St Andrews,", " Fife,", " KY16 9SS,",
                       " Scotland"] ),
    Place         := "St Andrews",
    Institution   := "University of St Andrews"
  )
],

Status := "dev",

PackageWWWHome := "https://gap-packages.github.io/sgpdec/",
README_URL     := Concatenation(~.PackageWWWHome, "README.md"),
PackageInfoURL := Concatenation(~.PackageWWWHome, "PackageInfo.g"),
ArchiveURL     := Concatenation("https://github.com/gap-packages/sgpdec/",
                           "releases/download/v", ~.Version,
                           "/sgpdec-", ~.Version),
                   ArchiveFormats := ".tar.gz .tar.bz2",
SourceRepository := rec(
  Type := "git",
  URL := "https://github.com/gap-packages/sgpdec"
),
IssueTrackerURL := Concatenation( ~.SourceRepository.URL, "/issues" ),
AbstractHTML := "<span class=\"pkgname\">SgpDec</span> is  a <span class=\
                   \"pkgname\">GAP</span> \
                   package for hierarchical decompositions of finite \
                   permutation groups and transformation semigroups.",

PackageDoc := rec(
  BookName  := "SgpDec",
  ArchiveURLSubset := ["doc"],
  HTMLStart := "doc/chap0_mj.html",
  PDFFile   := "doc/manual.pdf",
  SixFile   := "doc/manual.six",
  LongTitle := "Hierarchical Decompositions of Finite Groups and Semigroups",
),


Dependencies := rec(
 GAP := ">= 4.12.2",
 NeededOtherPackages := [["GAPDoc", ">=1.6.6"],  #StringPrint
                   ["orb", ">=4.9.0"],
                   ["semigroups", ">=5.2.0"],
                   ["datastructures", ">=0.3.0"]
                   ],
 SuggestedOtherPackages := [],
 ExternalConditions := [ ]
),

AvailabilityTest := ReturnTrue,


TestFile := "tst/testall.g",

Keywords := ["Krohn-Rhodes Theory",
             "transformation semigroup",
             "permutation group",
             "hierarchical decomposition"],

AutoDoc := rec(
  TitlePage := rec(
    TitleComment := Concatenation([
      "Hierarchical composition and decomposition of finite permutation ",
      "groups and transformation semigroups." ]),
    Abstract := Concatenation([
      "This package for &GAP; 4.12.2 or later contains implementations ",
      "of hierarchical decompositions of transformation semigroups ",
      "(Krohn-Rhodes theory) ",
      "and permutation groups. Cascade products (substructures of the ",
      "wreath product) can be constructed by explicitly giving the ",
      "dependency functions between the components or can be obtained by ",
      "the decomposition algorithms (holonomy for semigroups and ",
      "Lagrange-Frobenius decomposition for groups).\n",
      "The package also implements essential and generalized critical ",
      "dependency searches for lower bounds on Krohn-Rhodes complexity, ",
      "with certified witnesses and optional orbit-based algorithms.\n",
      "<P/>\n",
      "To get a quick impression about what &SgpDec; is capable of, ",
      "reading <Ref Chap=\"ch:basic\" Style=\"Text\"/> or the paper ",
      "<Cite Key=\"sgpdec\"/> could be useful. To see &SgpDec; in action, ",
      "please check <Cite Key=\"rsta\"/>.\n",
      "<P/>\n",
      "This documentation does not contain rigorous definitions of the ",
      "used mathematical concepts, however the references point to easily ",
      "accessible preprints that describe the constructions in detail. ",
      "Those papers also provide an extensive list of related monographs ",
      "and research papers." ]),
    Copyright := Concatenation([
      "&copyright; 2008-2026 Attila Egri-Nagy, Chrystopher L. Nehaniv, ",
      "James Mitchell.<P/>\n",
      "&SgpDec; is free software; you can redistribute it and/or modify it ",
      "under the terms of the <URL Text=\"GNU General Public License\">",
      "https://www.fsf.org/licenses/gpl.html</URL> as published by the Free ",
      "Software Foundation; either version 2 of the License, or (at your ",
      "option) any later version." ]),
  ),
),

));
