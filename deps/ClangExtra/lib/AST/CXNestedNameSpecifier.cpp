#include "clang-ex/AST/CXNestedNameSpecifier.h"
#include "utils.h"
#include "clang/AST/NestedNameSpecifier.h"
#include "clang/AST/PrettyPrinter.h"
#include "clang/Basic/LangOptions.h"
#include "llvm/Support/raw_ostream.h"
#include "clang/AST/ASTContext.h"
#include "clang/AST/DeclCXX.h"
#include "clang/AST/TypeLoc.h"

// clang::NestedNameSpecifier is a one-word tagged value, so it crosses as its opaque
// encoding -- the getAsVoidPointer/getFromVoidPointer pair -- rather than by address.
CXNestedNameSpecifierKind clang_NestedNameSpecifier_getKind(CXNestedNameSpecifier NNS) {
  return static_cast<CXNestedNameSpecifierKind>(
      clang::NestedNameSpecifier::getFromVoidPointer(NNS).getKind());
}

CXNamespaceBaseDecl
clang_NestedNameSpecifier_getAsNamespaceAndPrefix(CXNestedNameSpecifier NNS,
                                                  CXNestedNameSpecifier *Prefix) {
  clang::NamespaceAndPrefix NP =
      clang::NestedNameSpecifier::getFromVoidPointer(NNS).getAsNamespaceAndPrefix();
  *Prefix = reinterpret_cast<CXNestedNameSpecifier>(NP.Prefix.getAsVoidPointer());
  return reinterpret_cast<CXNamespaceBaseDecl>(
      const_cast<clang::NamespaceBaseDecl *>(NP.Namespace));
}

CXCXXRecordDecl clang_NestedNameSpecifier_getAsMicrosoftSuper(CXNestedNameSpecifier NNS) {
  return reinterpret_cast<CXCXXRecordDecl>(
      clang::NestedNameSpecifier::getFromVoidPointer(NNS).getAsMicrosoftSuper());
}

CXCXXRecordDecl clang_NestedNameSpecifier_getAsRecordDecl(CXNestedNameSpecifier NNS) {
  return reinterpret_cast<CXCXXRecordDecl>(
      clang::NestedNameSpecifier::getFromVoidPointer(NNS).getAsRecordDecl());
}

CXType_ clang_NestedNameSpecifier_getAsType(CXNestedNameSpecifier NNS) {
  return reinterpret_cast<CXType_>(const_cast<clang::Type *>(
      clang::NestedNameSpecifier::getFromVoidPointer(NNS).getAsType()));
}

CXNestedNameSpecifier clang_NestedNameSpecifier_getCanonical(CXNestedNameSpecifier NNS) {
  return reinterpret_cast<CXNestedNameSpecifier>(
      clang::NestedNameSpecifier::getFromVoidPointer(NNS)
          .getCanonical()
          .getAsVoidPointer());
}

bool clang_NestedNameSpecifier_isCanonical(CXNestedNameSpecifier NNS) {
  return clang::NestedNameSpecifier::getFromVoidPointer(NNS).isCanonical();
}

bool clang_NestedNameSpecifier_isFullyQualified(CXNestedNameSpecifier NNS) {
  return clang::NestedNameSpecifier::getFromVoidPointer(NNS).isFullyQualified();
}

bool clang_NestedNameSpecifier_isDependent(CXNestedNameSpecifier NNS) {
  return clang::NestedNameSpecifier::getFromVoidPointer(NNS).isDependent();
}

bool clang_NestedNameSpecifier_isInstantiationDependent(CXNestedNameSpecifier NNS) {
  return clang::NestedNameSpecifier::getFromVoidPointer(NNS).isInstantiationDependent();
}

bool clang_NestedNameSpecifier_containsUnexpandedParameterPack(CXNestedNameSpecifier NNS) {
  return clang::NestedNameSpecifier::getFromVoidPointer(NNS)
      .containsUnexpandedParameterPack();
}

bool clang_NestedNameSpecifier_containsErrors(CXNestedNameSpecifier NNS) {
  return clang::NestedNameSpecifier::getFromVoidPointer(NNS).containsErrors();
}

void clang_NestedNameSpecifier_dump(CXNestedNameSpecifier NNS) {
  clang::NestedNameSpecifier::getFromVoidPointer(NNS).dump();
}

CXNestedNameSpecifier clang_NestedNameSpecifier_getGlobal(void) {
  return reinterpret_cast<CXNestedNameSpecifier>(
      clang::NestedNameSpecifier::getGlobal().getAsVoidPointer());
}

CXNestedNameSpecifier clang_NestedNameSpecifier_createFromType(CXType_ T) {
  return reinterpret_cast<CXNestedNameSpecifier>(
      clang::NestedNameSpecifier(reinterpret_cast<clang::Type *>(T)).getAsVoidPointer());
}

CXNestedNameSpecifier clang_NestedNameSpecifier_createFromNamespace(
    CXASTContext Ctx, CXNamespaceBaseDecl Namespace, CXNestedNameSpecifier Prefix) {
  return reinterpret_cast<CXNestedNameSpecifier>(
      clang::NestedNameSpecifier(*reinterpret_cast<clang::ASTContext *>(Ctx),
                                 reinterpret_cast<clang::NamespaceBaseDecl *>(Namespace),
                                 clang::NestedNameSpecifier::getFromVoidPointer(Prefix))
          .getAsVoidPointer());
}

CXNestedNameSpecifier
clang_NestedNameSpecifier_createFromMicrosoftSuper(CXCXXRecordDecl RD) {
  return reinterpret_cast<CXNestedNameSpecifier>(
      clang::NestedNameSpecifier(reinterpret_cast<clang::CXXRecordDecl *>(RD))
          .getAsVoidPointer());
}

CXString clang_NestedNameSpecifier_getName(CXNestedNameSpecifier NNS) {
  std::string Str;
  llvm::raw_string_ostream OS(Str);
  clang::LangOptions LO;
  clang::PrintingPolicy Policy(LO);
  clang::NestedNameSpecifier::getFromVoidPointer(NNS).print(OS, Policy);
  return extra::makeCXString(Str);
}

// NestedNameSpecifierLoc
bool clang_NestedNameSpecifierLoc_hasQualifier(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return L->hasQualifier();
}

CXNestedNameSpecifier
clang_NestedNameSpecifierLoc_getNestedNameSpecifier(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return reinterpret_cast<CXNestedNameSpecifier>(
      L->getNestedNameSpecifier().getAsVoidPointer());
}

CXSourceRange_ clang_NestedNameSpecifierLoc_getSourceRange(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  clang::SourceRange R = L->getSourceRange();
  return CXSourceRange_{reinterpret_cast<CXSourceLocation_>(R.getBegin().getPtrEncoding()), reinterpret_cast<CXSourceLocation_>(R.getEnd().getPtrEncoding())};
}

CXSourceRange_
clang_NestedNameSpecifierLoc_getLocalSourceRange(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  clang::SourceRange R = L->getLocalSourceRange();
  return CXSourceRange_{reinterpret_cast<CXSourceLocation_>(R.getBegin().getPtrEncoding()), reinterpret_cast<CXSourceLocation_>(R.getEnd().getPtrEncoding())};
}

CXSourceLocation_ clang_NestedNameSpecifierLoc_getBeginLoc(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return reinterpret_cast<CXSourceLocation_>(L->getBeginLoc().getPtrEncoding());
}

CXSourceLocation_ clang_NestedNameSpecifierLoc_getEndLoc(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return reinterpret_cast<CXSourceLocation_>(L->getEndLoc().getPtrEncoding());
}

CXSourceLocation_
clang_NestedNameSpecifierLoc_getLocalBeginLoc(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return reinterpret_cast<CXSourceLocation_>(L->getLocalBeginLoc().getPtrEncoding());
}

CXSourceLocation_
clang_NestedNameSpecifierLoc_getLocalEndLoc(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return reinterpret_cast<CXSourceLocation_>(L->getLocalEndLoc().getPtrEncoding());
}

CXNamespaceBaseDecl
clang_NestedNameSpecifierLoc_castAsNamespaceAndPrefix(CXNestedNameSpecifierLoc NNSL,
                                                      CXNestedNameSpecifierLoc *Prefix) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  clang::NamespaceAndPrefixLoc NP = L->castAsNamespaceAndPrefix();
  *Prefix = reinterpret_cast<CXNestedNameSpecifierLoc>(
      new clang::NestedNameSpecifierLoc(NP.Prefix)); // NOLINT(*-owning-memory)
  return reinterpret_cast<CXNamespaceBaseDecl>(
      const_cast<clang::NamespaceBaseDecl *>(NP.Namespace));
}

CXTypeLoc clang_NestedNameSpecifierLoc_castAsTypeLoc(CXNestedNameSpecifierLoc NNSL) {
  auto *L = reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL);
  return reinterpret_cast<CXTypeLoc>(
      new clang::TypeLoc(L->castAsTypeLoc())); // NOLINT(*-owning-memory)
}

void clang_NestedNameSpecifierLoc_dispose(CXNestedNameSpecifierLoc NNSL) {
  delete reinterpret_cast<clang::NestedNameSpecifierLoc *>(NNSL); // NOLINT(*-owning-memory)
}
