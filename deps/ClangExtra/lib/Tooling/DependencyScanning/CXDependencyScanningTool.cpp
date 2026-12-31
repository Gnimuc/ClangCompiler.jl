#include "clang-ex/Tooling/DependencyScanning/CXDependencyScanningTool.h"

#include "utils.h"

#include "clang/DependencyScanning/DependencyScanningService.h"
#include "clang/Tooling/DependencyScanningTool.h"
#include "clang/Basic/DiagnosticOptions.h"
#include "clang/Frontend/TextDiagnosticPrinter.h"
#include "llvm/ADT/StringRef.h"
#include "llvm/Support/raw_ostream.h"

#include <memory>
#include <optional>
#include <string>
#include <vector>

CXDependencyScanningTool
clang_DependencyScanningTool_create(CXDependencyScanningService Service) {
  return reinterpret_cast<CXDependencyScanningTool>(
      std::make_unique<clang::tooling::DependencyScanningTool>(
          *reinterpret_cast<clang::dependencies::DependencyScanningService *>(Service))
          .release());
}

void clang_DependencyScanningTool_dispose(CXDependencyScanningTool T) {
  delete reinterpret_cast<clang::tooling::DependencyScanningTool *>(T);
}

CXString clang_DependencyScanningTool_getDependencyFile(CXDependencyScanningTool T,
                                                        const char **CommandLine,
                                                        unsigned NumArgs, const char *CWD,
                                                        bool *OutSuccess) {
  std::vector<std::string> Args(CommandLine, CommandLine + NumArgs);
  std::string Msg;
  llvm::raw_string_ostream OS(Msg);
  clang::DiagnosticOptions DiagOpts;
  clang::TextDiagnosticPrinter Printer(OS, DiagOpts);
  // The Make format names no module outputs, so there is nothing for the callback to
  // answer.
  auto LookupModuleOutput = [](const clang::dependencies::ModuleDeps &,
                               clang::dependencies::ModuleOutputKind) {
    return std::string();
  };
  std::optional<std::string> Result =
      reinterpret_cast<clang::tooling::DependencyScanningTool *>(T)->getDependencyFile(
          Args, llvm::StringRef(CWD), LookupModuleOutput, Printer);
  if (OutSuccess)
    *OutSuccess = Result.has_value();
  return extra::makeCXString(Result ? *Result : Msg);
}
