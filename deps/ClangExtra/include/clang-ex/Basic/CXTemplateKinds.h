#ifndef LLVM_CLANG_C_EXTRA_CXTEMPLATEKINDS_H
#define LLVM_CLANG_C_EXTRA_CXTEMPLATEKINDS_H

#include "clang-c/ExternC.h"
#include "clang-c/Platform.h"

LLVM_CLANG_C_EXTERN_C_BEGIN

// mirrors clang::TemplateNameKind (clang/Basic/TemplateKinds.h). Synced by static_assert
// in lib/Basic/CXEnumSync.cpp.
typedef enum CXTemplateNameKind {
  CXTemplateNameKind_TNK_Non_template,
  CXTemplateNameKind_TNK_Function_template,
  CXTemplateNameKind_TNK_Type_template,
  CXTemplateNameKind_TNK_Var_template,
  CXTemplateNameKind_TNK_Dependent_template_name,
  CXTemplateNameKind_TNK_Undeclared_template,
  CXTemplateNameKind_TNK_Concept_template
} CXTemplateNameKind;

LLVM_CLANG_C_EXTERN_C_END

#endif
