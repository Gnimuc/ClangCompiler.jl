# NestedNameSpecifier
#
# Since LLVM 21 a specifier is a one-word value rather than a node in a chain, and the empty
# specifier is one of its values: a NULL handle, whose kind is `CXNestedNameSpecifierKind_Null`.
# `getKind` therefore takes the NULL handle where every other wrapper here refuses it.
"""
    getKind(x::NestedNameSpecifier) -> CXNestedNameSpecifierKind
Return which kind of component `x` ends in; `CXNestedNameSpecifierKind_Null` for the empty
specifier, which is what an accessor returns for a name written without a qualifier.
"""
getKind(x::NestedNameSpecifier) = clang_NestedNameSpecifier_getKind(x)

"""
    getAsNamespaceAndPrefix(x::NestedNameSpecifier) -> Tuple{NamespaceBaseDecl,NestedNameSpecifier}
Return the namespace (or namespace alias) `x` ends in, and the specifier written before it —
empty when `x` has no prefix. `x` must be of kind `CXNestedNameSpecifierKind_Namespace`.
"""
function getAsNamespaceAndPrefix(x::NestedNameSpecifier)
    @check_ptrs x
    @assert getKind(x) == CXNestedNameSpecifierKind_Namespace "the specifier does not end in a namespace"
    prefix = Ref{CXNestedNameSpecifier}(C_NULL)
    ns = clang_NestedNameSpecifier_getAsNamespaceAndPrefix(x, prefix)
    return NamespaceBaseDecl(ns), NestedNameSpecifier(prefix[])
end

"""
    getAsMicrosoftSuper(x::NestedNameSpecifier) -> CXXRecordDecl
Return the class whose bases a Microsoft `__super::` names. `x` must be of kind
`CXNestedNameSpecifierKind_MicrosoftSuper`.
"""
function getAsMicrosoftSuper(x::NestedNameSpecifier)
    @check_ptrs x
    @assert getKind(x) == CXNestedNameSpecifierKind_MicrosoftSuper "the specifier is not `__super`"
    return CXXRecordDecl(clang_NestedNameSpecifier_getAsMicrosoftSuper(x))
end

function getAsRecordDecl(x::NestedNameSpecifier)
    @check_ptrs x
    return CXXRecordDecl(clang_NestedNameSpecifier_getAsRecordDecl(x))
end

"""
    getAsType(x::NestedNameSpecifier) -> Type_
Return the type `x` ends in; whatever was written before it is that type's own prefix, see
[`getPrefix`](@ref). `x` must be of kind `CXNestedNameSpecifierKind_Type`.
"""
function getAsType(x::NestedNameSpecifier)
    @check_ptrs x
    @assert getKind(x) == CXNestedNameSpecifierKind_Type "the specifier does not end in a type"
    return Type_(clang_NestedNameSpecifier_getAsType(x))
end

"""
    getCanonical(x::NestedNameSpecifier) -> NestedNameSpecifier
Return the canonical specifier naming the same scope: aliases and sugar looked through.
"""
function getCanonical(x::NestedNameSpecifier)
    @check_ptrs x
    return NestedNameSpecifier(clang_NestedNameSpecifier_getCanonical(x))
end

function isCanonical(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_isCanonical(x)
end

"""
    isFullyQualified(x::NestedNameSpecifier) -> Bool
Return whether the specifier was written from the global scope, with a leading `::`.
"""
function isFullyQualified(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_isFullyQualified(x)
end

function isDependent(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_isDependent(x)
end

function isInstantiationDependent(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_isInstantiationDependent(x)
end

function containsUnexpandedParameterPack(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_containsUnexpandedParameterPack(x)
end

function containsErrors(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_containsErrors(x)
end

function dump(x::NestedNameSpecifier)
    @check_ptrs x
    return clang_NestedNameSpecifier_dump(x)
end

function getName(x::NestedNameSpecifier)
    @check_ptrs x
    return get_string(clang_NestedNameSpecifier_getName(x))
end

# NestedNameSpecifier (the builders)
"""
    getGlobal(::Type{NestedNameSpecifier}) -> NestedNameSpecifier
The specifier naming the global scope, a leading `::`.
"""
getGlobal(::Type{NestedNameSpecifier}) = NestedNameSpecifier(clang_NestedNameSpecifier_getGlobal())

"""
    NestedNameSpecifier(ty::AbstractType) -> NestedNameSpecifier
The specifier ending in the type `ty`. What precedes it is `ty`'s own prefix.
"""
function NestedNameSpecifier(ty::AbstractType)
    @check_ptrs ty
    return NestedNameSpecifier(clang_NestedNameSpecifier_createFromType(ty))
end

"""
    NestedNameSpecifier(ctx::ASTContext, ns::AbstractNamespaceBaseDecl, prefix::NestedNameSpecifier) -> NestedNameSpecifier
The specifier that appends the namespace or namespace alias `ns` to `prefix`, whose storage is
in `ctx`'s arena. A NULL-pointer `prefix` is the empty specifier, and so no prefix at all.
"""
function NestedNameSpecifier(ctx::ASTContext, ns::AbstractNamespaceBaseDecl, prefix::NestedNameSpecifier)
    @check_ptrs ctx ns
    return NestedNameSpecifier(clang_NestedNameSpecifier_createFromNamespace(ctx, ns, prefix))
end

"""
    NestedNameSpecifier(rd::AbstractCXXRecordDecl) -> NestedNameSpecifier
The specifier naming the Microsoft `__super` scope of `rd`.
"""
function NestedNameSpecifier(rd::AbstractCXXRecordDecl)
    @check_ptrs rd
    return NestedNameSpecifier(clang_NestedNameSpecifier_createFromMicrosoftSuper(rd))
end

# NestedNameSpecifierLoc
"""
    hasQualifier(x::AbstractNestedNameSpecifierLoc) -> Bool
Return whether this location describes a written nested-name-specifier at all. An empty
location — what a `getQualifierLoc` accessor hands back for an unqualified name — is a legal
value rather than a NULL handle, so this is the guard for the component accessors below.
"""
function hasQualifier(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    return clang_NestedNameSpecifierLoc_hasQualifier(x)
end

"""
    getNestedNameSpecifier(x::AbstractNestedNameSpecifierLoc) -> NestedNameSpecifier
Return the specifier this location describes, stripped of its source locations. The pointer
is NULL exactly when `hasQualifier(x)` is false.
"""
function getNestedNameSpecifier(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    return NestedNameSpecifier(clang_NestedNameSpecifierLoc_getNestedNameSpecifier(x))
end

"""
    getSourceRange(x::AbstractNestedNameSpecifierLoc) -> SourceRange
Return the extent of the whole specifier, prefix included — for `::std::vector<int>::`, from
the leading `::` to the last `::`. An empty location yields an invalid range.
"""
function getSourceRange(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    r = clang_NestedNameSpecifierLoc_getSourceRange(x)
    return SourceRange(SourceLocation(r.B), SourceLocation(r.E))
end

"""
    getLocalSourceRange(x::AbstractNestedNameSpecifierLoc) -> SourceRange
Return the extent of just the last component, prefix excluded — for `::std::vector<int>::`,
from `vector` to the last `::`. `x` must be non-empty: an empty location has no component.
"""
function getLocalSourceRange(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    @assert hasQualifier(x) "an empty nested-name-specifier location has no last component"
    r = clang_NestedNameSpecifierLoc_getLocalSourceRange(x)
    return SourceRange(SourceLocation(r.B), SourceLocation(r.E))
end

"""
    getBeginLoc(x::AbstractNestedNameSpecifierLoc) -> SourceLocation
Return the start of `getSourceRange(x)`; invalid for an empty location.
"""
function getBeginLoc(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    return SourceLocation(clang_NestedNameSpecifierLoc_getBeginLoc(x))
end

"""
    getEndLoc(x::AbstractNestedNameSpecifierLoc) -> SourceLocation
Return the end of `getSourceRange(x)`; invalid for an empty location.
"""
function getEndLoc(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    return SourceLocation(clang_NestedNameSpecifierLoc_getEndLoc(x))
end

"""
    getLocalBeginLoc(x::AbstractNestedNameSpecifierLoc) -> SourceLocation
Return the start of `getLocalSourceRange(x)`. `x` must be non-empty.
"""
function getLocalBeginLoc(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    @assert hasQualifier(x) "an empty nested-name-specifier location has no last component"
    return SourceLocation(clang_NestedNameSpecifierLoc_getLocalBeginLoc(x))
end

"""
    getLocalEndLoc(x::AbstractNestedNameSpecifierLoc) -> SourceLocation
Return the end of `getLocalSourceRange(x)`. `x` must be non-empty.
"""
function getLocalEndLoc(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    @assert hasQualifier(x) "an empty nested-name-specifier location has no last component"
    return SourceLocation(clang_NestedNameSpecifierLoc_getLocalEndLoc(x))
end

"""
    castAsNamespaceAndPrefix(x::AbstractNestedNameSpecifierLoc) -> Tuple{NamespaceBaseDecl,NestedNameSpecifierLoc}
Return the namespace (or namespace alias) `x` ends in, and the location of everything written
before it — empty when there is nothing, so a walk guarded by `hasQualifier` terminates. `x`'s
specifier must be of kind `CXNestedNameSpecifierKind_Namespace`.
The prefix is allocated and one should call `dispose` to release the resources after using it.
"""
function castAsNamespaceAndPrefix(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    @assert getKind(getNestedNameSpecifier(x)) == CXNestedNameSpecifierKind_Namespace "the qualifier does not end in a namespace"
    prefix = Ref{CXNestedNameSpecifierLoc}(C_NULL)
    ns = clang_NestedNameSpecifierLoc_castAsNamespaceAndPrefix(x, prefix)
    return NamespaceBaseDecl(ns), NestedNameSpecifierLoc(prefix[])
end

"""
    castAsTypeLoc(x::AbstractNestedNameSpecifierLoc) -> TypeLoc
Return the written type `x` ends in, with its own source locations; what was written before it
is that type's own prefix, see [`getPrefix`](@ref). `x`'s specifier must be of kind
`CXNestedNameSpecifierKind_Type`.
This function allocates and one should call `dispose` to release the resources after using
this object.
"""
function castAsTypeLoc(x::AbstractNestedNameSpecifierLoc)
    @check_ptrs x
    @assert getKind(getNestedNameSpecifier(x)) == CXNestedNameSpecifierKind_Type "the qualifier does not end in a type"
    return TypeLoc(clang_NestedNameSpecifierLoc_castAsTypeLoc(x))
end

dispose(x::AbstractNestedNameSpecifierLoc) = clang_NestedNameSpecifierLoc_dispose(x)
