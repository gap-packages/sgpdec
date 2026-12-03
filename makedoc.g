#############################################################################
##
##  makedoc.g
##
##  Builds the package documentation with AutoDoc/GAPDoc.
##
#############################################################################

# AutoDoc 2025.12.19 predefines the VERSION entity used by the title page.
if fail = LoadPackage("AutoDoc", ">= 2025.12.19") then
    Error("AutoDoc 2025.12.19 or newer is required");
fi;

# Run this from the package's root directory: gap makedoc.g
AutoDoc(rec(
    gapdoc := rec(
        main := "main",
        files := ["doc/mansections.xml"],
        gap_root_relative_path := true,
    ),
    extract_examples := true,
    scaffold := rec(
        includes := [
            "install.xml",
            "basic.xml",
            "depfunc.xml",
            "cascade.xml",
            "fl.xml",
            "essential-dependency.xml",
            "holonomy.xml",
            "additional-api.xml",
        ],
        bib := "SGPDECbib.xml",
    ),
));

QuitGap();
