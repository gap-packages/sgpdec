#############################################################################
##
## lowerbound.gd           SgpDec package
##
## Copyright (C) 2023
##
## Thomas Gao, Chrystopher L. Nehaniv
##
## Checks essential dependency for Rhodes–Tilson complexity lower bound.
##

DeclareGlobalFunction("IdempotentsForSubset");
DeclareGlobalFunction("EssentialDependencyGroup");
DeclareGlobalFunction("MaxChainOfEssentialDependency");

# Level 0: no progress; level 1: new certified bounds and witnesses;
# level 2: preparation, test-count heartbeats, and timings as well.
DeclareInfoClass("InfoEssentialDependency");
DeclareGlobalFunction("MaxChainOfEssentialDependencyWithProgress");

# Derets--Nehaniv critical dependency and chain search.
DeclareGlobalFunction("CriticalDependencyGroup");
DeclareGlobalFunction("MaxChainCriticalDependencies");
DeclareGlobalFunction("MaxChainCriticalDependenciesWithProgress");
