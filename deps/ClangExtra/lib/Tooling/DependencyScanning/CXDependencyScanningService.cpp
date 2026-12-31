#include "clang-ex/Tooling/DependencyScanning/CXDependencyScanningService.h"

#include "clang/DependencyScanning/DependencyScanningService.h"

#include <memory>

CXDependencyScanningService clang_DependencyScanningService_create(
    CXScanningMode Mode, CXScanningOptimizations OptimizeArgs, bool EagerLoadModules) {
  clang::dependencies::DependencyScanningServiceOptions Opts;
  Opts.Mode = static_cast<clang::dependencies::ScanningMode>(Mode);
  Opts.OptimizeArgs = static_cast<clang::dependencies::ScanningOptimizations>(OptimizeArgs);
  Opts.EagerLoadModules = EagerLoadModules;
  return reinterpret_cast<CXDependencyScanningService>(
      std::make_unique<clang::dependencies::DependencyScanningService>(std::move(Opts))
          .release());
}

void clang_DependencyScanningService_dispose(CXDependencyScanningService S) {
  delete reinterpret_cast<clang::dependencies::DependencyScanningService *>(S);
}

CXScanningMode clang_DependencyScanningService_getMode(CXDependencyScanningService S) {
  return static_cast<CXScanningMode>(
      reinterpret_cast<clang::dependencies::DependencyScanningService *>(S)
          ->getOpts()
          .Mode);
}

CXScanningOptimizations
clang_DependencyScanningService_getOptimizeArgs(CXDependencyScanningService S) {
  return static_cast<CXScanningOptimizations>(
      reinterpret_cast<clang::dependencies::DependencyScanningService *>(S)
          ->getOpts()
          .OptimizeArgs);
}

bool clang_DependencyScanningService_shouldEagerLoadModules(CXDependencyScanningService S) {
  return reinterpret_cast<clang::dependencies::DependencyScanningService *>(S)
      ->getOpts()
      .EagerLoadModules;
}
