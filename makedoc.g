# Build the manual for this checkout, not another installed SgpDec version.
if IsBound(GAPInfo.SystemEnvironment.SGPDEC_DOC_PACKAGE_PATH) then
  SetPackagePath("sgpdec", GAPInfo.SystemEnvironment.SGPDEC_DOC_PACKAGE_PATH);
elif IsExistingFile("PackageInfo.g") then
  SetPackagePath("sgpdec", Filename(DirectoryCurrent(), ""));
fi;
if LoadPackage("sgpdec") <> true then
  DisplayPackageLoadingLog(PACKAGE_DEBUG);
  Error("Cannot load SgpDec; check its installation and dependencies");
fi;
SgpDecMakeDoc();
