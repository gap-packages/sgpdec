#############################################################################
##
## cascadegroup.gd           SgpDec package
##
## Copyright (C) 2008-2021
##
## Attila Egri-Nagy, Chrystopher L. Nehaniv, James D. Mitchell
##
## Groups built as cascade products.
##

DeclareSynonym("IsCascadeGroup", IsGroup and IsPermCascadeCollection);

#full cascade group
DeclareProperty("IsFullCascadeGroup", IsCascadeGroup and IsFullCascadeProduct);
DeclareSynonym("IsGroupWreathProduct", IsFullCascadeGroup);
DeclareGlobalFunction("FullCascadeGroup");
DeclareSynonym("GroupWreathProduct", FullCascadeGroup);

# not yet implemented  - CascadeSemigroup can be used with permutation groups,
# it seems that we had no need to distinguish the type of cascade groups
DeclareGlobalFunction("CascadeGroup");
