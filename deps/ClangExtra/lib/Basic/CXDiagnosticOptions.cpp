#include "clang-ex/Basic/CXDiagnosticOptions.h"
#include "utils.h"
#include "clang/Basic/DiagnosticOptions.h"
#include "llvm/ADT/STLExtras.h"
#include "llvm/Support/raw_ostream.h"

#include <memory>

CXDiagnosticOptions clang_DiagnosticOptions_create(void) {
  return reinterpret_cast<CXDiagnosticOptions>(
      std::make_unique<clang::DiagnosticOptions>().release());
}

void clang_DiagnosticOptions_dispose(CXDiagnosticOptions DO) {
  delete reinterpret_cast<clang::DiagnosticOptions *>(DO);
}

void clang_DiagnosticOptions_setShowColors(CXDiagnosticOptions DO,
                                           CXShowColorsKind ShowColors) {
  reinterpret_cast<clang::DiagnosticOptions *>(DO)->setShowColors(
      static_cast<clang::ShowColorsKind>(ShowColors));
}

void clang_DiagnosticOptions_setShowPresumedLoc(CXDiagnosticOptions DO,
                                                bool ShowPresumedLoc) {
  reinterpret_cast<clang::DiagnosticOptions *>(DO)->ShowPresumedLoc = ShowPresumedLoc;
}

void clang_DiagnosticOptions_PrintStats(CXDiagnosticOptions DO) {
  auto Opts = reinterpret_cast<clang::DiagnosticOptions *>(DO);
  llvm::errs() << "\n*** DiagnosticOptions Stats:\n";
  llvm::errs() << "  DiagnosticLogFile: " << Opts->DiagnosticLogFile << "\n";
  llvm::errs() << "  DiagnosticSerializationFile: " << Opts->DiagnosticSerializationFile
               << "\n";

  llvm::errs() << "  Warnings: \n";
  for (const auto &WN : Opts->Warnings)
    llvm::errs() << "    " << WN << "\n";

  llvm::errs() << "  UndefPrefixes: \n";
  for (const auto &UP : Opts->UndefPrefixes)
    llvm::errs() << "    " << UP << "\n";

  llvm::errs() << "  Remarks: \n";
  for (const auto &RM : Opts->Remarks)
    llvm::errs() << "    " << RM << "\n";

  llvm::errs() << "  VerifyPrefixes: \n";
  for (const auto &VP : Opts->VerifyPrefixes)
    llvm::errs() << "    " << VP << "\n";

  llvm::errs() << "  Options: \n";
  llvm::errs() << "    ShowColors: " << static_cast<unsigned>(Opts->getShowColors())
               << "\n";
  llvm::errs() << "    ShowPresumedLoc: " << Opts->ShowPresumedLoc << "\n";
}

// VerifyPrefixes
unsigned clang_DiagnosticOptions_getVerifyPrefixesNum(CXDiagnosticOptions DO) {
  return reinterpret_cast<clang::DiagnosticOptions *>(DO)->VerifyPrefixes.size();
}

CXString clang_DiagnosticOptions_getVerifyPrefix(CXDiagnosticOptions DO, unsigned Idx) {
  return extra::makeCXString(
      reinterpret_cast<clang::DiagnosticOptions *>(DO)->VerifyPrefixes[Idx]);
}

void clang_DiagnosticOptions_addVerifyPrefix(CXDiagnosticOptions DO, const char *Prefix) {
  auto &Prefixes = reinterpret_cast<clang::DiagnosticOptions *>(DO)->VerifyPrefixes;
  Prefixes.emplace_back(Prefix);
  llvm::sort(Prefixes);
}
