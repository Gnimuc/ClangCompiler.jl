# Attr
function getKind(x::AbstractAttr)
    @check_ptrs x
    return clang_Attr_getKind(x)
end

# The attribute's source spelling (e.g. "aligned"); borrowed clang-owned storage.
function getSpelling(x::AbstractAttr)
    @check_ptrs x
    return unsafe_string(clang_Attr_getSpelling(x))
end

function getRange(x::AbstractAttr)
    @check_ptrs x
    r = clang_Attr_getRange(x)
    return SourceRange(SourceLocation(r.B), SourceLocation(r.E))
end

function getLocation(x::AbstractAttr)
    @check_ptrs x
    return SourceLocation(clang_Attr_getLocation(x))
end

function isImplicit(x::AbstractAttr)
    @check_ptrs x
    return clang_Attr_isImplicit(x)
end

function isInherited(x::AbstractAttr)
    @check_ptrs x
    return clang_Attr_isInherited(x)
end

function isPackExpansion(x::AbstractAttr)
    @check_ptrs x
    return clang_Attr_isPackExpansion(x)
end

# Attr Cast — one checked cast and one predicate per attribute
# class (NULL carrier when the attribute is another class; dyn_cast_or_null
# semantics). Generated from AttrList.inc into src/clang/api/AST/AttrWrappers.jl.
include("AttrWrappers.jl")

# Per-attribute payload accessors (Clang class order). Attribute classes are
# leaves, so the concrete carrier IS the level of the declaring class — the
# receivers below are exactly as tight as the two-invariant rule requires.

# AlignedAttr
"""
    getAlignment(x::AlignedAttr, ctx::ASTContext) -> UInt32
The alignment in bits, resolving either payload form (expression or type).
"""
function getAlignment(x::AlignedAttr, ctx::ASTContext)
    @check_ptrs x ctx
    return clang_AlignedAttr_getAlignment(x, ctx)
end

function isAlignmentExpr(x::AlignedAttr)
    @check_ptrs x
    return clang_AlignedAttr_isAlignmentExpr(x)
end

function getAlignmentExpr(x::AlignedAttr)
    @check_ptrs x
    @assert isAlignmentExpr(x) "the alignment payload is a type, not an expression"
    return Expr_(clang_AlignedAttr_getAlignmentExpr(x))
end

# AnnotateAttr
function getAnnotation(x::AnnotateAttr)
    @check_ptrs x
    return get_string(clang_AnnotateAttr_getAnnotation(x))
end

function args_size(x::AnnotateAttr)
    @check_ptrs x
    return clang_AnnotateAttr_args_size(x)
end

# AsmLabelAttr
function getLabel(x::AsmLabelAttr)
    @check_ptrs x
    return get_string(clang_AsmLabelAttr_getLabel(x))
end

# AvailabilityAttr
function getPlatform(x::AvailabilityAttr)
    @check_ptrs x
    return IdentifierInfo(clang_AvailabilityAttr_getPlatform(x))
end

"""
    getIntroduced(x::AvailabilityAttr) -> Union{Nothing,NTuple{3,UInt32}}
The `(major, minor, subminor)` platform version the declaration was introduced in, or
`nothing` when the attribute names none. Absent minor / subminor components are reported
as `0`, the same convention [`getVersionIntroduced`](@ref) uses.
"""
function getIntroduced(x::AvailabilityAttr)
    @check_ptrs x
    major, minor, subminor = Ref{Cuint}(0), Ref{Cuint}(0), Ref{Cuint}(0)
    clang_AvailabilityAttr_getIntroduced(x, major, minor, subminor) || return nothing
    return (major[], minor[], subminor[])
end

"""
    getDeprecated(x::AvailabilityAttr) -> Union{Nothing,NTuple{3,UInt32}}
The version the declaration was deprecated in, in the shape [`getIntroduced`](@ref) returns.
"""
function getDeprecated(x::AvailabilityAttr)
    @check_ptrs x
    major, minor, subminor = Ref{Cuint}(0), Ref{Cuint}(0), Ref{Cuint}(0)
    clang_AvailabilityAttr_getDeprecated(x, major, minor, subminor) || return nothing
    return (major[], minor[], subminor[])
end

"""
    getObsoleted(x::AvailabilityAttr) -> Union{Nothing,NTuple{3,UInt32}}
The version the declaration was removed in, in the shape [`getIntroduced`](@ref) returns.
"""
function getObsoleted(x::AvailabilityAttr)
    @check_ptrs x
    major, minor, subminor = Ref{Cuint}(0), Ref{Cuint}(0), Ref{Cuint}(0)
    clang_AvailabilityAttr_getObsoleted(x, major, minor, subminor) || return nothing
    return (major[], minor[], subminor[])
end

function getUnavailable(x::AvailabilityAttr)
    @check_ptrs x
    return clang_AvailabilityAttr_getUnavailable(x)
end

function getMessage(x::AvailabilityAttr)
    @check_ptrs x
    return get_string(clang_AvailabilityAttr_getMessage(x))
end

function getStrict(x::AvailabilityAttr)
    @check_ptrs x
    return clang_AvailabilityAttr_getStrict(x)
end

function getReplacement(x::AvailabilityAttr)
    @check_ptrs x
    return get_string(clang_AvailabilityAttr_getReplacement(x))
end

function getPriority(x::AvailabilityAttr)
    @check_ptrs x
    return clang_AvailabilityAttr_getPriority(x)
end

# CleanupAttr
function getFunctionDecl(x::CleanupAttr)
    @check_ptrs x
    return FunctionDecl(clang_CleanupAttr_getFunctionDecl(x))
end

# ConstructorAttr
"""
    getPriority(x::ConstructorAttr) -> Expr_
Return the priority as written; a NULL handle for a bare `constructor` attribute.
"""
function getPriority(x::ConstructorAttr)
    @check_ptrs x
    return Expr_(clang_ConstructorAttr_getPriority(x))
end

# DeprecatedAttr
function getMessage(x::DeprecatedAttr)
    @check_ptrs x
    return get_string(clang_DeprecatedAttr_getMessage(x))
end

function getReplacement(x::DeprecatedAttr)
    @check_ptrs x
    return get_string(clang_DeprecatedAttr_getReplacement(x))
end

# DestructorAttr
"""
    getPriority(x::DestructorAttr) -> Expr_
Return the priority as written; a NULL handle for a bare `destructor` attribute.
"""
function getPriority(x::DestructorAttr)
    @check_ptrs x
    return Expr_(clang_DestructorAttr_getPriority(x))
end

# FormatAttr
function getType(x::FormatAttr)
    @check_ptrs x
    return IdentifierInfo(clang_FormatAttr_getType(x))
end

function getFormatIdx(x::FormatAttr)
    @check_ptrs x
    return clang_FormatAttr_getFormatIdx(x)
end

function getFirstArg(x::FormatAttr)
    @check_ptrs x
    return clang_FormatAttr_getFirstArg(x)
end

# MaxFieldAlignmentAttr
"""
    getAlignment(x::MaxFieldAlignmentAttr) -> UInt32
The `n` of `#pragma pack(n)`, in bits — so `#pragma pack(1)` reports `8`.
"""
function getAlignment(x::MaxFieldAlignmentAttr)
    @check_ptrs x
    return clang_MaxFieldAlignmentAttr_getAlignment(x)
end

# NonNullAttr
function args_size(x::NonNullAttr)
    @check_ptrs x
    return clang_NonNullAttr_args_size(x)
end

"""
    isNonNull(x::NonNullAttr, idx::Integer) -> Bool
Whether the zero-origin AST parameter index `idx` is covered by this attribute
(a bare `nonnull` with no argument list covers every pointer parameter).
"""
function isNonNull(x::NonNullAttr, idx::Integer)
    @check_ptrs x
    return clang_NonNullAttr_isNonNull(x, idx)
end

# SectionAttr
function getName(x::SectionAttr)
    @check_ptrs x
    return get_string(clang_SectionAttr_getName(x))
end

# TLSModelAttr
function getModel(x::TLSModelAttr)
    @check_ptrs x
    return get_string(clang_TLSModelAttr_getModel(x))
end

# UnavailableAttr
function getMessage(x::UnavailableAttr)
    @check_ptrs x
    return get_string(clang_UnavailableAttr_getMessage(x))
end

# VisibilityAttr
function getVisibility(x::VisibilityAttr)
    @check_ptrs x
    return clang_VisibilityAttr_getVisibility(x)
end

# WarnUnusedResultAttr
function getMessage(x::WarnUnusedResultAttr)
    @check_ptrs x
    return get_string(clang_WarnUnusedResultAttr_getMessage(x))
end
