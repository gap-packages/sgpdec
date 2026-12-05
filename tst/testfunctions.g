#this gives some readable titles
SgpDecTestInstall := function()
local tstdir, test, tests;
  tstdir := Concatenation(PackageInfo("sgpdec")[1]!.InstallationPath, "/tst/");
  # the manual examples extracted by AutoDoc, their number varies
  tests := Filtered(DirectoryContents(tstdir),
                    name -> StartsWith(name, "sgpdec") and EndsWith(name, ".tst"));
  Sort(tests);
  for test in
      ["emulation",
       "surmorphism",
       "statecong",
       "relmorph",
       "hashmaprel",
       "acn",
       "lowerbound",
       "disjointuniongroup",
       "WeakControlWords",
       "wreath",
       "cascade",
       "depfunc",
       "fl",
       "fl_coordinates",
       "documented_utilities",
       "skeleton",
       "holonomy",
       "cartesianenum",
       "viz",
       "straightword"
      ] do
    Add(tests, Concatenation(test, ".tst"));
  od;

  for test in tests do
    Test(Concatenation(tstdir, test),
         rec(compareFunction := "uptowhitespace",
             showProgess:=true));;
  od;
end;
MakeReadOnlyGlobal("SgpDecTestInstall");

#this version provides memory consumption information
SgpDecTestInstall2 := function()
  Read(Concatenation(PackageInfo("sgpdec")[1]!.InstallationPath,
                     "/tst/testall.g"));
end;

