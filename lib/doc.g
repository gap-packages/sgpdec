#temporary solution before using AutoDoc

SgpDecDocSourceFiles := ["../PackageInfo.g",
                         "mansections.xml"];
MakeReadOnlyGVar("SgpDecDocSourceFiles");

SgpDecMakeDoc := function()
  local docdir;
  docdir := Concatenation(PackageInfo("sgpdec")[1]!.InstallationPath, "/doc");
  MakeGAPDocDoc(docdir, "main.xml", SgpDecDocSourceFiles, "SgpDec",
                "MathJax", "../../..");
  # the HTML refers to these, but they are not tracked
  CopyHTMLStyleFiles(docdir);
end;

SgpDecRunManualExamples := function()
  #to have the same output
  SizeScreen([80]);
  #to have no profile info
  #SetInfoLevel(LagrangeDecompositionInfoClass,0);
  #SetInfoLevel(HolonomyInfoClass,0);
  #SetInfoLevel(SkeletonInfoClass,0);
  RunExamples(
    ExtractExamples(
      Concatenation(PackageInfo("sgpdec")[1]!.InstallationPath,
                    "/doc"),
      "main.xml",
      SgpDecDocSourceFiles,
      "Section"),
    rec(width:=80,compareFunction:="uptowhitespace"));
end;
