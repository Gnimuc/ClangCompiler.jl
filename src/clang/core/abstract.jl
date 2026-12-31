# AST
# ASTConsumer
"""
    abstract type AbstractASTConsumer <: Any
Supertype for `ASTConsumer`s.
"""
abstract type AbstractASTConsumer end

# ASTContext
"""
    abstract type AbstractASTContext <: Any
Supertype for `ASTContext`s.
"""
abstract type AbstractASTContext end

# Decl
"""
    abstract type AbstractDecl <: Any
Supertype for `Decl`s.
"""
abstract type AbstractDecl end

"""
    abstract type AbstractTranslationUnitDecl <: AbstractDecl
Supertype for `TranslationUnitDecl`s.
"""
abstract type AbstractTranslationUnitDecl <: AbstractDecl end

"""
    abstract type AbstractPragmaCommentDecl <: AbstractDecl
Supertype for `PragmaCommentDecl`s.
"""
abstract type AbstractPragmaCommentDecl <: AbstractDecl end

"""
    abstract type AbstractPragmaDetectMismatchDecl <: AbstractDecl
Supertype for `PragmaDetectMismatchDecl`s.
"""
abstract type AbstractPragmaDetectMismatchDecl <: AbstractDecl end

"""
    abstract type AbstractExternCContextDecl <: AbstractDecl
Supertype for `ExternCContextDecl`s.
"""
abstract type AbstractExternCContextDecl <: AbstractDecl end

"""
    abstract type AbstractNamedDecl <: AbstractDecl
Supertype for `NamedDecl`s.
"""
abstract type AbstractNamedDecl <: AbstractDecl end

"""
    abstract type AbstractLabelDecl <: AbstractNamedDecl
Supertype for `LabelDecl`s.
"""
abstract type AbstractLabelDecl <: AbstractNamedDecl end

"""
    abstract type AbstractNamespaceBaseDecl <: AbstractNamedDecl
Supertype for `NamespaceBaseDecl`s.
"""
abstract type AbstractNamespaceBaseDecl <: AbstractNamedDecl end

"""
    abstract type AbstractNamespaceDecl <: AbstractNamespaceBaseDecl
Supertype for `NamespaceDecl`s.
"""
abstract type AbstractNamespaceDecl <: AbstractNamespaceBaseDecl end

"""
    abstract type AbstractValueDecl <: AbstractNamedDecl
Supertype for `ValueDecl`s.
"""
abstract type AbstractValueDecl <: AbstractNamedDecl end

"""
    abstract type AbstractDeclaratorDecl <: AbstractValueDecl
Supertype for `DeclaratorDecl`s.
"""
abstract type AbstractDeclaratorDecl <: AbstractValueDecl end

"""
    abstract type AbstractVarDecl <: AbstractDeclaratorDecl
Supertype for `VarDecl`s.
"""
abstract type AbstractVarDecl <: AbstractDeclaratorDecl end

"""
    abstract type AbstractImplicitParamDecl <: AbstractVarDecl
Supertype for `ImplicitParamDecl`s.
"""
abstract type AbstractImplicitParamDecl <: AbstractVarDecl end

"""
    abstract type AbstractParmVarDecl <: AbstractVarDecl
Supertype for `ParmVarDecl`s.
"""
abstract type AbstractParmVarDecl <: AbstractVarDecl end

"""
    abstract type AbstractFunctionDecl <: AbstractDeclaratorDecl
Supertype for `FunctionDecl`s.
"""
abstract type AbstractFunctionDecl <: AbstractDeclaratorDecl end

"""
    abstract type AbstractFieldDecl <: AbstractDeclaratorDecl
Supertype for `FieldDecl`s.
"""
abstract type AbstractFieldDecl <: AbstractDeclaratorDecl end

"""
    abstract type AbstractEnumConstantDecl <: AbstractValueDecl
Supertype for `EnumConstantDecl`s.
"""
abstract type AbstractEnumConstantDecl <: AbstractValueDecl end

"""
    abstract type AbstractIndirectFieldDecl <: AbstractValueDecl
Supertype for `IndirectFieldDecl`s.
"""
abstract type AbstractIndirectFieldDecl <: AbstractValueDecl end

"""
    abstract type AbstractTypeDecl <: AbstractNamedDecl
Supertype for `TypeDecl`s.
"""
abstract type AbstractTypeDecl <: AbstractNamedDecl end

"""
    abstract type AbstractTypedefNameDecl <: AbstractTypeDecl
Supertype for `TypedefNameDecl`s.
"""
abstract type AbstractTypedefNameDecl <: AbstractTypeDecl end

"""
    abstract type AbstractTypedefDecl <: AbstractTypedefNameDecl
Supertype for `TypedefDecl`s.
"""
abstract type AbstractTypedefDecl <: AbstractTypedefNameDecl end

"""
    abstract type AbstractTypeAliasDecl <: AbstractTypedefNameDecl
Supertype for `TypeAliasDecl`s.
"""
abstract type AbstractTypeAliasDecl <: AbstractTypedefNameDecl end

"""
    abstract type AbstractTagDecl <: AbstractTypeDecl
Supertype for `TagDecl`s.
"""
abstract type AbstractTagDecl <: AbstractTypeDecl end

"""
    abstract type AbstractEnumDecl <: AbstractTagDecl
Supertype for `EnumDecl`s.
"""
abstract type AbstractEnumDecl <: AbstractTagDecl end

"""
    abstract type AbstractRecordDecl <: AbstractTagDecl
Supertype for `RecordDecl`s.
"""
abstract type AbstractRecordDecl <: AbstractTagDecl end

"""
    abstract type AbstractFileScopeAsmDecl <: AbstractDecl
Supertype for `FileScopeAsmDecl`s.
"""
abstract type AbstractFileScopeAsmDecl <: AbstractDecl end

"""
    abstract type AbstractBlockDecl <: AbstractDecl
Supertype for `BlockDecl`s.
"""
abstract type AbstractBlockDecl <: AbstractDecl end

"""
    abstract type AbstractCapturedDecl <: AbstractDecl
Supertype for `CapturedDecl`s.
"""
abstract type AbstractCapturedDecl <: AbstractDecl end

"""
    abstract type AbstractImportDecl <: AbstractDecl
Supertype for `ImportDecl`s.
"""
abstract type AbstractImportDecl <: AbstractDecl end

"""
    abstract type AbstractExportDecl <: AbstractDecl
Supertype for `ExportDecl`s.
"""
abstract type AbstractExportDecl <: AbstractDecl end

"""
    abstract type AbstractEmptyDecl <: AbstractDecl
Supertype for `EmptyDecl`s.
"""
abstract type AbstractEmptyDecl <: AbstractDecl end

# DeclObjC
"""
    abstract type AbstractObjCMethodDecl <: AbstractNamedDecl
Supertype for `ObjCMethodDecl`s.
"""
abstract type AbstractObjCMethodDecl <: AbstractNamedDecl end

"""
    abstract type AbstractObjCContainerDecl <: AbstractNamedDecl
Supertype for `ObjCContainerDecl`s.
"""
abstract type AbstractObjCContainerDecl <: AbstractNamedDecl end

"""
    abstract type AbstractObjCProtocolDecl <: AbstractObjCContainerDecl
Supertype for `ObjCProtocolDecl`s.
"""
abstract type AbstractObjCProtocolDecl <: AbstractObjCContainerDecl end

"""
    abstract type AbstractObjCInterfaceDecl <: AbstractObjCContainerDecl
Supertype for `ObjCInterfaceDecl`s.
"""
abstract type AbstractObjCInterfaceDecl <: AbstractObjCContainerDecl end

"""
    abstract type AbstractObjCImplDecl <: AbstractObjCContainerDecl
Supertype for `ObjCImplDecl`s.
"""
abstract type AbstractObjCImplDecl <: AbstractObjCContainerDecl end

"""
    abstract type AbstractObjCImplementationDecl <: AbstractObjCImplDecl
Supertype for `ObjCImplementationDecl`s.
"""
abstract type AbstractObjCImplementationDecl <: AbstractObjCImplDecl end

"""
    abstract type AbstractObjCCategoryImplDecl <: AbstractObjCImplDecl
Supertype for `ObjCCategoryImplDecl`s.
"""
abstract type AbstractObjCCategoryImplDecl <: AbstractObjCImplDecl end

"""
    abstract type AbstractObjCCategoryDecl <: AbstractObjCContainerDecl
Supertype for `ObjCCategoryDecl`s.
"""
abstract type AbstractObjCCategoryDecl <: AbstractObjCContainerDecl end

"""
    abstract type AbstractObjCPropertyDecl <: AbstractNamedDecl
Supertype for `ObjCPropertyDecl`s.
"""
abstract type AbstractObjCPropertyDecl <: AbstractNamedDecl end

"""
    abstract type AbstractObjCCompatibleAliasDecl <: AbstractNamedDecl
Supertype for `ObjCCompatibleAliasDecl`s.
"""
abstract type AbstractObjCCompatibleAliasDecl <: AbstractNamedDecl end

"""
    abstract type AbstractObjCPropertyImplDecl <: AbstractDecl
Supertype for `ObjCPropertyImplDecl`s.
"""
abstract type AbstractObjCPropertyImplDecl <: AbstractDecl end

"""
    abstract type AbstractObjCIvarDecl <: AbstractFieldDecl
Supertype for `ObjCIvarDecl`s.
"""
abstract type AbstractObjCIvarDecl <: AbstractFieldDecl end

"""
    abstract type AbstractObjCAtDefsFieldDecl <: AbstractFieldDecl
Supertype for `ObjCAtDefsFieldDecl`s.
"""
abstract type AbstractObjCAtDefsFieldDecl <: AbstractFieldDecl end

"""
    abstract type AbstractObjCTypeParamDecl <: AbstractTypedefNameDecl
Supertype for `ObjCTypeParamDecl`s.
"""
abstract type AbstractObjCTypeParamDecl <: AbstractTypedefNameDecl end

# DeclarationName
"""
    abstract type AbstractDeclarationName <: Any
Supertype for `DeclarationName`s.
"""
abstract type AbstractDeclarationName end

# DeclBase
"""
    abstract type AbstractDeclContext <: Any
Supertype for `DeclContext`s.
"""
abstract type AbstractDeclContext end

# DeclCXX
"""
    abstract type AbstractAccessSpecDecl <: AbstractDecl
Supertype for `AccessSpecDecl`s.
"""
abstract type AbstractAccessSpecDecl <: AbstractDecl end

"""
    abstract type AbstractCXXRecordDecl <: AbstractRecordDecl
Supertype for `CXXRecordDecl`s.
"""
abstract type AbstractCXXRecordDecl <: AbstractRecordDecl end

"""
    abstract type AbstractCXXDeductionGuideDecl <: AbstractFunctionDecl
Supertype for `CXXDeductionGuideDecl`s.
"""
abstract type AbstractCXXDeductionGuideDecl <: AbstractFunctionDecl end

"""
    abstract type AbstractRequiresExprBodyDecl <: AbstractDecl
Supertype for `RequiresExprBodyDecl`s.
"""
abstract type AbstractRequiresExprBodyDecl <: AbstractDecl end

"""
    abstract type AbstractCXXMethodDecl <: AbstractFunctionDecl
Supertype for `CXXMethodDecl`s.
"""
abstract type AbstractCXXMethodDecl <: AbstractFunctionDecl end

"""
    abstract type AbstractCXXConstructorDecl <: AbstractCXXMethodDecl
Supertype for `CXXConstructorDecl`s.
"""
abstract type AbstractCXXConstructorDecl <: AbstractCXXMethodDecl end

"""
    abstract type AbstractCXXDestructorDecl <: AbstractCXXMethodDecl
Supertype for `CXXDestructorDecl`s.
"""
abstract type AbstractCXXDestructorDecl <: AbstractCXXMethodDecl end

"""
    abstract type AbstractCXXConversionDecl <: AbstractCXXMethodDecl
Supertype for `CXXConversionDecl`s.
"""
abstract type AbstractCXXConversionDecl <: AbstractCXXMethodDecl end

"""
    abstract type AbstractLinkageSpecDecl <: AbstractDecl
Supertype for `LinkageSpecDecl`s.
"""
abstract type AbstractLinkageSpecDecl <: AbstractDecl end

"""
    abstract type AbstractUsingDirectiveDecl <: AbstractNamedDecl
Supertype for `UsingDirectiveDecl`s.
"""
abstract type AbstractUsingDirectiveDecl <: AbstractNamedDecl end

"""
    abstract type AbstractNamespaceAliasDecl <: AbstractNamespaceBaseDecl
Supertype for `NamespaceAliasDecl`s.
"""
abstract type AbstractNamespaceAliasDecl <: AbstractNamespaceBaseDecl end

"""
    abstract type AbstractLifetimeExtendedTemporaryDecl <: AbstractDecl
Supertype for `LifetimeExtendedTemporaryDecl`s.
"""
abstract type AbstractLifetimeExtendedTemporaryDecl <: AbstractDecl end

"""
    abstract type AbstractUsingShadowDecl <: AbstractNamedDecl
Supertype for `UsingShadowDecl`s.
"""
abstract type AbstractUsingShadowDecl <: AbstractNamedDecl end

"""
    abstract type AbstractConstructorUsingShadowDecl <: AbstractUsingShadowDecl
Supertype for `ConstructorUsingShadowDecl`s.
"""
abstract type AbstractConstructorUsingShadowDecl <: AbstractUsingShadowDecl end

"""
    abstract type AbstractBaseUsingDecl <: AbstractNamedDecl
Supertype for `BaseUsingDecl`s.
"""
abstract type AbstractBaseUsingDecl <: AbstractNamedDecl end

"""
    abstract type AbstractUsingDecl <: AbstractBaseUsingDecl
Supertype for `UsingDecl`s.
"""
abstract type AbstractUsingDecl <: AbstractBaseUsingDecl end

"""
    abstract type AbstractUsingPackDecl <: AbstractNamedDecl
Supertype for `UsingPackDecl`s.
"""
abstract type AbstractUsingPackDecl <: AbstractNamedDecl end

"""
    abstract type AbstractUnresolvedUsingValueDecl <: AbstractValueDecl
Supertype for `UnresolvedUsingValueDecl`s.
"""
abstract type AbstractUnresolvedUsingValueDecl <: AbstractValueDecl end

"""
    abstract type AbstractUnresolvedUsingTypenameDecl <: AbstractTypeDecl
Supertype for `UnresolvedUsingTypenameDecl`s.
"""
abstract type AbstractUnresolvedUsingTypenameDecl <: AbstractTypeDecl end

"""
    abstract type AbstractStaticAssertDecl <: AbstractDecl
Supertype for `StaticAssertDecl`s.
"""
abstract type AbstractStaticAssertDecl <: AbstractDecl end

"""
    abstract type AbstractBindingDecl <: AbstractValueDecl
Supertype for `BindingDecl`s.
"""
abstract type AbstractBindingDecl <: AbstractValueDecl end

"""
    abstract type AbstractDecompositionDecl <: AbstractVarDecl
Supertype for `DecompositionDecl`s.
"""
abstract type AbstractDecompositionDecl <: AbstractVarDecl end

"""
    abstract type AbstractMSPropertyDecl <: AbstractDeclaratorDecl
Supertype for `MSPropertyDecl`s.
"""
abstract type AbstractMSPropertyDecl <: AbstractDeclaratorDecl end

"""
    abstract type AbstractMSGuidDecl <: AbstractValueDecl
Supertype for `MSGuidDecl`s.
"""
abstract type AbstractMSGuidDecl <: AbstractValueDecl end

# DeclGroup
"""
    abstract type AbstractDeclGroupRef <: Any
Supertype for `DeclGroupRef`s.
"""
abstract type AbstractDeclGroupRef end

# DeclTemplate
"""
    abstract type AbstractTemplateDecl <: AbstractNamedDecl
Supertype for `TemplateDecl`s.
"""
abstract type AbstractTemplateDecl <: AbstractNamedDecl end

"""
    abstract type AbstractRedeclarableTemplateDecl <: AbstractTemplateDecl
Supertype for `RedeclarableTemplateDecl`s.
"""
abstract type AbstractRedeclarableTemplateDecl <: AbstractTemplateDecl end

"""
    abstract type AbstractClassTemplateSpecializationDecl <: AbstractCXXRecordDecl
Supertype for `ClassTemplateSpecializationDecl`s.
"""
abstract type AbstractClassTemplateSpecializationDecl <: AbstractCXXRecordDecl end

"""
    abstract type AbstractClassTemplateDecl <: AbstractRedeclarableTemplateDecl
Supertype for `ClassTemplateDecl`s.
"""
abstract type AbstractClassTemplateDecl <: AbstractRedeclarableTemplateDecl end

"""
    abstract type AbstractVarTemplateSpecializationDecl <: AbstractVarDecl
Supertype for `VarTemplateSpecializationDecl`s.
"""
abstract type AbstractVarTemplateSpecializationDecl <: AbstractVarDecl end

# Stmt
"""
    abstract type AbstractStmt <: Any
Supertype for `Stmt`s.
"""
abstract type AbstractStmt end

"""
    abstract type AbstractSwitchCase <: AbstractStmt
Supertype for `SwitchCase`s.
"""
abstract type AbstractSwitchCase <: AbstractStmt end

"""
    abstract type AbstractValueStmt <: AbstractStmt
Supertype for `ValueStmt`s.
"""
abstract type AbstractValueStmt <: AbstractStmt end

"""
    abstract type AbstractAsmStmt <: AbstractStmt
Supertype for `AsmStmt`s.
"""
abstract type AbstractAsmStmt <: AbstractStmt end

# Expr
"""
    abstract type AbstractExpr <: AbstractValueStmt
Supertype for `Expr`s.
"""
abstract type AbstractExpr <: AbstractValueStmt end

"""
    abstract type AbstractCastExpr <: AbstractExpr
Supertype for `CastExpr`s.
"""
abstract type AbstractCastExpr <: AbstractExpr end

"""
    abstract type AbstractExplicitCastExpr <: AbstractCastExpr
Supertype for `ExplicitCastExpr`s.
"""
abstract type AbstractExplicitCastExpr <: AbstractCastExpr end

"""
    abstract type AbstractBinaryOperator <: AbstractExpr
Supertype for `BinaryOperator`s.
"""
abstract type AbstractBinaryOperator <: AbstractExpr end

# ExprCXX
"""
    abstract type AbstractCallExpr <: AbstractExpr
Supertype for `CallExpr`s.
"""
abstract type AbstractCallExpr <: AbstractExpr end

"""
    abstract type AbstractCXXNamedCastExpr <: AbstractExplicitCastExpr
Supertype for `CallExpr`s.
"""
abstract type AbstractCXXNamedCastExpr <: AbstractExplicitCastExpr end

"""
    abstract type AbstractCXXConstructExpr <: AbstractExpr
Supertype for `CXXConstructExpr`s.
"""
abstract type AbstractCXXConstructExpr <: AbstractExpr end

"""
    abstract type AbstractOverloadExpr <: AbstractExpr
Supertype for `OverloadExpr`s.
"""
abstract type AbstractOverloadExpr <: AbstractExpr end

"""
    abstract type AbstractCoroutineSuspendExpr <: AbstractExpr
Supertype for `CoroutineSuspendExpr`s.
"""
abstract type AbstractCoroutineSuspendExpr <: AbstractExpr end

# Type
"""
    abstract type AbstractType <: AbstractClangType end
Supertype for `clang::Type`s.

1. `CXType_` is an opaque pointer for `clang::Type *`.
2. `get_type_ptr`/`getTypePtr` is for converting a `QualType` to a `CXType_`. (qualifiers are removed)
3. `get_qual_type`/`getCanonicalTypeInternal` is for converting a `CXType_` to a `QualType`.
"""
abstract type AbstractType <: AbstractClangType end

"""
    abstract type AbstractQualType <: AbstractClangType
Supertype for `clang::QualType`s.
"""
abstract type AbstractQualType <: AbstractClangType end

"""
    abstract type AbstractBuiltinType <: AbstractType
Supertype for Clang builtin types.
"""
abstract type AbstractBuiltinType <: AbstractType end

"""
    abstract type AbstractComplexType <: AbstractType
Supertype for `ComplexType`s.
"""
abstract type AbstractComplexType <: AbstractType end

"""
    abstract type AbstractPointerType <: AbstractType
Supertype for `PointerType`s.
"""
abstract type AbstractPointerType <: AbstractType end

"""
    abstract type AbstractReferenceType <: AbstractType
Supertype for `ReferenceType`s.
"""
abstract type AbstractReferenceType <: AbstractType end

"""
    abstract type AbstractLValueReferenceType <: AbstractReferenceType
Supertype for `LValueReferenceType`s.
"""
abstract type AbstractLValueReferenceType <: AbstractReferenceType end

"""
    abstract type AbstractRValueReferenceType <: AbstractReferenceType
Supertype for `RValueReferenceType`s.
"""
abstract type AbstractRValueReferenceType <: AbstractReferenceType end

"""
    abstract type AbstractMemberPointerType <: AbstractType
Supertype for `MemberPointerType`s.
"""
abstract type AbstractMemberPointerType <: AbstractType end

"""
    abstract type AbstractArrayType <: AbstractType
Supertype for `ArrayType`s.
"""
abstract type AbstractArrayType <: AbstractType end

"""
    abstract type AbstractConstantArrayType <: AbstractArrayType
Supertype for `ConstantArrayType`s.
"""
abstract type AbstractConstantArrayType <: AbstractArrayType end

"""
    abstract type AbstractArrayParameterType <: AbstractConstantArrayType
Supertype for `ArrayParameterType`s.
"""
abstract type AbstractArrayParameterType <: AbstractConstantArrayType end

"""
    abstract type AbstractIncompleteArrayType <: AbstractArrayType
Supertype for `IncompleteArrayType`s.
"""
abstract type AbstractIncompleteArrayType <: AbstractArrayType end

"""
    abstract type AbstractVariableArrayType <: AbstractArrayType
Supertype for `VariableArrayType`s.
"""
abstract type AbstractVariableArrayType <: AbstractArrayType end

"""
    abstract type AbstractDependentSizedArrayType <: AbstractArrayType
Supertype for `DependentSizedArrayType`s.
"""
abstract type AbstractDependentSizedArrayType <: AbstractArrayType end

"""
    abstract type AbstractFunctionType <: AbstractType
Supertype for `FunctionType`s.
"""
abstract type AbstractFunctionType <: AbstractType end

"""
    abstract type AbstractFunctionNoProtoType <: AbstractFunctionType
Supertype for `FunctionNoProtoType`s.
"""
abstract type AbstractFunctionNoProtoType <: AbstractFunctionType end

"""
    abstract type AbstractFunctionProtoType <: AbstractFunctionType
Supertype for `FunctionProtoType`s.
"""
abstract type AbstractFunctionProtoType <: AbstractFunctionType end

"""
    abstract type AbstractTypeWithKeyword <: AbstractType
Supertype for `TypeWithKeyword`s.
"""
abstract type AbstractTypeWithKeyword <: AbstractType end

"""
    abstract type AbstractUnresolvedUsingType <: AbstractTypeWithKeyword
Supertype for `UnresolvedUsingType`s.
"""
abstract type AbstractUnresolvedUsingType <: AbstractTypeWithKeyword end

"""
    abstract type AbstractUsingType <: AbstractTypeWithKeyword
Supertype for `UsingType`s.
"""
abstract type AbstractUsingType <: AbstractTypeWithKeyword end

"""
    abstract type AbstractTypedefType <: AbstractTypeWithKeyword
Supertype for `TypedefType`s.
"""
abstract type AbstractTypedefType <: AbstractTypeWithKeyword end

"""
    abstract type AbstractTagType <: AbstractTypeWithKeyword
Supertype for `TagType`s.
"""
abstract type AbstractTagType <: AbstractTypeWithKeyword end

"""
    abstract type AbstractRecordType <: AbstractTagType
Supertype for `RecordType`s.
"""
abstract type AbstractRecordType <: AbstractTagType end

"""
    abstract type AbstractEnumType <: AbstractTagType
Supertype for `EnumType`s.
"""
abstract type AbstractEnumType <: AbstractTagType end

"""
    abstract type AbstractInjectedClassNameType <: AbstractTagType
Supertype for `InjectedClassNameType`s.
"""
abstract type AbstractInjectedClassNameType <: AbstractTagType end

"""
    abstract type AbstractTemplateTypeParmType <: AbstractType
Supertype for `TemplateTypeParmType`s.
"""
abstract type AbstractTemplateTypeParmType <: AbstractType end

"""
    abstract type AbstractSubstTemplateTypeParmType <: AbstractType
Supertype for `SubstTemplateTypeParmType`s.
"""
abstract type AbstractSubstTemplateTypeParmType <: AbstractType end

"""
    abstract type AbstractSubstPackType <: AbstractType
Supertype for `SubstPackType`s.
"""
abstract type AbstractSubstPackType <: AbstractType end

"""
    abstract type AbstractSubstBuiltinTemplatePackType <: AbstractSubstPackType
Supertype for `SubstBuiltinTemplatePackType`s.
"""
abstract type AbstractSubstBuiltinTemplatePackType <: AbstractSubstPackType end

"""
    abstract type AbstractSubstTemplateTypeParmPackType <: AbstractSubstPackType
Supertype for `SubstTemplateTypeParmPackType`s.
"""
abstract type AbstractSubstTemplateTypeParmPackType <: AbstractSubstPackType end

"""
    abstract type AbstractTemplateSpecializationType <: AbstractTypeWithKeyword
Supertype for `TemplateSpecializationType`s.
"""
abstract type AbstractTemplateSpecializationType <: AbstractTypeWithKeyword end

"""
    abstract type AbstractDependentNameType <: AbstractTypeWithKeyword
Supertype for `DependentNameType`s.
"""
abstract type AbstractDependentNameType <: AbstractTypeWithKeyword end

"""
    abstract type AbstractAtomicType <: AbstractType
Supertype for `AtomicType`s.
"""
abstract type AbstractAtomicType <: AbstractType end

"""
    abstract type AbstractAdjustedType <: AbstractType
Supertype for `AdjustedType`s.
"""
abstract type AbstractAdjustedType <: AbstractType end

"""
    abstract type AbstractDecayedType <: AbstractAdjustedType
Supertype for `DecayedType`s.
"""
abstract type AbstractDecayedType <: AbstractAdjustedType end

"""
    abstract type AbstractMacroQualifiedType <: AbstractType
Supertype for `MacroQualifiedType`s.
"""
abstract type AbstractMacroQualifiedType <: AbstractType end

"""
    abstract type AbstractUnaryTransformType <: AbstractType
Supertype for `UnaryTransformType`s.
"""
abstract type AbstractUnaryTransformType <: AbstractType end

"""
    abstract type AbstractParenType <: AbstractType
Supertype for `ParenType`s.
"""
abstract type AbstractParenType <: AbstractType end

"""
    abstract type AbstractDependentAddressSpaceType <: AbstractType
Supertype for `DependentAddressSpaceType`s.
"""
abstract type AbstractDependentAddressSpaceType <: AbstractType end

"""
    abstract type AbstractDependentSizedExtVectorType <: AbstractType
Supertype for `DependentSizedExtVectorType`s.
"""
abstract type AbstractDependentSizedExtVectorType <: AbstractType end

"""
    abstract type AbstractDecltypeType <: AbstractType
Supertype for `DecltypeType`s.
"""
abstract type AbstractDecltypeType <: AbstractType end

"""
    abstract type AbstractDeducedType <: AbstractType
Supertype for `DeducedType`s.
"""
abstract type AbstractDeducedType <: AbstractType end

"""
    abstract type AbstractDeducedTemplateSpecializationType <: AbstractDeducedType
Supertype for `DeducedTemplateSpecializationType`s.
"""
abstract type AbstractDeducedTemplateSpecializationType <: AbstractDeducedType end

# Frontend
# CompilerInstance
"""
    abstract type AbstractCompilerInstance <: Any
Supertype for `CompilerInstance`s.
"""
abstract type AbstractCompilerInstance end

# FrontendAction
"""
    abstract type AbstractFrontendAction <: Any
Supertype for `FrontendAction`s.
"""
abstract type AbstractFrontendAction end

# Subsystem abstract types, aggregated here so the whole abstract skeleton is
# front-loaded before any struct file — Julia has no forward declaration, so
# every abstract must precede its concrete carriers and any wrapper that
# dispatches on it. The backbone above defines the roots these depend on;
# includes are ordered parent-before-child (e.g. the generated Stmt tail
# subtypes AbstractStmt, AbstractCodeGenAction subtypes AbstractFrontendAction).
include("AST/StmtAbstract.jl")   # generated Stmt OpenMP/ObjC tail
include("AST/AbstractAttr.jl")       # the 8 category bases
include("AST/AttrAbstracts.jl")      # generated per-attribute Abstract<Name>Attr
include("AST/AbstractTypeLoc.jl")
include("Basic/AbstractBasic.jl")
include("CodeGen/AbstractCodeGen.jl")
include("Interpreter/AbstractInterpreter.jl")
# per-carrier leaf abstracts (every hand-written Foo gets an AbstractFoo); last,
# since these subtype the backbone/subsystem abstracts above.
include("AbstractExtras.jl")

"""
    abstract type AbstractTopLevelStmtDecl <: AbstractDecl
Supertype for `TopLevelStmtDecl`s.
"""
abstract type AbstractTopLevelStmtDecl <: AbstractDecl end

"""
    abstract type AbstractCXXExpansionStmtDecl <: AbstractDecl
Supertype for `CXXExpansionStmtDecl`s.
"""
abstract type AbstractCXXExpansionStmtDecl <: AbstractDecl end

"""
    abstract type AbstractExplicitInstantiationDecl <: AbstractDecl
Supertype for `ExplicitInstantiationDecl`s.
"""
abstract type AbstractExplicitInstantiationDecl <: AbstractDecl end

"""
    abstract type AbstractOpenACCDeclareDecl <: AbstractDecl
Supertype for `OpenACCDeclareDecl`s.
"""
abstract type AbstractOpenACCDeclareDecl <: AbstractDecl end

"""
    abstract type AbstractOpenACCRoutineDecl <: AbstractDecl
Supertype for `OpenACCRoutineDecl`s.
"""
abstract type AbstractOpenACCRoutineDecl <: AbstractDecl end

"""
    abstract type AbstractOMPGroupPrivateDecl <: AbstractDecl
Supertype for `OMPGroupPrivateDecl`s.
"""
abstract type AbstractOMPGroupPrivateDecl <: AbstractDecl end

"""
    abstract type AbstractOutlinedFunctionDecl <: AbstractDecl
Supertype for `OutlinedFunctionDecl`s.
"""
abstract type AbstractOutlinedFunctionDecl <: AbstractDecl end

"""
    abstract type AbstractVectorType <: AbstractType
Supertype for `VectorType`s.
"""
abstract type AbstractVectorType <: AbstractType end

"""
    abstract type AbstractAttributedType <: AbstractType
Supertype for `AttributedType`s.
"""
abstract type AbstractAttributedType <: AbstractType end

"""
    abstract type AbstractPackExpansionType <: AbstractType
Supertype for `PackExpansionType`s.
"""
abstract type AbstractPackExpansionType <: AbstractType end

"""
    abstract type AbstractAutoType <: AbstractDeducedType
Supertype for `AutoType`s.
"""
abstract type AbstractAutoType <: AbstractDeducedType end

"""
    abstract type AbstractHLSLRootSignatureDecl <: AbstractNamedDecl
Supertype for `HLSLRootSignatureDecl`s.
"""
abstract type AbstractHLSLRootSignatureDecl <: AbstractNamedDecl end

"""
    abstract type AbstractHLSLBufferDecl <: AbstractNamedDecl
Supertype for `HLSLBufferDecl`s.
"""
abstract type AbstractHLSLBufferDecl <: AbstractNamedDecl end

"""
    abstract type AbstractUsingEnumDecl <: AbstractBaseUsingDecl
Supertype for `UsingEnumDecl`s.
"""
abstract type AbstractUsingEnumDecl <: AbstractBaseUsingDecl end

"""
    abstract type AbstractTypeOfExprType <: AbstractType
Supertype for `TypeOfExprType`s.
"""
abstract type AbstractTypeOfExprType <: AbstractType end

"""
    abstract type AbstractTypeOfType <: AbstractType
Supertype for `TypeOfType`s.
"""
abstract type AbstractTypeOfType <: AbstractType end

"""
    abstract type AbstractBitIntType <: AbstractType
Supertype for `BitIntType`s.
"""
abstract type AbstractBitIntType <: AbstractType end

"""
    abstract type AbstractUnresolvedUsingIfExistsDecl <: AbstractNamedDecl
Supertype for `UnresolvedUsingIfExistsDecl`s.
"""
abstract type AbstractUnresolvedUsingIfExistsDecl <: AbstractNamedDecl end

"""
    abstract type AbstractBlockPointerType <: AbstractType
Supertype for `BlockPointerType`s.
"""
abstract type AbstractBlockPointerType <: AbstractType end

"""
    abstract type AbstractDependentVectorType <: AbstractType
Supertype for `DependentVectorType`s.
"""
abstract type AbstractDependentVectorType <: AbstractType end

"""
    abstract type AbstractMatrixType <: AbstractType
Supertype for `MatrixType`s.
"""
abstract type AbstractMatrixType <: AbstractType end

"""
    abstract type AbstractConstantMatrixType <: AbstractMatrixType
Supertype for `ConstantMatrixType`s.
"""
abstract type AbstractConstantMatrixType <: AbstractMatrixType end

"""
    abstract type AbstractDependentSizedMatrixType <: AbstractMatrixType
Supertype for `DependentSizedMatrixType`s.
"""
abstract type AbstractDependentSizedMatrixType <: AbstractMatrixType end

"""
    abstract type AbstractDependentBitIntType <: AbstractType
Supertype for `DependentBitIntType`s.
"""
abstract type AbstractDependentBitIntType <: AbstractType end

"""
    abstract type AbstractExtVectorType <: AbstractVectorType
Supertype for `ExtVectorType`s.
"""
abstract type AbstractExtVectorType <: AbstractVectorType end

"""
    abstract type AbstractUnnamedGlobalConstantDecl <: AbstractValueDecl
Supertype for `UnnamedGlobalConstantDecl`s.
"""
abstract type AbstractUnnamedGlobalConstantDecl <: AbstractValueDecl end

"""
    abstract type AbstractObjCObjectType <: AbstractType
Supertype for `ObjCObjectType`s.
"""
abstract type AbstractObjCObjectType <: AbstractType end

"""
    abstract type AbstractObjCInterfaceType <: AbstractObjCObjectType
Supertype for `ObjCInterfaceType`s.
"""
abstract type AbstractObjCInterfaceType <: AbstractObjCObjectType end

"""
    abstract type AbstractObjCTypeParamType <: AbstractType
Supertype for `ObjCTypeParamType`s.
"""
abstract type AbstractObjCTypeParamType <: AbstractType end

"""
    abstract type AbstractObjCObjectPointerType <: AbstractType
Supertype for `ObjCObjectPointerType`s.
"""
abstract type AbstractObjCObjectPointerType <: AbstractType end

"""
    abstract type AbstractPipeType <: AbstractType
Supertype for `PipeType`s.
"""
abstract type AbstractPipeType <: AbstractType end

"""
    abstract type AbstractBoundsAttributedType <: AbstractType
Supertype for `BoundsAttributedType`s.
"""
abstract type AbstractBoundsAttributedType <: AbstractType end

"""
    abstract type AbstractCountAttributedType <: AbstractBoundsAttributedType
Supertype for `CountAttributedType`s.
"""
abstract type AbstractCountAttributedType <: AbstractBoundsAttributedType end

"""
    abstract type AbstractHLSLAttributedResourceType <: AbstractType
Supertype for `HLSLAttributedResourceType`s.
"""
abstract type AbstractHLSLAttributedResourceType <: AbstractType end

"""
    abstract type AbstractHLSLInlineSpirvType <: AbstractType
Supertype for `HLSLInlineSpirvType`s.
"""
abstract type AbstractHLSLInlineSpirvType <: AbstractType end

"""
    abstract type AbstractOverflowBehaviorType <: AbstractType
Supertype for `OverflowBehaviorType`s.
"""
abstract type AbstractOverflowBehaviorType <: AbstractType end

"""
    abstract type AbstractPredefinedSugarType <: AbstractType
Supertype for `PredefinedSugarType`s.
"""
abstract type AbstractPredefinedSugarType <: AbstractType end

"""
    abstract type AbstractPackIndexingType <: AbstractType
Supertype for `PackIndexingType`s.
"""
abstract type AbstractPackIndexingType <: AbstractType end
