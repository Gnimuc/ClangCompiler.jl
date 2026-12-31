#ifndef LLVM_CLANG_C_EXTRA_CXNESTEDNAMESPECIFIER_H
#define LLVM_CLANG_C_EXTRA_CXNESTEDNAMESPECIFIER_H

#include "clang-ex/CXTypes.h"
#include "clang-c/CXString.h"
#include "clang-c/ExternC.h"
#include "clang-c/Platform.h"

LLVM_CLANG_C_EXTERN_C_BEGIN

// A clang::NestedNameSpecifier is a one-word tagged value, not an object with an address:
// the handle is its opaque encoding (NestedNameSpecifier::getAsVoidPointer, MARSHALLING.md
// section 9), never something to dereference. The NULL handle is the empty specifier, which
// is what an unqualified name carries and a legal argument to every function here that
// states no precondition.

// Mirrors clang::NestedNameSpecifier::Kind, in declaration order; CXEnumSync.cpp proves
// value-for-value equality.
typedef enum CXNestedNameSpecifierKind {
  CXNestedNameSpecifierKind_Null,
  CXNestedNameSpecifierKind_Global,
  CXNestedNameSpecifierKind_Type,
  CXNestedNameSpecifierKind_Namespace,
  CXNestedNameSpecifierKind_MicrosoftSuper
} CXNestedNameSpecifierKind;

CXNestedNameSpecifierKind clang_NestedNameSpecifier_getKind(CXNestedNameSpecifier NNS);

// The getAs* accessors return BORROWED pointers (AST-owned); never dispose. They read the
// tagged payload unchecked, so each is defined for one kind only.

// The namespace (or namespace alias) this specifier names, with everything before it in
// *Prefix (NULL when it is the first component).
// PRECONDITION: getKind(NNS) == Namespace.
CXNamespaceBaseDecl
clang_NestedNameSpecifier_getAsNamespaceAndPrefix(CXNestedNameSpecifier NNS,
                                                  CXNestedNameSpecifier *Prefix);

// PRECONDITION: getKind(NNS) == MicrosoftSuper.
CXCXXRecordDecl clang_NestedNameSpecifier_getAsMicrosoftSuper(CXNestedNameSpecifier NNS);

// Total: NULL for a specifier that names no class.
CXCXXRecordDecl clang_NestedNameSpecifier_getAsRecordDecl(CXNestedNameSpecifier NNS);

// The type carries its own qualifier: for `N::S::` this is the type spelled `N::S`, and
// the prefix `N::` is reached through it rather than through the specifier.
// PRECONDITION: getKind(NNS) == Type.
CXType_ clang_NestedNameSpecifier_getAsType(CXNestedNameSpecifier NNS);

CXNestedNameSpecifier clang_NestedNameSpecifier_getCanonical(CXNestedNameSpecifier NNS);

bool clang_NestedNameSpecifier_isCanonical(CXNestedNameSpecifier NNS);

// Whether the specifier starts with `::`.
bool clang_NestedNameSpecifier_isFullyQualified(CXNestedNameSpecifier NNS);

bool clang_NestedNameSpecifier_isDependent(CXNestedNameSpecifier NNS);

bool clang_NestedNameSpecifier_isInstantiationDependent(CXNestedNameSpecifier NNS);

bool clang_NestedNameSpecifier_containsUnexpandedParameterPack(CXNestedNameSpecifier NNS);

bool clang_NestedNameSpecifier_containsErrors(CXNestedNameSpecifier NNS);

void clang_NestedNameSpecifier_dump(CXNestedNameSpecifier NNS);

CXString clang_NestedNameSpecifier_getName(CXNestedNameSpecifier NNS);

// The builders. Nothing is owned by the caller: a multi-component namespace specifier is
// interned in Ctx's arena, and every other one is encoded in the handle itself.
CXNestedNameSpecifier clang_NestedNameSpecifier_getGlobal(void);

// T must be non-NULL.
CXNestedNameSpecifier clang_NestedNameSpecifier_createFromType(CXType_ T);

// PRECONDITION: Namespace is non-NULL, and Prefix is empty, Global or Namespace -- a
// namespace cannot be nested in a type.
CXNestedNameSpecifier clang_NestedNameSpecifier_createFromNamespace(
    CXASTContext Ctx, CXNamespaceBaseDecl Namespace, CXNestedNameSpecifier Prefix);

// Microsoft's `__super::` inside the class RD, which must be non-NULL.
CXNestedNameSpecifier
clang_NestedNameSpecifier_createFromMicrosoftSuper(CXCXXRecordDecl RD);

// NestedNameSpecifierLoc
// A NestedNameSpecifierLoc pairs a NestedNameSpecifier with the source location of
// every component that was written (`::std::vector<int>::`). It is a small by-value
// object - specifier value plus an opaque location buffer - with no pointer form of
// its own, so it crosses heap-boxed exactly like CXTypeLoc (MARSHALLING.md section 9):
// every CXNestedNameSpecifierLoc produced here or by a getQualifierLoc accessor is
// OWNED and must be released with clang_NestedNameSpecifierLoc_dispose. An empty box
// (hasQualifier false) is what an unqualified name yields; it is a legal value, not a
// NULL handle, and only the "last component" accessors reject it.
bool clang_NestedNameSpecifierLoc_hasQualifier(CXNestedNameSpecifierLoc NNSL);

// The specifier this location describes - the same value the matching getQualifier
// accessor returns, NULL for an empty box.
CXNestedNameSpecifier
clang_NestedNameSpecifierLoc_getNestedNameSpecifier(CXNestedNameSpecifierLoc NNSL);

// The extent of the whole specifier, prefix included. An empty box yields an invalid
// range rather than crashing.
CXSourceRange_ clang_NestedNameSpecifierLoc_getSourceRange(CXNestedNameSpecifierLoc NNSL);

// The extent of just the last component, prefix excluded.
// PRECONDITION: hasQualifier(NNSL) - an empty location has no last component; the
// Julia wrapper restates this as an @assert.
CXSourceRange_
clang_NestedNameSpecifierLoc_getLocalSourceRange(CXNestedNameSpecifierLoc NNSL);

// The endpoints of getSourceRange; both invalid for an empty box.
CXSourceLocation_ clang_NestedNameSpecifierLoc_getBeginLoc(CXNestedNameSpecifierLoc NNSL);

CXSourceLocation_ clang_NestedNameSpecifierLoc_getEndLoc(CXNestedNameSpecifierLoc NNSL);

// The endpoints of getLocalSourceRange; same PRECONDITION as that function.
CXSourceLocation_
clang_NestedNameSpecifierLoc_getLocalBeginLoc(CXNestedNameSpecifierLoc NNSL);

CXSourceLocation_
clang_NestedNameSpecifierLoc_getLocalEndLoc(CXNestedNameSpecifierLoc NNSL);

// The namespace named by the last component, with everything before it as a NEW box in
// *Prefix; release that with clang_NestedNameSpecifierLoc_dispose. The prefix of a first
// component is an empty box, so a walk guarded by the kind terminates.
// PRECONDITION: clang_NestedNameSpecifier_getKind of the specifier is Namespace.
CXNamespaceBaseDecl
clang_NestedNameSpecifierLoc_castAsNamespaceAndPrefix(CXNestedNameSpecifierLoc NNSL,
                                                      CXNestedNameSpecifierLoc *Prefix);

// The written type of the last component, as a NEW CXTypeLoc box; release it with
// clang_TypeLoc_dispose. Any qualifier in front of the type is part of this TypeLoc.
// PRECONDITION: clang_NestedNameSpecifier_getKind of the specifier is Type.
CXTypeLoc clang_NestedNameSpecifierLoc_castAsTypeLoc(CXNestedNameSpecifierLoc NNSL);

void clang_NestedNameSpecifierLoc_dispose(CXNestedNameSpecifierLoc NNSL);

LLVM_CLANG_C_EXTERN_C_END

#endif