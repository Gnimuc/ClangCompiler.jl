using ClangCompiler
using ClangCompiler: LLVM
using ClangCompiler: create_interpreter, dispose
using ClangCompiler: clty_to_jlty, jlty_to_clty
using ClangCompiler: get_ast_context, get_codegen_module, convertTypeForMemory
using Test
import ClangCompiler as CC

if !hasmethod(CC.clty_to_jlty, Tuple{CC.VoidTy})
    CC.clty_to_jlty(x::CC.VoidTy) = Cvoid
    CC.clty_to_jlty(x::CC.BoolTy) = Bool
    CC.clty_to_jlty(x::CC.CharTy) = Cuchar
    CC.clty_to_jlty(x::CC.WCharTy) = Cwchar_t
    CC.clty_to_jlty(x::CC.WideCharTy) = Cwchar_t
    CC.clty_to_jlty(x::CC.SignedCharTy) = Cchar
    CC.clty_to_jlty(x::CC.ShortTy) = Cshort
    CC.clty_to_jlty(x::CC.IntTy) = Cint
    CC.clty_to_jlty(x::CC.LongTy) = Clong
    CC.clty_to_jlty(x::CC.LongLongTy) = Clonglong
    CC.clty_to_jlty(x::CC.Int128Ty) = Int128
    CC.clty_to_jlty(x::CC.UnsignedCharTy) = Cuchar
    CC.clty_to_jlty(x::CC.UnsignedShortTy) = Cushort
    CC.clty_to_jlty(x::CC.UnsignedIntTy) = Cuint
    CC.clty_to_jlty(x::CC.UnsignedLongTy) = Culong
    CC.clty_to_jlty(x::CC.UnsignedLongLongTy) = Culonglong
    CC.clty_to_jlty(x::CC.UnsignedInt128Ty) = UInt128
    CC.clty_to_jlty(x::CC.FloatTy) = Cfloat
    CC.clty_to_jlty(x::CC.DoubleTy) = Cdouble
    CC.clty_to_jlty(x::CC.Float16Ty) = Float16
    CC.clty_to_jlty(x::CC.HalfTy) = Float16
    CC.clty_to_jlty(x::CC.BFloat16Ty) = Float16
    CC.clty_to_jlty(x::CC.NullPtrTy) = Ptr{Cvoid}
    CC.clty_to_jlty(x::CC.VoidPtrTy) = Ptr{Cvoid}
end
using ClangCompiler: create_interpreter, dispose, DeclFinder, get_decl
# Skiplist-drain tail (AST half): dyn_cast probes, ArrayRef views, decl
# factories, DeclContext pivots, and the process-global stats toggles.
# Assertions are host-portable: isa/Bool checks and round-trips of values
# set inside this file only.
const LX = CC.LibClangEx
using ClangCompiler: create_interpreter, dispose, DeclFinder, get_decl, DeclIterator
# Depth-first search for the first resolved child node whose carrier is `T`.
if !@isdefined(_find_node)
    function _find_node(::Type{T}, x) where {T}
        x isa T && return x
        for c in CC.children(x)
            r = _find_node(T, CC.resolve(c))
            r !== nothing && return r
        end
        return nothing
    end
end

@testset "qualifier and predicate exercise" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    const int ci = 0; volatile int vi = 0; int gx = 0; int *p; int &r = gx;
    int arr[3]; int fn5(double, char); typedef int myint; myint mi;
    enum E { A }; E ev; struct Rec { int m; }; Rec rc;
    """)
    f = CC.DeclFinder(I)
    tp(name) = (f(I, name); CC.getTypePtr(CC.getType(CC.VarDecl(CC.get_decl(f)))))
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(CC.get_decl(f))))

    # QualType qualifiers
    @test CC.isConstQualified(qt("ci"))
    @test !CC.isVolatileQualified(qt("ci"))
    @test CC.isVolatileQualified(qt("vi"))
    @test CC.hasQualifiers(qt("ci"))
    @test !CC.hasQualifiers(qt("gx"))
    @test !CC.isNull(qt("gx"))

    # pointer / reference / array accessors
    pty = CC.resolve(tp("p"))
    @test pty isa CC.PointerType
    @test CC.is_pointer_type(tp("p"))
    @test CC.resolve(CC.getTypePtr(CC.getPointeeType(pty))) isa CC.BuiltinType
    @test CC.resolve(tp("r")) isa CC.LValueReferenceType
    @test CC.is_reference_type(tp("r"))
    aty = CC.resolve(tp("arr"))
    @test aty isa CC.ConstantArrayType
    @test CC.is_array_type(tp("arr"))
    @test CC.resolve(CC.getTypePtr(CC.getElementType(aty))) isa CC.BuiltinType

    # function type return
    f(I, "fn5")
    fty = CC.resolve(CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(CC.get_decl(f))))))
    @test fty isa CC.FunctionProtoType
    @test CC.resolve(CC.getTypePtr(CC.getReturnType(fty))) isa CC.BuiltinType

    # typedef sugar desugars; a record or enum is its own node, elaborated or not
    @test !CC.is_null_handle(CC.desugar(CC.resolve(tp("mi"))))
    @test CC.resolve(tp("rc")) isa CC.RecordType
    @test CC.is_record_type(tp("rc"))
    @test CC.resolve(tp("ev")) isa CC.EnumType

    CC.dispose(f)
    CC.dispose(I)
end

@testset "Type queries" begin
    I = create_interpreter(String[])
    CC.parse(I, """
        int gint = 1;
        int *pint = &gint;
        int &lref = gint;
        int &&rref = 2;
        __complex__ double cxv;
        struct Point { int x; int y; };
        Point gpt;
        int Point::*mptr = &Point::x;
        int arr7[7];
        extern int iarr[];
        int fn2(int a, double b);
        auto undeduced_fn();
        int cval = (int)3.5;
        template <int N> struct S2 { int a[N]; };
        template <class T> struct S4 { typename T::template TT<int> w; };
        template <class T> struct S5 { decltype(T::val) u; };
        template <class T> struct S6 { T t; };
        template <class T> struct TP { };
        template <> struct TP<int> { int q; };
        TP<int> tpv;
        template <int N> struct NT { };
        NT<3> ntv;
    """)
    ctx = CC.get_ast_context(I)
    f = DeclFinder(I)

    rvar(name) = (@assert f(I, name) "lookup failed: $name"; CC.resolve(get_decl(f)))
    qtof(name) = CC.getType(rvar(name))
    tpof(name) = CC.getTypePtr(qtof(name))
    rty(name) = CC.resolve(tpof(name))
    canon(name) = CC.getTypePtr(CC.getCanonicalTypeInternal(tpof(name)))
    function patfield(name)
        @assert f(I, name) "lookup failed: $name"
        pat = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
        return CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(pat)))))
    end

    ib = tpof("gint")

    # every dyn_cast probe is false on a plain builtin int
    preds = (CC.isa_ComplexType, CC.isa_PointerType, CC.isa_ReferenceType, CC.isa_LValueReferenceType,
             CC.isa_RValueReferenceType, CC.isa_MemberPointerType, CC.isa_ArrayType, CC.isa_ConstantArrayType,
             CC.isa_IncompleteArrayType, CC.isa_VariableArrayType, CC.isa_DependentSizedArrayType, CC.isa_FunctionType,
             CC.isa_FunctionNoProtoType, CC.isa_FunctionProtoType, CC.isa_DependentDecltypeType, CC.isa_RecordType,
             CC.isa_TemplateTypeParmType, CC.isa_AutoType)
    for p in preds
        @test p(ib) == false
    end

    # ...and true on a matching probe type
    @test CC.isa_ComplexType(tpof("cxv"))
    @test CC.isa_PointerType(tpof("pint"))
    @test CC.isa_ReferenceType(tpof("lref"))
    @test CC.isa_LValueReferenceType(tpof("lref"))
    @test CC.isa_RValueReferenceType(tpof("rref"))
    @test CC.isa_MemberPointerType(tpof("mptr"))
    a7 = tpof("arr7")
    @test CC.isa_ArrayType(a7)
    @test CC.isa_ConstantArrayType(a7)
    @test CC.isa_VariableArrayType(a7) == false
    @test CC.isa_IncompleteArrayType(tpof("iarr"))
    dsa = patfield("S2")
    @test dsa isa CC.DependentSizedArrayType
    @test CC.isa_DependentSizedArrayType(dsa)
    fpt = rty("fn2")
    @test fpt isa CC.FunctionProtoType
    @test CC.isa_FunctionType(fpt)
    @test CC.isa_FunctionProtoType(fpt)
    @test CC.isa_FunctionNoProtoType(fpt) == false
    @test CC.isa_DependentDecltypeType(patfield("S5"))
    @test CC.isa_TemplateTypeParmType(patfield("S6"))
    @test CC.isa_RecordType(canon("gpt"))

    # undeduced auto return type: AutoType probe + contained DeducedType
    fpt_u = rty("undeduced_fn")
    @test fpt_u isa CC.FunctionProtoType
    @test CC.isa_AutoType(CC.getTypePtr(CC.getReturnType(fpt_u)))
    dt = CC.getContainedDeducedType(tpof("undeduced_fn"))
    @test dt.ptr != C_NULL
    @test CC.getContainedDeducedType(ib).ptr == C_NULL

    # FunctionProtoType parameter/exception ArrayRef views
    pts = CC.getParamTypes(fpt)
    @test Int(pts.Length) == 2
    @test Int(pts.Length) == CC.getNumParams(fpt)
    pts2 = CC.param_types(fpt)
    @test Int(pts2.Length) == 2
    @test pts2.Data == pts.Data
    @test Int(CC.exceptions(fpt).Length) == 0

    # ConstantArrayType: int[7] occupies 28 bytes -> 5 addressing bits
    caty = CC.resolve(a7)
    @test caty isa CC.ConstantArrayType
    @test CC.getNumAddressingBits(caty, ctx) == 5

    # T::template TT<int>, a specialization of a dependent name, carries one argument
    dtst = patfield("S4")
    @test dtst isa CC.TemplateSpecializationType
    @test Int(CC.getTemplateArguments(dtst).Length) == 1

    # TemplateArgument: non-type argument carries a type for NT<3>, none for TP<int>
    ntt = rty("ntv")
    @test ntt isa CC.TemplateSpecializationType
    @test CC.getNonTypeTemplateArgumentType(CC.getArg(ntt, 0)).ptr != C_NULL
    tst = rty("tpv")
    @test CC.getNonTypeTemplateArgumentType(CC.getArg(tst, 0)).ptr == C_NULL

    # TagDecl template parameter lists: one `template<>` header on the explicit
    # specialization, none on a plain struct
    spec_rd = CC.getDecl(CC.resolve(canon("tpv")))
    @test CC.getNumTemplateParameterLists(spec_rd) == 1
    tpl = CC.getTemplateParameterList(spec_rd, 0)
    @test tpl isa CC.TemplateParameterList
    @test size(tpl) == 0
    prd = CC.getDecl(CC.resolve(canon("gpt")))
    @test CC.getNumTemplateParameterLists(prd) == 0
    @test CC.mayInsertExtraPadding(prd) == false
    @test CC.mayInsertExtraPadding(prd, false) == false

    # CStyleCastExpr declares its own begin/end locs (begin == its LParen)
    cse = CC.resolve(CC.getInit(rvar("cval")))
    @test cse isa CC.CStyleCastExpr
    bl = CC.getBeginLoc(cse)
    el = CC.getEndLoc(cse)
    @test bl.ptr == CC.getLParenLoc(cse).ptr
    @test el.ptr != bl.ptr

    # free-function operator spelling
    @test CC.getOperatorSpelling(LX.CXOverloadedOperatorKind_OO_Plus) == "+"
    @test CC.getOperatorSpelling(LX.CXOverloadedOperatorKind_OO_Subscript) == "[]"

    CC.dispose(f)
    CC.dispose(I)
end

@testset "TemplateSpecializationType arguments" begin
    I = create_interpreter(String[])
    CC.parse(I, "template<typename T, int N> struct STempl { T x; }; STempl<int,3> stempl_obj;")
    f = DeclFinder(I)
    @test f(I, "stempl_obj")
    vd = CC.VarDecl(get_decl(f))
    tst = CC.resolve(CC.getTypePtr(CC.getType(vd)))
    @test tst isa CC.TemplateSpecializationType
    @test CC.getNumArgs(tst) == 2
    @test CC.getKind(CC.getArg(tst, 0)) == CC.LibClangEx.CXTemplateArgument_Type
    # as-written, the non-type argument stays an expression rather than an integral
    @test CC.getKind(CC.getArg(tst, 1)) == CC.LibClangEx.CXTemplateArgument_Expression
    @test_throws AssertionError CC.getArg(tst, CC.getNumArgs(tst))  # the restated clang assert (Invariant 3)
    dispose(f)
    dispose(I)
end

@testset "FunctionProtoType accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, "int fpt_probe(double a, char b) noexcept;")
    f = DeclFinder(I)
    @test f(I, "fpt_probe")
    fd = CC.FunctionDecl(get_decl(f))
    ty = CC.resolve(CC.resolve(CC.getTypePtr(CC.getType(fd))))   # Type_ -> FunctionType -> FunctionProtoType
    @test ty isa CC.FunctionProtoType
    @test CC.getNumParams(ty) == 2
    @test CC.isVariadic(ty) == false
    @test CC.getNumExceptions(ty) == 0
    @test CC.isIntegerType(CC.getTypePtr(CC.getReturnType(ty)))
    # Both parameters, not just the first: an accessor that ignores its index reads the
    # same as a working one when only index 0 is ever asked for. `double` then `char` also
    # pins WHICH parameter each is, rather than only that the two differ.
    @test CC.isRealFloatingType(CC.getTypePtr(CC.getParamType(ty, 0)))
    @test CC.getAsString(CC.getParamType(ty, 0)) == "double"
    @test CC.getAsString(CC.getParamType(ty, 1)) == "char"
    @test_throws AssertionError CC.getParamType(ty, 2)
    @test Integer(CC.getCallConv(ty)) == Integer(CC.LibClangEx.CXCallingConv_CC_C)
    @test CC.getExceptionSpecType(ty) == CC.LibClangEx.CXExceptionSpecificationType_EST_BasicNoexcept
    dispose(f)
    dispose(I)
end

using ClangCompiler: DeclFinder, get_decl, get_tag
@testset "coverage tail: type-api" begin
    I = create_interpreter(String[])
    ctx = CC.get_ast_context(I)
    CC.parse(I, """
    int tapi_gx = 0;
    int *tapi_p = &tapi_gx;

    template <class T> struct TapiWrap { T val; };
    TapiWrap<int> tapi_w;
    template <class A, class B> struct TapiTwo { A a; B b; };
    TapiTwo<int, long> tapi_two;

    template <class A, class B> struct TapiPair {};
    template <class... As> struct TapiHost3 {};
    template <typename... Ts> struct TapiPackOuter {
      template <typename... Us> using Zip = TapiHost3<TapiPair<Ts, Us>...>;
    };
    TapiPackOuter<int, long> tapi_po;

    template <class T> struct TapiS4 { typename T::template Inner<int> v; };
    template <class T> struct TapiS5 : T { using typename T::type; type m; };

    template <template <class> class... TT> struct TapiTTHost { int h; };
    template <template <class> class... UU> struct TapiTTUser { TapiTTHost<UU...> field; };

    template <class T> struct TapiCTAD { T t; TapiCTAD(T x) : t(x) {} };
    TapiCTAD tapi_ctad(1);

    template <int Ia> struct TapiDAS { typedef int __attribute__((address_space(Ia))) DASTy; };
    template <int Na> struct TapiDEV { typedef int __attribute__((ext_vector_type(Na))) EVTy; };
    """)

    f = DeclFinder(I)
    vdecl(name) = (f(I, name); CC.VarDecl(get_decl(f)))
    vqt(name) = CC.getType(vdecl(name))
    patt_of(name) = (f(I, name); CC.getTemplatedDecl(CC.resolve(get_decl(f))))

    # ---------------- Type::getPointeeType (generic) + isa_UnresolvedUsingType ----------------
    ptp = CC.getTypePtr(vqt("tapi_p"))
    @test CC.isPointerType(ptp)
    @test CC.getAsString(CC.getPointeeType(ptp)) == "int"
    @test !(CC.isa_UnresolvedUsingType(ptp))

    # ---------------- FunctionNoProtoType ----------------
    int_qt = CC.get_qual_type(CC.IntTy(ctx))
    fnp = CC.resolve(CC.getTypePtr(CC.getFunctionNoProtoType(ctx, int_qt)))
    fnp isa CC.FunctionNoProtoType || (fnp = CC.resolve(fnp))
    @test fnp isa CC.FunctionNoProtoType
    @test !CC.isSugared(fnp)
    @test CC.getTypePtr(CC.desugar(fnp)) == fnp

    # ---------------- SubstTemplateTypeParmType (instantiated member of TapiWrap<int>) ----------------
    w_crt = CC.resolve(CC.getTypePtr(CC.getCanonicalType(vqt("tapi_w"))))
    @test w_crt isa CC.RecordType
    sttp = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(CC.getDecl(w_crt))))))
    @test sttp isa CC.SubstTemplateTypeParmType
    @test CC.getAsString(CC.getReplacementType(sttp)) == "int"
    @test CC.getAsString(CC.desugar(sttp)) == "int"
    @test CC.getNameAsString(CC.resolve(CC.getAssociatedDecl(sttp))) == "TapiWrap"
    @test CC.getIndex(sttp) == 0
    @test CC.getName(CC.getReplacedParameter(sttp)) == "T"
    @test CC.isSugared(sttp) == true
    # a one-parameter instantiation cannot tell an index-ignoring accessor from a working one
    two_crt = CC.resolve(CC.getTypePtr(CC.getCanonicalType(vqt("tapi_two"))))
    two_fields = CC.getFields(CC.getDecl(two_crt))
    sttp0 = CC.resolve(CC.getTypePtr(CC.getType(two_fields[1])))
    sttp1 = CC.resolve(CC.getTypePtr(CC.getType(two_fields[2])))
    @test sttp0 isa CC.SubstTemplateTypeParmType
    @test sttp1 isa CC.SubstTemplateTypeParmType
    @test CC.getIndex(sttp0) == 0
    @test CC.getIndex(sttp1) == 1
    @test CC.getAsString(CC.getReplacementType(sttp0)) == "int"
    @test CC.getAsString(CC.getReplacementType(sttp1)) == "long"
    @test CC.getName(CC.getReplacedParameter(sttp0)) == "A"
    @test CC.getName(CC.getReplacedParameter(sttp1)) == "B"

    # ---------------- SubstTemplateTypeParmPackType (member alias template of TapiPackOuter<int,long>) ----------------
    # `Zip`'s underlying type in the specialization is TapiHost3<TapiPair<Ts, Us>...> with Ts
    # substituted but the expansion blocked by the unexpanded Us — the substituted `Ts` inside
    # the retained pack-expansion pattern is a SubstTemplateTypeParmPackType.
    po_crt = CC.resolve(CC.getTypePtr(CC.getCanonicalType(vqt("tapi_po"))))
    local zip_at = nothing
    for d in CC.decls(CC.castToDeclContext(CC.getDecl(po_crt)))
        d isa CC.TypeAliasTemplateDecl && CC.getName(d) == "Zip" && (zip_at = d)
    end
    @test zip_at isa CC.TypeAliasTemplateDecl
    zip_ad = CC.resolve(CC.getTemplatedDecl(zip_at))
    @test zip_ad isa CC.TypeAliasDecl
    host_tst = CC.resolve(CC.getTypePtr(CC.getUnderlyingType(zip_ad)))
    @test host_tst isa CC.TemplateSpecializationType
    pk_arg = CC.getArg(host_tst, 0)
    @test CC.getKind(pk_arg) == CC.LibClangEx.CXTemplateArgument_Type
    packexp_qt = CC.getAsType(pk_arg)  # PackExpansionType (no carrier) — unwrap via its TypeLoc
    pk_tl = CC.getTypeLoc(CC.getTrivialTypeSourceInfo(ctx, packexp_qt, CC.getLocation(zip_ad)))
    pk_inner_tl = CC.getNextTypeLoc(pk_tl)
    @test !CC.isNull(pk_inner_tl)
    pair_tst = CC.resolve(CC.getTypePtr(CC.getType(pk_inner_tl)))
    dispose(pk_inner_tl)
    dispose(pk_tl)
    @test pair_tst isa CC.TemplateSpecializationType
    pk = CC.resolve(CC.getTypePtr(CC.getAsType(CC.getArg(pair_tst, 0))))
    @test pk isa CC.SubstTemplateTypeParmPackType
    @test !CC.isSugared(pk)
    @test CC.getTypePtr(CC.desugar(pk)) == pk
    @test CC.getNameAsString(CC.resolve(CC.getAssociatedDecl(pk))) == "TapiPackOuter"
    # the pack's own arity, cross-checked against the args of the specialization it came from
    @test CC.getArgumentPack(pk).Length == CC.getNumArgs(pair_tst)
    @test !(CC.getFinal(pk))
    @test CC.getIndex(pk) == 0
    @test CC.getNumArgs(pk) == 2
    @test CC.getName(CC.getReplacedParameter(pk)) == "Ts"

    # ---------------- a specialization of a dependent name (pattern TapiS4 field v) ----------------
    dtst = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(patt_of("TapiS4"))))))
    @test dtst isa CC.TemplateSpecializationType
    @test !CC.isSugared(dtst)
    dtn = CC.getAsDependentTemplateName(CC.getTemplateName(dtst))
    @test CC.getName(CC.getIdentifier(dtn)) == "Inner"
    @test CC.getName(CC.getQualifier(dtn)) == "T::"

    # ---------------- UnresolvedUsingType (pattern TapiS5 field m) ----------------
    uut = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(patt_of("TapiS5"))))))
    @test uut isa CC.UnresolvedUsingType
    @test !CC.isSugared(uut)
    @test CC.getTypePtr(CC.desugar(uut)) == uut
    @test CC.getName(CC.getDecl(uut)) == "type"

    # ---------------- DeducedTemplateSpecializationType + DeducedType (CTAD variable) ----------------
    ctad_vd = vdecl("tapi_ctad")
    dts = CC.resolve(CC.getTypePtr(CC.getType(ctad_vd)))
    if !(dts isa CC.DeducedTemplateSpecializationType)
        # the deduced sugar lives on the as-written type in the TypeSourceInfo
        ctl = CC.getTypeLoc(CC.getTypeSourceInfo(ctad_vd))
        dts = CC.resolve(CC.getTypePtr(CC.getType(ctl)))
        dispose(ctl)
    end
    @test dts isa CC.DeducedTemplateSpecializationType
    @test !CC.is_null_handle(CC.getTemplateName(dts))
    @test CC.isSugared(dts)
    @test CC.getAsString(CC.desugar(dts)) == CC.getAsString(CC.getDeducedType(dts))
    @test CC.isDeduced(dts)

    # ---------------- DependentAddressSpaceType (typedef DASTy in pattern TapiDAS) ----------------
    local das_td = nothing
    for d in CC.decls(CC.castToDeclContext(patt_of("TapiDAS")))
        d isa CC.TypedefDecl && CC.getName(d) == "DASTy" && (das_td = d)
    end
    @test das_td isa CC.TypedefDecl
    dast = CC.resolve(CC.getTypePtr(CC.getUnderlyingType(das_td)))
    @test dast isa CC.DependentAddressSpaceType
    @test !CC.isSugared(dast)
    @test CC.getTypePtr(CC.desugar(dast)) == dast
    @test !CC.is_null_handle(CC.getAddrSpaceExpr(dast))
    @test CC.getAsString(CC.getPointeeType(dast)) == "int"

    # ---------------- DependentSizedExtVectorType (typedef EVTy in pattern TapiDEV) ----------------
    local dev_td = nothing
    for d in CC.decls(CC.castToDeclContext(patt_of("TapiDEV")))
        d isa CC.TypedefDecl && CC.getName(d) == "EVTy" && (dev_td = d)
    end
    @test dev_td isa CC.TypedefDecl
    devt = CC.resolve(CC.getTypePtr(CC.getUnderlyingType(dev_td)))
    @test devt isa CC.DependentSizedExtVectorType
    @test !CC.isSugared(devt)
    @test CC.getTypePtr(CC.desugar(devt)) == devt
    @test CC.getAsString(CC.getElementType(devt)) == "int"
    @test !CC.is_null_handle(CC.getSizeExpr(devt))

    # ---------------- MacroQualifiedType (built via ASTContext with a borrowed IdentifierInfo) ----------------
    mqt = CC.resolve(CC.getTypePtr(CC.getMacroQualifiedType(ctx, int_qt, CC.getIdentifier(dtn))))
    @test mqt isa CC.MacroQualifiedType
    @test CC.isSugared(mqt)
    @test CC.getName(CC.getMacroIdentifier(mqt)) == CC.getName(CC.getIdentifier(dtn))
    @test !CC.isNull(CC.getModifiedType(mqt))
    @test CC.getAsString(CC.getUnderlyingType(mqt)) == "int"
    @test CC.getAsString(CC.desugar(mqt)) == "int"

    # ---------------- ParenType (built via ASTContext) ----------------
    pty = CC.resolve(CC.getTypePtr(CC.getParenType(ctx, int_qt)))
    @test pty isa CC.ParenType
    @test CC.isSugared(pty)
    @test CC.getAsString(CC.getInnerType(pty)) == "int"
    @test CC.getAsString(CC.desugar(pty)) == "int"

    # ---------------- TemplateArgument::getNumTemplateExpansions (TT-pack expansion arg) ----------------
    ttst = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(patt_of("TapiTTUser"))))))
    @test ttst isa CC.TemplateSpecializationType
    ta = CC.getArg(ttst, 0)
    @test CC.getKind(ta) == CC.LibClangEx.CXTemplateArgument_TemplateExpansion
    # a `Ts...` expansion written without a fixed count has a disengaged
    # optional on the C++ side — the wrapper surfaces that as `nothing`
    nexp = CC.getNumTemplateExpansions(ta)
    @test nexp === nothing

    # ---------------- TypeLoc base + AbstractTypeLoc carriers ----------------
    gx_vd = vdecl("tapi_gx")
    tl = CC.getTypeLoc(CC.getTypeSourceInfo(gx_vd))
    @test CC.getAsString(CC.getType(tl)) == "int"
    @test !CC.is_null_handle(CC.getBeginLoc(tl))
    btl = CC.BuiltinTypeLoc(tl)
    @test CC.getAsString(CC.getType(btl)) == "int"
    @test CC.getRawEncoding(CC.getBeginLoc(btl)) == CC.getRawEncoding(CC.getBeginLoc(tl))
    @test CC.getRawEncoding(CC.getEndLoc(btl)) == CC.getRawEncoding(CC.getEndLoc(tl))
    dispose(btl)
    dispose(tl)

    # ---------------- AdjustedTypeLoc (trivial TSI of a decayed array type) ----------------
    arr_qt = CC.getConstantArrayType(ctx, int_qt, 3)
    dec_qt = CC.getDecayedType(ctx, arr_qt)
    tsi2 = CC.getTrivialTypeSourceInfo(ctx, dec_qt, CC.getLocation(gx_vd))
    tl2 = CC.getTypeLoc(tsi2)
    atl = CC.AdjustedTypeLoc(tl2)
    orig = CC.getOriginalLoc(atl)
    @test CC.getAsString(CC.getType(orig)) == "int[3]"
    dispose(orig)
    dispose(atl)
    dispose(tl2)

    dispose(f)
    dispose(I)

    # ---------------- FunctionProtoType::getExceptionType (dynamic exception spec, C++14) ----------------
    I2 = create_interpreter(["-std=c++14"])
    CC.parse(I2, "int tapi_thr(int) throw(int, char);")
    f2 = DeclFinder(I2)
    @test f2(I2, "tapi_thr")
    ft2 = CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(get_decl(f2)))))
    ft2 isa CC.FunctionProtoType || (ft2 = CC.resolve(ft2))
    @test ft2 isa CC.FunctionProtoType
    @test CC.getNumExceptions(ft2) == 2
    @test CC.getAsString(CC.getExceptionType(ft2, 0)) == "int"
    @test CC.getAsString(CC.getExceptionType(ft2, 1)) == "char"
    @test_throws AssertionError CC.getExceptionType(ft2, CC.getNumExceptions(ft2))  # the restated clang assert (Invariant 3)
    dispose(f2)
    dispose(I2)
end

@testset "builtin QualType pivot constructors" begin
    I = create_interpreter(String[])
    ctx = get_ast_context(I)

    # `T(x::QualType)` pivots: rebuild each builtin singleton carrier from its
    # own canonical QualType (faithful by construction)
    n = 0
    for nm in names(CC; all=true)
        # Julia 1.13 lists kwarg-default gensyms (`#NNNN#val`) here; they alias
        # the real carrier types and are not the stamped constructors.
        occursin('#', String(nm)) && continue
        isdefined(CC, nm) || continue
        T = getproperty(CC, nm)
        (T isa DataType && T <: CC.AbstractBuiltinType) || continue
        hasmethod(T, Tuple{CC.ASTContext}) || continue
        which(T, Tuple{CC.ASTContext}).sig <: Tuple{Type,CC.ASTContext} || continue
        conc = T(ctx)
        conc.ptr == C_NULL && continue
        t2 = T(CC.get_qual_type(conc))
        @test t2 isa T
        @test t2.ptr != C_NULL
        n += 1
    end
    @test n >= 25
    # the pivot lands on the very node clang uniques for `int` — not merely on something
    # shaped like a BuiltinType, which is what the carrier's own return expression fixes
    @test CC.BuiltinType(CC.get_qual_type(CC.IntTy(ctx))) == CC.IntTy(ctx)

    dispose(I)
end

@testset "Coverage | Type" begin
    I = create_interpreter(String[])
    ctx = CC.get_ast_context(I)
    CC.parse(I, """
    const int ci = 0;
    volatile int vi = 0;
    int gx = 0;
    int *p = &gx;
    int &r = gx;
    int &&rr = 5;
    int arr[3] = {1, 2, 3};
    extern int iarr[];
    double _Complex cd;
    _Atomic int ai;
    int fn5(double, char);
    void fnv(int, ...);
    void fnne() noexcept(true);
    typedef int myint;
    myint mi = 0;
    enum E { A, B };
    E ev = A;
    __underlying_type(E) ut = 0;
    namespace N { typedef int Tn; }
    using N::Tn;
    Tn uv = 0;
    struct Rec { int m; const int cm = 0; void meth(); };
    Rec rc;
    int Rec::*mp = &Rec::m;
    void (Rec::*mfp)() = &Rec::meth;
    int dv = 0;
    decltype(dv) dd = 0;
    void g(int a[10]);
    template <class T> struct STempl { T x; STempl *next; };
    STempl<int> si;
    template <class T> using AliasT = STempl<T>;
    AliasT<int> at2;
    template <int N> struct S2 { int a[N]; };
    template <class T> struct S3 { typename T::type v; };
    template <class T> struct NestOuter { template <class U> struct NestInner { U u; }; };
    void vlafn(int n) { int vla[n]; (void)vla; }
    """)

    f = CC.DeclFinder(I)
    rvar(name) = (f(I, name); CC.resolve(get_decl(f)))
    qtof(name) = CC.getType(rvar(name))
    tpof(name) = CC.getTypePtr(qtof(name))
    rty(name) = CC.resolve(tpof(name))
    fpt_of(name) = (f(I, name); CC.resolve(CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(get_decl(f)))))))

    # ---------------- QualType ----------------
    cq = qtof("ci")
    @test !CC.is_null_handle(CC.getTypePtrOrNull(cq))
    @test CC.isCanonical(cq) == true
    @test !(CC.isNull(cq))
    @test CC.isRestrictQualified(cq) == false
    @test CC.isLocalConstQualified(cq) == true
    @test CC.isLocalRestrictQualified(cq) == false
    @test CC.isLocalVolatileQualified(cq) == false
    @test CC.hasLocalQualifiers(cq) == true
    @test CC.getCVRQualifiers(cq) == 1
    @test CC.getAsString(CC.withConst(cq)) == "const int"
    @test occursin("restrict", CC.getAsString(CC.withRestrict(cq)))
    @test occursin("volatile", CC.getAsString(CC.withVolatile(cq)))
    @test CC.getAsString(CC.addConst(cq)) == "const int"
    @test CC.isLocalConstQualified(CC.addConst(qtof("gx")))
    @test CC.isLocalVolatileQualified(CC.addVolatile(qtof("gx")))
    @test CC.getAsString(cq) == "const int"
    @test (CC.dump(cq); true)
    @test CC.getAsString(CC.getCanonicalType(cq)) == "const int"
    @test CC.getAsString(CC.getLocalUnqualifiedType(cq)) == "int"
    @test CC.getAsString(CC.getUnqualifiedType(cq)) == "int"

    # ---------------- Type (predicate/accessor block on a plain Type_) ----------------
    ty = tpof("gx")
    preds = Function[CC.canDecayToPointerType, CC.hasAutoForTrailingReturnType, CC.hasFloatingRepresentation,
                     CC.hasIntegerRepresentation, CC.hasObjCPointerRepresentation, CC.hasPointerRepresentation,
                     CC.hasSignedIntegerRepresentation, CC.hasSizedVLAType, CC.hasUnnamedOrLocalType,
                     CC.hasUnsignedIntegerRepresentation, CC.isAggregateType, CC.isAlignValT, CC.isAnyCharacterType,
                     CC.isAnyComplexType, CC.isAnyPointerType, CC.isArithmeticType, CC.isAtomicType, CC.isBFloat16Type,
                     CC.isBlockPointerType, CC.isCanonicalUnqualified, CC.isChar16Type, CC.isChar32Type, CC.isChar8Type,
                     CC.isClassType, CC.isComplexIntegerType, CC.isCompoundType, CC.isConstantMatrixType,
                     CC.isConstantSizeType, CC.isDecltypeType, CC.isDependentAddressSpaceType, CC.isDependentType,
                     CC.isElaboratedTypeSpecifier, CC.isExtVectorType, CC.isFixedPointOrIntegerType,
                     CC.isFixedPointType, CC.isFloat128Type, CC.isFloat16Type, CC.isFloatingType, CC.isFromAST,
                     CC.isFunctionReferenceType, CC.isFundamentalType, CC.isHalfType, CC.isInstantiationDependentType,
                     CC.isIntegerType, CC.isIntegralOrEnumerationType, CC.isIntegralOrUnscopedEnumerationType,
                     CC.isInterfaceType, CC.isLinkageValid, CC.isMatrixType, CC.isMemberDataPointerType, CC.isNothrowT,
                     CC.isNullPtrType, CC.isObjCBoxableRecordType, CC.isObjectPointerType, CC.isOverloadableType,
                     CC.isRealFloatingType, CC.isRealType, CC.isSaturatedFixedPointType, CC.isScalarType,
                     CC.isScopedEnumeralType, CC.isSignedFixedPointType, CC.isSignedIntegerOrEnumerationType,
                     CC.isSignedIntegerType, CC.isSizelessBuiltinType, CC.isSizelessType, CC.isSpecifierType,
                     CC.isStdByteType, CC.isStructureOrClassType, CC.isStructureType, CC.isTypedefNameType,
                     CC.isUndeducedAutoType, CC.isUndeducedType, CC.isUnionType, CC.isUnsaturatedFixedPointType,
                     CC.isUnscopedEnumerationType, CC.isUnsignedFixedPointType, CC.isUnsignedIntegerOrEnumerationType,
                     CC.isUnsignedIntegerType, CC.isVariablyModifiedType, CC.isVectorType, CC.isVisibilityExplicit,
                     CC.isVoidPointerType, CC.isWideCharType, CC.isVoidType, CC.isBooleanType, CC.isPointerType,
                     CC.isFunctionPointerType, CC.isFunctionType, CC.isMemberFunctionPointerType, CC.isReferenceType,
                     CC.isCharType, CC.isEnumeralType, CC.isBuiltinType, CC.isComplexType, CC.isArrayType,
                     CC.isLValueReferenceType, CC.isRValueReferenceType, CC.isMemberPointerType, CC.isConstantArrayType,
                     CC.isIncompleteArrayType, CC.isVariableArrayType, CC.isDependentSizedArrayType,
                     CC.isFunctionNoProtoType, CC.isFunctionProtoType, CC.isRecordType, CC.isTemplateTypeParmType,
                     CC.isa_TypedefType, CC.isa_TagType, CC.isa_EnumType, CC.isa_SubstTemplateTypeParmType,
                     CC.isa_SubstTemplateTypeParmPackType, CC.isa_TemplateSpecializationType,
                     CC.isa_DependentNameType, CC.isa_UsingType,
                     CC.isa_AtomicType, CC.isa_AdjustedType, CC.isa_DecayedType, CC.isa_InjectedClassNameType,
                     CC.isa_MacroQualifiedType, CC.isa_UnaryTransformType, CC.isa_ParenType,
                     CC.isa_DependentAddressSpaceType, CC.isa_DependentSizedExtVectorType, CC.isa_DecltypeType,
                     CC.isa_DeducedType, CC.isa_DeducedTemplateSpecializationType]
    true_preds = Set{Function}([CC.hasIntegerRepresentation, CC.hasSignedIntegerRepresentation, CC.isArithmeticType,
                                CC.isCanonicalUnqualified, CC.isConstantSizeType, CC.isFixedPointOrIntegerType,
                                CC.isFundamentalType, CC.isIntegerType, CC.isIntegralOrEnumerationType,
                                CC.isIntegralOrUnscopedEnumerationType, CC.isLinkageValid, CC.isRealType,
                                CC.isScalarType, CC.isSignedIntegerOrEnumerationType, CC.isSignedIntegerType,
                                CC.isSpecifierType, CC.isBuiltinType])
    for fn in preds
        @test fn(ty) == (fn in true_preds)
    end

    @test CC.getTypeClass(ty) == CC.LibClangEx.CXTypeClass_Builtin
    @test CC.getAsString(CC.getCanonicalTypeInternal(ty)) == "int"
    @test CC.is_null_handle(CC.getArrayElementTypeNoTypeQual(ty))
    @test CC.getPointeeOrArrayElementType(ty).ptr == ty.ptr
    @test CC.getUnqualifiedDesugaredType(ty).ptr == ty.ptr
    @test (CC.dump(ty); true)
    # getAs* accessors return their target carrier (possibly NULL-backed) — call on a record type
    recty = rty("rc")
    @test CC.getName(CC.getAsCXXRecordDecl(recty)) == "Rec"
    @test CC.is_null_handle(CC.getAsComplexIntegerType(ty))
    @test CC.getName(CC.getAsRecordDecl(recty)) == "Rec"
    @test CC.getName(CC.getDecl(CC.getAsStructureType(recty))) == "Rec"
    @test CC.getName(CC.getAsTagDecl(recty)) == "Rec"
    @test CC.is_null_handle(CC.getAsUnionType(ty))
    @test CC.is_null_handle(CC.getPointeeCXXRecordDecl(rty("p")))

    # ---------------- BuiltinType isa_* ----------------
    bt = rty("gx")
    @test bt isa CC.BuiltinType
    bpreds = Function[CC.isa_BuiltinType_Void, CC.isa_BuiltinType_Bool, CC.isa_BuiltinType_Char_U,
                      CC.isa_BuiltinType_Char_S, CC.isa_BuiltinType_WChar_U, CC.isa_BuiltinType_WChar_S,
                      CC.isa_BuiltinType_Char8, CC.isa_BuiltinType_Char16, CC.isa_BuiltinType_Char32,
                      CC.isa_BuiltinType_SChar, CC.isa_BuiltinType_Short, CC.isa_BuiltinType_Int,
                      CC.isa_BuiltinType_Long, CC.isa_BuiltinType_LongLong, CC.isa_BuiltinType_Int128,
                      CC.isa_BuiltinType_UChar, CC.isa_BuiltinType_UShort, CC.isa_BuiltinType_UInt,
                      CC.isa_BuiltinType_ULong, CC.isa_BuiltinType_ULongLong, CC.isa_BuiltinType_UInt128,
                      CC.isa_BuiltinType_Float, CC.isa_BuiltinType_Double, CC.isa_BuiltinType_LongDouble,
                      CC.isa_BuiltinType_Float128, CC.isa_BuiltinType_Half, CC.isa_BuiltinType_BFloat16,
                      CC.isa_BuiltinType_Float16, CC.isa_BuiltinType_NullPtr]
    for fn in bpreds
        @test fn(bt) == (fn === CC.isa_BuiltinType_Int)
    end

    # ---------------- ComplexType ----------------
    cty = rty("cd")
    @test cty isa CC.ComplexType
    @test CC.getAsString(CC.getElementType(cty)) == "double"
    @test !CC.isSugared(cty)
    @test CC.getTypePtr(CC.desugar(cty)) == cty

    # ---------------- PointerType ----------------
    pty = rty("p")
    @test pty isa CC.PointerType
    @test CC.getAsString(CC.getPointeeType(pty)) == "int"
    @test !CC.isSugared(pty)
    @test CC.getTypePtr(CC.desugar(pty)) == pty

    # ---------------- ReferenceType / LValue / RValue ----------------
    lref = rty("r")
    @test lref isa CC.LValueReferenceType
    @test CC.getAsString(CC.getPointeeType(lref)) == "int"
    @test CC.getAsString(CC.getPointeeTypeAsWritten(lref)) == "int"
    @test !(CC.isInnerRef(lref))
    @test CC.isSpelledAsLValue(lref)
    @test !CC.isSugared(lref)
    @test CC.getTypePtr(CC.desugar(lref)) == lref
    rref = rty("rr")
    @test rref isa CC.RValueReferenceType
    @test CC.getAsString(CC.getPointeeType(rref)) == "int"
    @test !CC.isSugared(rref)
    @test CC.getTypePtr(CC.desugar(rref)) == rref

    # ---------------- MemberPointerType ----------------
    mpt = rty("mp")
    @test mpt isa CC.MemberPointerType
    @test CC.getAsString(CC.getPointeeType(mpt)) == "int"
    @test CC.getKind(CC.getQualifier(mpt)) == CC.CXNestedNameSpecifierKind_Type
    @test CC.getTypeClassName(CC.getAsType(CC.getQualifier(mpt))) == "Record"
    @test !CC.isSugared(mpt)
    @test CC.getTypePtr(CC.desugar(mpt)) == mpt
    @test CC.getName(CC.getMostRecentCXXRecordDecl(mpt)) == "Rec"
    @test CC.isMemberDataPointer(mpt)
    mfpt = rty("mfp")
    @test CC.isMemberFunctionPointer(mfpt)

    # ---------------- ArrayType + ConstantArrayType ----------------
    aty = rty("arr")
    @test aty isa CC.ConstantArrayType
    @test CC.getAsString(CC.getElementType(aty)) == "int"
    @test CC.getIndexTypeCVRQualifiers(aty) == 0
    @test CC.getSizeModifier(aty) == CC.LibClangEx.CXArraySizeModifier_Normal
    @test !CC.isSugared(aty)
    @test CC.getTypePtr(CC.desugar(aty)) == aty
    @test CC.is_null_handle(CC.getSizeExpr(aty))

    # ---------------- IncompleteArrayType ----------------
    ity = rty("iarr")
    @test ity isa CC.IncompleteArrayType
    @test !CC.isSugared(ity)
    @test CC.getTypePtr(CC.desugar(ity)) == ity

    # ---------------- VariableArrayType (VLA in a function body) ----------------
    f(I, "vlafn")
    vlabody = CC.resolve(CC.getBody(CC.FunctionDecl(get_decl(f))))
    local vaty = nothing
    for n in CC.subtree(vlabody)
        if n isa CC.DeclStmt
            for d in CC.getDecls(n)
                rd = CC.resolve(d)
                if rd isa CC.VarDecl
                    t = CC.resolve(CC.getTypePtr(CC.getType(rd)))
                    t isa CC.VariableArrayType && (vaty = t)
                end
            end
        end
    end
    @test vaty isa CC.VariableArrayType
    @test !CC.isSugared(vaty)
    @test CC.getTypePtr(CC.desugar(vaty)) == vaty
    @test !CC.is_null_handle(CC.getSizeExpr(vaty))

    # ---------------- FunctionType + FunctionProtoType ----------------
    fpt = fpt_of("fn5")
    @test fpt isa CC.FunctionProtoType
    @test CC.getAsString(CC.getReturnType(fpt)) == "int"
    # CC_C is the default on every x86_64 target CI runs; an explicit convention is an attribute
    @test CC.getCallConv(fpt) == CC.LibClangEx.CXCallingConv_CC_C
    @test !(CC.getCmseNSCallAttr(fpt))
    @test !(CC.getHasRegParm(fpt))
    @test !(CC.getNoReturnAttr(fpt))
    @test CC.getRegParmType(fpt) == 0
    @test !(CC.isConst(fpt))
    @test !(CC.isRestrict(fpt))
    @test !(CC.isVolatile(fpt))
    @test CC.getNumParams(fpt) == 2
    @test CC.getAsString(CC.getParamType(fpt, 0)) == "double"
    @test CC.getAsString(CC.getParamType(fpt, 1)) == "char"
    @test_throws AssertionError CC.getParamType(fpt, 2)
    @test !(CC.isNoThrow(fpt))
    @test !CC.isSugared(fpt)
    @test CC.getTypePtr(CC.desugar(fpt)) == fpt
    @test CC.is_null_handle(CC.getExceptionSpecDecl(fpt))
    @test CC.is_null_handle(CC.getExceptionSpecTemplate(fpt))
    @test CC.getNumExceptions(fpt) == 0
    @test CC.getExceptionSpecType(fpt) == CC.LibClangEx.CXExceptionSpecificationType_EST_None
    @test !(CC.hasDependentExceptionSpec(fpt))
    @test !(CC.hasDynamicExceptionSpec(fpt))
    @test !(CC.hasExceptionSpec(fpt))
    @test !(CC.hasInstantiationDependentExceptionSpec(fpt))
    @test !(CC.hasNoexceptExceptionSpec(fpt))
    @test !(CC.hasTrailingReturn(fpt))
    @test !(CC.isTemplateVariadic(fpt))
    @test !(CC.isVariadic(fpt))
    # `fpt` (`int fn5(double, char)`) has no exception spec, so the guard `if
    # getNumExceptions(fpt) > 0` that used to stand here was a branch that never ran — and
    # coverage cannot see that, it marks the line executed anyway. The empty case is asserted
    # outright above; the non-empty one needs a dynamic exception spec, which C++17 removed, so
    # it lives in its own C++14 interpreter in the getExceptionType block near the top.
    # a noexcept(expr) function reaches getNoexceptExpr
    fptne = fpt_of("fnne")
    @test !CC.is_null_handle(CC.getNoexceptExpr(fptne))
    # a variadic function makes isVariadic true
    @test CC.isVariadic(fpt_of("fnv")) == true

    # ---------------- DecayedType / AdjustedType (decayed function parameter) ----------------
    f(I, "g")
    gparm = CC.getParamDecl(CC.FunctionDecl(get_decl(f)), 0)
    dty = CC.resolve(CC.getTypePtr(CC.getType(gparm)))
    @test dty isa CC.DecayedType
    @test CC.getAsString(CC.getDecayedType(dty)) == "int *"
    @test CC.getAsString(CC.getPointeeType(dty)) == "int"
    @test CC.getAsString(CC.getOriginalType(dty)) == "int[10]"
    @test CC.getAsString(CC.getAdjustedType(dty)) == "int *"
    @test CC.isSugared(dty)
    @test CC.getAsString(CC.desugar(dty)) == "int *"

    # ---------------- DecltypeType ----------------
    dcty = rty("dd")
    @test dcty isa CC.DecltypeType
    @test CC.isSugared(dcty)
    @test !CC.is_null_handle(CC.getUnderlyingExpr(dcty))
    @test CC.getAsString(CC.getUnderlyingType(dcty)) == "int"
    @test CC.getAsString(CC.desugar(dcty)) == "int"

    # ---------------- AtomicType ----------------
    atty = rty("ai")
    @test atty isa CC.AtomicType
    @test !CC.isSugared(atty)
    @test CC.getTypePtr(CC.desugar(atty)) == atty
    @test CC.getAsString(CC.getValueType(atty)) == "int"

    # ---------------- UnaryTransformType ----------------
    utty = rty("ut")
    @test utty isa CC.UnaryTransformType
    @test CC.isSugared(utty)
    @test CC.isEnumeralType(CC.getTypePtr(CC.getBaseType(utty)))
    @test CC.isIntegerType(CC.getTypePtr(CC.getUnderlyingType(utty)))
    @test CC.getAsString(CC.desugar(utty)) == CC.getAsString(CC.getUnderlyingType(utty))

    # ---------------- UsingType ----------------
    usty = rty("uv")
    @test usty isa CC.UsingType
    @test CC.getName(CC.getTargetDecl(CC.getDecl(usty))) == "Tn"
    @test CC.isSugared(usty)
    @test CC.getAsString(CC.desugar(usty)) == "N::Tn"

    # ---------------- TypedefType ----------------
    tdty = rty("mi")
    @test tdty isa CC.TypedefType
    @test CC.getDecl(tdty) isa CC.TypedefNameDecl
    @test CC.getName(CC.getDecl(tdty)) == "myint"
    @test CC.isSugared(tdty)
    @test CC.getAsString(CC.desugar(tdty)) == "int"
    @test CC.getKind(CC.getQualifier(tdty)) == CC.CXNestedNameSpecifierKind_Null

    # ---------------- RecordType + TagType ----------------
    rrt = rty("rc")
    @test !CC.isTagOwned(rrt)
    @test CC.getKind(CC.getQualifier(rrt)) == CC.CXNestedNameSpecifierKind_Null
    @test rrt isa CC.RecordType
    @test CC.getName(CC.getDecl(rrt)) == "Rec"
    @test !CC.isSugared(rrt)
    # not sugar, though the canonical node is another one: this one records how it was written
    @test CC.desugar(rrt).ptr == CC.getCanonicalTagType(ctx, CC.getDecl(rrt)).ptr
    @test CC.hasConstFields(rrt)
    @test CC.getName(CC.getDecl(CC.TagType(rrt))) == "Rec"

    # ---------------- EnumType ----------------
    ety = rty("ev")
    @test ety isa CC.EnumType
    @test CC.getName(CC.getDecl(ety)) == "E"
    @test CC.isIntegerType(CC.getTypePtr(CC.getIntegerType(ety)))
    @test CC.getName(ety) == "E"
    @test !CC.isSugared(ety)
    @test CC.desugar(ety).ptr == CC.getCanonicalTagType(ctx, CC.getDecl(ety)).ptr

    # ---------------- TemplateSpecializationType ----------------
    tst = rty("si")
    @test tst isa CC.TemplateSpecializationType
    @test !(CC.isCurrentInstantiation(tst))
    @test !(CC.isTypeAlias(tst))
    # the ArrayRef and the count accessor are two readings of one list
    @test CC.getTemplateArguments(tst).Length == CC.getNumArgs(tst)
    @test CC.getNumArgs(tst) == 1
    @test CC.getKind(CC.getArg(tst, 0)) == CC.LibClangEx.CXTemplateArgument_Type
    @test CC.isSugared(tst)
    @test CC.getAsString(CC.desugar(tst)) == "struct STempl<int>"
    # an alias-template specialization exercises getAliasedType
    tsta = rty("at2")
    @test tsta isa CC.TemplateSpecializationType
    @test CC.isTypeAlias(tsta)
    @test CC.getAsString(CC.getAliasedType(tsta)) == "STempl<int>"

    # ---------------- template-pattern-only carriers ----------------
    f(I, "STempl")
    patt = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    local ttpt = nothing
    local injt = nothing
    for fld in CC.getFields(patt)
        ft = CC.resolve(CC.getTypePtr(CC.getType(fld)))
        ft isa CC.TemplateTypeParmType && (ttpt = ft)
        if ft isa CC.PointerType
            pn = CC.resolve(CC.getTypePtr(CC.getPointeeType(ft)))
            pn isa CC.InjectedClassNameType && (injt = pn)
        end
    end

    # TemplateTypeParmType
    @test ttpt isa CC.TemplateTypeParmType
    @test !CC.isSugared(ttpt)
    @test CC.getTypePtr(CC.desugar(ttpt)) == ttpt
    @test CC.getDecl(ttpt) isa CC.TemplateTypeParmDecl
    @test CC.getName(CC.getDecl(ttpt)) == "T"
    @test CC.getDepth(ttpt) == 0
    @test CC.getIndex(ttpt) == 0
    @test !(CC.isParameterPack(ttpt))

    # a nested template parameter is depth 1: an accessor stuck at 0 cannot tell T from U
    f(I, "NestOuter")
    outer_rec = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    inner_ctd = first(d for d in CC.decls(CC.castToDeclContext(outer_rec)) if d isa CC.AbstractClassTemplateDecl)
    @test CC.getName(inner_ctd) == "NestInner"
    inner_ttpt = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(CC.getTemplatedDecl(inner_ctd))))))
    @test inner_ttpt isa CC.TemplateTypeParmType
    @test CC.getDepth(inner_ttpt) == 1
    @test CC.getIndex(inner_ttpt) == 0
    @test CC.getName(CC.getDecl(inner_ttpt)) == "U"

    # InjectedClassNameType
    @test injt isa CC.InjectedClassNameType
    @test !CC.isSugared(injt)
    @test CC.desugar(injt).ptr == CC.getCanonicalTagType(ctx, CC.getDecl(injt)).ptr
    @test CC.getName(CC.getDecl(injt)) == "STempl"
    injd = CC.getDescribedClassTemplate(CC.getDecl(injt))
    cist = CC.getCanonicalInjectedSpecializationType(injd, ctx)
    @test CC.resolve(CC.getTypePtr(cist)) isa CC.TemplateSpecializationType
    @test !CC.is_null_handle(CC.getTemplateName(injt, ctx))

    # DependentSizedArrayType (template pattern S2 field a)
    f(I, "S2")
    p2 = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    dsaty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(p2)))))
    @test dsaty isa CC.DependentSizedArrayType
    @test !CC.isSugared(dsaty)
    @test CC.getTypePtr(CC.desugar(dsaty)) == dsaty
    @test !CC.is_null_handle(CC.getSizeExpr(dsaty))
    @test CC.getAsString(CC.getElementType(dsaty)) == "int"

    # DependentNameType (template pattern S3 field v)
    f(I, "S3")
    p3 = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    dnty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(p3)))))
    @test dnty isa CC.DependentNameType
    @test !CC.isSugared(dnty)
    @test CC.getTypePtr(CC.desugar(dnty)) == dnty
    @test CC.getName(CC.getIdentifier(dnty)) == "type"
    @test !CC.is_null_handle(CC.getQualifier(dnty))

    CC.dispose(f)
    CC.dispose(I)
end

@testset "QualType qualifier and classification tail" begin
    I = create_interpreter(String[])
    ctx = CC.get_ast_context(I)
    CC.parse(I, """
    struct QtPod { int a; double b; };
    struct QtNonPod { QtNonPod(); ~QtNonPod(); int a; };
    typedef int qt_alias;
    QtPod qt_pod_v;
    QtNonPod qt_nonpod_v;
    qt_alias qt_alias_v;
    int qt_plain = 1;
    const int qt_const = 2;
    int &qt_ref = qt_plain;
    """)
    f = DeclFinder(I)
    qtof(name) = (@assert f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    plain = qtof("qt_plain")
    cqual = qtof("qt_const")

    # qualifier encodings: the full Qualifiers set vs the CVR-only subset
    @test CC.hasConst(CC.getQualifiersAsOpaqueValue(cqual))
    @test !CC.hasConst(CC.getQualifiersAsOpaqueValue(plain))
    @test CC.getQualifiersAsOpaqueValue(cqual) != CC.getQualifiersAsOpaqueValue(plain)
    @test CC.getLocalFastQualifiers(cqual) == CC.getCVRQualifiers(cqual)
    @test CC.getLocalFastQualifiers(cqual) != 0
    @test CC.getLocalFastQualifiers(plain) == 0
    @test CC.hasAddressSpace(plain) == false
    @test CC.getAddressSpace(plain) == CC.LibClangEx.CXLangAS_Default

    # qualifier ordering
    @test CC.isMoreQualifiedThan(cqual, plain, ctx)
    @test !CC.isMoreQualifiedThan(plain, cqual, ctx)
    @test CC.isAtLeastAsQualifiedAs(cqual, plain, ctx)
    @test CC.isAtLeastAsQualifiedAs(plain, plain, ctx)
    @test !CC.isAtLeastAsQualifiedAs(plain, cqual, ctx)
    # both read the qualifiers of both operands, which a null QualType does not have
    @test_throws AssertionError CC.isMoreQualifiedThan(CC.QualType(C_NULL), plain, ctx)
    @test_throws AssertionError CC.isMoreQualifiedThan(plain, CC.QualType(C_NULL), ctx)
    @test_throws AssertionError CC.isAtLeastAsQualifiedAs(CC.QualType(C_NULL), plain, ctx)
    @test_throws AssertionError CC.isAtLeastAsQualifiedAs(plain, CC.QualType(C_NULL), ctx)

    # reference stripping / paren stripping are identities on a plain int
    @test CC.getNonReferenceType(qtof("qt_ref")).ptr == plain.ptr
    @test CC.IgnoreParens(plain).ptr == plain.ptr

    # sugar removal through a typedef: one step peels the elaborated layer and
    # leaves the typedef, a second reaches the builtin; getDesugaredType goes
    # all the way in one call
    alias = qtof("qt_alias_v")
    step1 = CC.getSingleStepDesugaredType(alias, ctx)
    @test CC.get_name(CC.getSingleStepDesugaredType(step1, ctx)) == "int"
    @test CC.get_name(CC.getDesugaredType(alias, ctx)) == "int"
    @test CC.get_name(CC.getDesugaredType(plain, ctx)) == "int"

    # POD / trivial classification
    pod = qtof("qt_pod_v")
    nonpod = qtof("qt_nonpod_v")
    @test CC.isPODType(pod, ctx) == true
    @test CC.isPODType(nonpod, ctx) == false
    @test CC.isCXX98PODType(pod, ctx)
    @test CC.isCXX11PODType(pod, ctx)
    @test CC.isTrivialType(pod, ctx) == true
    @test CC.isTrivialType(nonpod, ctx) == false
    @test CC.isTriviallyCopyableType(pod, ctx) == true
    @test CC.isTriviallyCopyConstructibleType(pod, ctx)
    @test CC.isConstant(cqual, ctx)

    # destruction kind: none for a POD, a C++ destructor for the non-POD
    @test CC.isDestructedType(pod) == CC.LibClangEx.CXDestructionKind_DK_none
    @test CC.isDestructedType(nonpod) == CC.LibClangEx.CXDestructionKind_DK_cxx_destructor

    dispose(f)
    dispose(I)
end

@testset "Type core queries" begin
    I = CC.create_interpreter()
    ctx = CC.get_ast_context(I)

    intty = CC.get_builtin_type(ctx, CC.IntTy)
    voidty = CC.get_builtin_type(ctx, CC.VoidTy)
    boolty = CC.get_builtin_type(ctx, CC.BoolTy)
    fltty = CC.get_builtin_type(ctx, CC.FloatTy)

    # object / completeness classification
    @test CC.isObjectType(intty)
    @test !CC.isObjectType(voidty)
    @test CC.isIncompleteOrObjectType(intty)
    @test CC.isIncompleteType(voidty)
    @test !CC.isIncompleteType(intty)
    @test CC.get_definition_if_incomplete(intty) === nothing

    # the ASTContext-taking predicate
    @test CC.isIntegralType(intty, ctx)
    @test !CC.isIntegralType(voidty, ctx)

    # dependence bits
    @test !CC.containsErrors(intty)
    @test !CC.containsUnexpandedParameterPack(intty)

    # builtin / placeholder queries
    @test !CC.isBitIntType(intty)
    @test !CC.isPlaceholderType(intty)
    @test CC.getAsPlaceholderType(intty).ptr == C_NULL

    # scalar classification (precondition: isScalarType)
    @test CC.getScalarTypeKind(intty) == CC.LibClangEx.CXScalarTypeKind_STK_Integral
    @test CC.getScalarTypeKind(boolty) == CC.LibClangEx.CXScalarTypeKind_STK_Bool
    @test CC.getScalarTypeKind(fltty) == CC.LibClangEx.CXScalarTypeKind_STK_Floating

    # navigation helpers -- a non-array type is its own base element type
    @test CC.getBaseElementTypeUnsafe(intty).ptr == intty.ptr
    @test CC.getAsArrayTypeUnsafe(intty).ptr == C_NULL
    @test !CC.is_null_handle(CC.getLocallyUnqualifiedSingleStepDesugaredType(intty))

    @test CC.getTypeClassName(intty) == "Builtin"

    CC.dispose(I)
end

@testset "type-sub accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int tsub_arr[7];
    int tsub_fn(double, char);
    struct TsubRec { int m; };
    TsubRec tsub_rec;
    typedef int tsub_v4i __attribute__((vector_size(16)));
    tsub_v4i tsub_vec;
    int *_Nonnull tsub_nn = nullptr;
    auto tsub_auto = 3;
    void tsub_vla(int n) { int v[n]; (void)v; }
    template <int N> struct TsubS2 { int a[N]; };
    template <class... Ts> struct TsubHold { void tsub_mf(Ts... zs); };
    """)
    f = DeclFinder(I)
    rvar(name) = (f(I, name); CC.resolve(get_decl(f)))
    rty(name) = CC.resolve(CC.getTypePtr(CC.getType(rvar(name))))

    # ConstantArrayType::getSize -> caller-owned LLVMGenericValueRef (MARSHALLING.md §1)
    aty = rty("tsub_arr")
    @test aty isa CC.ConstantArrayType
    gv = CC.getSize(aty)
    @test gv != C_NULL
    aty_size = LLVM.adopt(LLVM.GenericValue(gv))
    @test convert(UInt64, aty_size) == 7
    LLVM.dispose(aty_size)
    # The narrowed twin reads the same extent with no LLVM-C round trip and no disposal.
    @test CC.getZExtSize(aty) == 7

    # a complete record is not being defined
    rec = rty("tsub_rec")
    @test rec isa CC.RecordType
    @test CC.isBeingDefined(CC.getDecl(rec)) == false

    # FunctionProtoType: unqualified free function, no consumed parameters.
    # The out-of-range index exercises the restated clang assert (Invariant 3).
    fpt = CC.resolve(CC.getTypePtr(CC.getType(rvar("tsub_fn"))))
    @test fpt isa CC.FunctionProtoType
    @test CC.getMethodQuals(fpt) == 0
    @test CC.isParamConsumed(fpt, 0) == false
    @test CC.isParamConsumed(fpt, 1) == false
    @test_throws AssertionError CC.isParamConsumed(fpt, 2)

    # VectorType through the typedef's underlying type
    vsug = rty("tsub_vec")
    vt = vsug isa CC.TypedefType ? CC.resolve(CC.getTypePtr(CC.desugar(vsug))) : vsug
    @test vt isa CC.VectorType
    @test CC.getNumElements(vt) == 4
    @test CC.resolve(CC.getTypePtr(CC.getElementType(vt))) isa CC.BuiltinType
    @test CC.isSugared(vt) == false
    @test CC.getTypePtr(CC.desugar(vt)) == vt

    # AttributedType: the _Nonnull nullability attribute wraps `int *`
    nn = rty("tsub_nn")
    @test nn isa CC.AttributedType
    @test CC.isSugared(nn) == true
    @test CC.resolve(CC.getTypePtr(CC.getModifiedType(nn))) isa CC.PointerType
    @test CC.resolve(CC.getTypePtr(CC.getEquivalentType(nn))) isa CC.PointerType
    @test CC.desugar(nn).ptr == CC.getEquivalentType(nn).ptr

    # AutoType: plain deduced `auto`, unconstrained
    aut = rty("tsub_auto")
    @test aut isa CC.AutoType
    @test CC.isConstrained(aut) == false
    @test CC.isDecltypeAuto(aut) == false
    @test CC.isGNUAutoType(aut) == false
    @test CC.is_null_handle(CC.getTypeConstraintConcept(aut))
    @test CC.isDeduced(aut) == true          # inherited AbstractDeducedType method

    # VariableArrayType::getBracketsRange (VLA declared in a function body)
    f(I, "tsub_vla")
    vlabody = CC.resolve(CC.getBody(CC.FunctionDecl(get_decl(f))))
    local vaty = nothing
    for n in CC.subtree(vlabody)
        if n isa CC.DeclStmt
            for d in CC.getDecls(n)
                rd = CC.resolve(d)
                if rd isa CC.VarDecl
                    t = CC.resolve(CC.getTypePtr(CC.getType(rd)))
                    t isa CC.VariableArrayType && (vaty = t)
                end
            end
        end
    end
    @test vaty isa CC.VariableArrayType
    @test CC.getSizeModifier(vaty) == CC.CXArraySizeModifier_Normal

    # DependentSizedArrayType (template pattern field)
    f(I, "TsubS2")
    p2 = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    dsaty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(p2)))))
    @test dsaty isa CC.DependentSizedArrayType
    @test !CC.is_null_handle(CC.getSizeExpr(dsaty))

    # PackExpansionType: the parameter type `Ts... zs` of the member function
    f(I, "TsubHold")
    hdc = CC.castToDeclContext(CC.getTemplatedDecl(CC.resolve(get_decl(f))))
    local pet = nothing
    for d in CC.decls(hdc)
        d isa CC.CXXMethodDecl || continue
        fd = CC.FunctionDecl(d)
        CC.getNumParams(fd) > 0 || continue
        t = CC.resolve(CC.getTypePtr(CC.getType(CC.getParamDecl(fd, 0))))
        t isa CC.PackExpansionType && (pet = t)
    end
    @test pet isa CC.PackExpansionType
    @test CC.resolve(CC.getTypePtr(CC.getPattern(pet))) isa CC.TemplateTypeParmType
    @test CC.getNumExpansions(pet) === nothing

    dispose(I)
end

@testset "Qualifiers encoding and the QualType qualifier tail" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    const int qtl_ci = 0;
    volatile int qtl_vi = 0;
    int qtl_gx = 0;
    struct QtlPlain { int m; };
    struct QtlPoly { int m; virtual void qtl_vf() {} };
    struct QtlIncomplete;
    QtlPlain qtl_plain;
    QtlPoly qtl_poly;
    QtlPoly *qtl_pp_poly;
    QtlPlain *qtl_pp_plain;
    QtlIncomplete *qtl_pp_inc;
    QtlPoly &qtl_rr_poly = *qtl_pp_poly;
    """)
    f = CC.DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(CC.get_decl(f))))

    # Qualifiers has no carrier struct: it crosses as its opaque unsigned
    # encoding, so every wrapper below dispatches on Integer.
    q0 = CC.fromCVRMask(0)
    @test CC.empty(q0)
    @test !CC.hasConst(q0)
    @test !CC.hasVolatile(q0)
    @test !CC.hasRestrict(q0)
    @test CC.getCVRQualifiers(q0) == 0
    @test isempty(CC.getAsString(q0))
    @test_throws AssertionError CC.fromCVRMask(8)

    qc = CC.withConst(q0)
    qv = CC.withVolatile(q0)
    qr = CC.withRestrict(q0)
    @test CC.hasConst(qc)
    @test !CC.empty(qc)
    @test CC.hasVolatile(qv)
    @test CC.hasRestrict(qr)
    @test occursin("const", CC.getAsString(qc))

    qcv = CC.withVolatile(qc)
    @test CC.hasConst(qcv) && CC.hasVolatile(qcv)
    @test CC.fromCVRMask(CC.getCVRQualifiers(qcv)) == qcv
    @test CC.compatiblyIncludes(qcv, qc, CC.get_ast_context(I))
    @test !CC.compatiblyIncludes(qc, qcv, CC.get_ast_context(I))
    @test CC.isStrictSupersetOf(qcv, qc)
    @test !CC.isStrictSupersetOf(qc, qcv)
    @test !CC.hasAddressSpace(qcv)
    @test CC.getAddressSpace(q0) == CC.LibClangEx.CXLangAS_Default

    # QualType -> the same Qualifiers encoding, then the classification tail.
    @test CC.getLocalQualifiers(qt("qtl_ci")) == CC.getQualifiersAsOpaqueValue(qt("qtl_ci"))
    @test CC.hasConst(CC.getLocalQualifiers(qt("qtl_ci")))
    @test CC.hasVolatile(CC.getLocalQualifiers(qt("qtl_vi")))
    @test CC.empty(CC.getLocalQualifiers(qt("qtl_gx")))

    @test CC.isReferenceable(qt("qtl_gx"))
    @test !CC.is_null_handle(CC.getAtomicUnqualifiedType(qt("qtl_ci")))
    @test !CC.hasQualifiers(CC.getAtomicUnqualifiedType(qt("qtl_ci")))

    id = CC.getBaseTypeIdentifier(qt("qtl_plain"))
    @test CC.getName(id) == "QtlPlain"

    # Both reach the POINTEE class, so a class type named directly answers
    # false/true no matter how it is defined; only a pointer or reference sees
    # the class. An incomplete pointee answers true both ways.
    @test !CC.mayBeDynamicClass(qt("qtl_poly"))
    @test CC.mayBeNotDynamicClass(qt("qtl_poly"))

    @test CC.mayBeDynamicClass(qt("qtl_pp_poly"))
    @test !CC.mayBeNotDynamicClass(qt("qtl_pp_poly"))
    @test CC.mayBeDynamicClass(qt("qtl_rr_poly"))
    @test !CC.mayBeNotDynamicClass(qt("qtl_rr_poly"))

    @test !CC.mayBeDynamicClass(qt("qtl_pp_plain"))
    @test CC.mayBeNotDynamicClass(qt("qtl_pp_plain"))
    @test !CC.mayBeDynamicClass(qt("qtl_gx"))
    @test CC.mayBeNotDynamicClass(qt("qtl_gx"))

    @test CC.mayBeDynamicClass(qt("qtl_pp_inc"))
    @test CC.mayBeNotDynamicClass(qt("qtl_pp_inc"))

    dispose(I)
end

@testset "Type/QualType/Qualifiers -- literal, layout and fast-qualifier tail" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    struct WL9Pod { int a; double b; };
    struct WL9Mixed { public: int a; private: int b; };
    struct WL9NonLit { ~WL9NonLit() {} int a; };
    const int wl9ci = 0;
    int wl9i = 0;
    int wl9i2 = 1;
    double wl9d = 0.0;
    WL9Pod wl9pod;
    WL9Mixed wl9mixed;
    WL9NonLit wl9nonlit;
    """)
    ctx = CC.get_ast_context(I)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))
    tp(name) = CC.getTypePtr(qt(name))

    # Qualifiers: the fast/non-fast split, round-tripped through the opaque encoding.
    @test CC.fromFastMask(0x7) == CC.fromCVRMask(0x7)
    @test CC.getFastQualifiers(CC.fromFastMask(0x5)) == 0x5
    @test CC.hasFastQualifiers(CC.fromFastMask(0x1))
    @test !CC.hasFastQualifiers(CC.fromFastMask(0x0))
    @test !CC.hasNonFastQualifiers(CC.fromFastMask(0x7))
    @test CC.getNonFastQualifiers(CC.fromFastMask(0x7)) == 0x0
    @test_throws AssertionError CC.fromFastMask(8)

    # QualType: local CVR bits come straight off the inline fast-qualifier field.
    constmask = CC.getLocalCVRQualifiers(qt("wl9ci"))
    @test constmask == CC.getLocalFastQualifiers(qt("wl9ci"))
    @test CC.hasConst(CC.fromFastMask(constmask))
    @test CC.getLocalCVRQualifiers(qt("wl9i")) == 0x0
    @test !CC.hasLocalNonFastQualifiers(qt("wl9i"))
    @test CC.hasLocalNonFastQualifiers(qt("wl9ci")) == false

    # QualType: canonical-as-param, storage constness, trivial equality comparison.
    @test CC.isCanonicalAsParam(CC.getCanonicalType(qt("wl9i")))
    @test !CC.isCanonicalAsParam(qt("wl9ci"))
    @test !(CC.isCanonicalAsParam(qt("wl9pod")))
    @test !CC.isConstantStorage(qt("wl9i"), ctx, false, false)
    @test CC.isConstantStorage(qt("wl9ci"), ctx, false, false)

    # QualType: CVR construction and pack-expansion stripping.
    ci = CC.withCVRQualifiers(qt("wl9i"), constmask)
    @test CC.isConstQualified(ci)
    @test !CC.isConstQualified(qt("wl9i"))
    @test_throws AssertionError CC.withCVRQualifiers(qt("wl9i"), 8)
    @test CC.getAsString(CC.getNonPackExpansionType(qt("wl9i"))) == CC.getAsString(qt("wl9i"))

    # Type: literal / standard-layout / structural classification.
    ity = tp("wl9i")
    @test CC.isLiteralType(ity, ctx)
    @test CC.isStandardLayoutType(ity)
    @test CC.isStructuralType(ity)
    @test CC.isStandardLayoutType(tp("wl9pod"))
    @test !CC.isStandardLayoutType(tp("wl9mixed"))
    @test !CC.isLiteralType(tp("wl9nonlit"), ctx)
    @test CC.isStructuralType(tp("wl9pod"))

    # Type: exactly one BuiltinType::Kind matches `int`; the value itself is host-internal.
    # The scan must run well past the "obvious" small range — the Kind enum stamps the
    # OpenCL/SVE/RVV image and vector types first, so the C and C++ builtins sit in the 400s.
    kinds = filter(k -> CC.isSpecificBuiltinType(ity, k), 0:1023)
    @test length(kinds) == 1
    @test CC.isSpecificBuiltinType(tp("wl9i2"), only(kinds))
    @test !CC.isSpecificBuiltinType(tp("wl9d"), only(kinds))
    @test !CC.isSpecificBuiltinType(tp("wl9pod"), only(kinds))

    # Type: placeholder / target-specific negatives and the contained-auto probe.
    @test !CC.isNonOverloadPlaceholderType(ity)
    @test !CC.isIbm128Type(ity)
    @test !CC.isSizelessVectorType(ity)
    @test CC.isSizelessVectorType(tp("wl9pod")) == false
    @test CC.is_null_handle(CC.getContainedAutoType(ity))
    @test CC.getContainedDeducedType(ity).ptr == C_NULL

    dispose(I)
end

@testset "type-c payload accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int tc_i = 0;
    double tc_d = 0.0;
    unsigned tc_u = 0u;
    typedef int tc_v4i __attribute__((vector_size(16)));
    tc_v4i tc_vec;
    int *_Nonnull tc_nn = nullptr;
    typedef int tc_myint; tc_myint tc_td = 0;
    namespace tc_ns { typedef int tc_tn; }
    using tc_ns::tc_tn; tc_tn tc_using = 0;
    int tc_fn(double, char);
    auto tc_auto = 3;
    decltype(auto) tc_dauto = 3;
    __auto_type tc_gauto = 3;
    """)
    ctx = CC.get_ast_context(I)
    f = DeclFinder(I)
    rvar(name) = (f(I, name); CC.resolve(get_decl(f)))
    rty(name) = CC.resolve(CC.getTypePtr(CC.getType(rvar(name))))

    # BuiltinType: signed int classifies as integer, signed, non-float
    bi = rty("tc_i")
    @test bi isa CC.BuiltinType
    @test CC.isInteger(bi) == true
    @test CC.isSignedInteger(bi) == true
    @test CC.isUnsignedInteger(bi) == false
    @test CC.isFloatingPoint(bi) == false
    @test CC.isSVEBool(bi) == false
    @test CC.isSVECount(bi) == false
    @test CC.isSugared(bi) == false
    @test CC.getTypePtr(CC.desugar(bi)) == bi

    # BuiltinType: double is floating-point; unsigned is unsigned-integer
    bd = rty("tc_d")
    @test bd isa CC.BuiltinType
    @test CC.isFloatingPoint(bd) == true
    @test CC.isInteger(bd) == false
    bu = rty("tc_u")
    @test bu isa CC.BuiltinType
    @test CC.isUnsignedInteger(bu) == true
    @test CC.isSignedInteger(bu) == false

    # VectorType::getVectorKind via the vector_size typedef's underlying type
    vsug = rty("tc_vec")
    vt = vsug isa CC.TypedefType ? CC.resolve(CC.getTypePtr(CC.desugar(vsug))) : vsug
    @test vt isa CC.VectorType
    @test CC.getVectorKind(vt) == CC.LibClangEx.CXVectorKind_Generic

    # FunctionType::getCallResultType — int(double, char) yields an int result
    fpt = rty("tc_fn")
    @test fpt isa CC.FunctionProtoType
    crt = CC.getCallResultType(fpt, ctx)
    @test CC.getAsString(crt) == "int"
    @test CC.resolve(CC.getTypePtr(crt)) isa CC.BuiltinType

    # AttributedType: the _Nonnull nullability attribute
    nn = rty("tc_nn")
    @test nn isa CC.AttributedType
    @test CC.isQualifier(nn)
    @test CC.isMSTypeSpec(nn) == false
    @test CC.isWebAssemblyFuncrefSpec(nn) == false
    @test CC.isCallingConv(nn) == false

    # TypedefType::typeMatchesDecl — a plain typedef's type matches its decl
    td = rty("tc_td")
    @test td isa CC.TypedefType
    @test CC.typeMatchesDecl(td) == true

    # UsingType: the type it desugars to is the one its shadow declaration targets
    us = rty("tc_using")
    @test us isa CC.UsingType
    @test CC.getName(CC.getDecl(us)) == "tc_tn"
    @test CC.getAsString(CC.desugar(us)) == "tc_ns::tc_tn"
    # rebuilding it from its own parts finds the same uniqued node
    again = CC.getUsingType(ctx, CC.getKeyword(us), CC.getQualifier(us), CC.getDecl(us))
    @test CC.getTypePtr(again).ptr == us.ptr

    # AutoType::getKeyword across the three keyword spellings
    for (nm, kw) in
        (("tc_auto", CC.LibClangEx.CXAutoTypeKeyword_Auto), ("tc_dauto", CC.LibClangEx.CXAutoTypeKeyword_DecltypeAuto),
         ("tc_gauto", CC.LibClangEx.CXAutoTypeKeyword_GNUAutoType))
        @assert f(I, nm) "lookup failed: $nm"
        t = CC.resolve(CC.getTypePtr(CC.getType(CC.resolve(get_decl(f)))))
        @test t isa CC.AutoType
        @test CC.getKeyword(t) == kw
    end

    CC.dispose(f)
    CC.dispose(I)
end

@testset "type-d payload accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    struct TdRec { int m; };
    TdRec td_rec;
    int td_fn(double a, char b);
    int td_arr[4];
    void td_vla(int n) { int v[n]; (void)v; }
    template <class T> struct TdParm { T td_field; };
    template <int N> struct TdArr { int td_a[N]; };
    template <class... Ts> struct TdHold { void td_mf(Ts... zs); };
    """)
    f = DeclFinder(I)
    rvar(name) = (f(I, name); CC.resolve(get_decl(f)))
    rty(name) = CC.resolve(CC.getTypePtr(CC.getType(rvar(name))))

    # TypeWithKeyword::getKeyword (a RecordType is a TypeWithKeyword)
    ety = rty("td_rec")
    @test ety isa CC.RecordType
    @test CC.getKeyword(ety) == CC.LibClangEx.CXElaboratedTypeKeyword_None

    # Type::getLinkage / getVisibility -- shape only (host-decided enum value)
    rec = ety
    @test rec isa CC.RecordType
    @test CC.getLinkage(rec) == CC.LibClangEx.CXLinkage_External
    @test CC.getVisibility(rec) == CC.LibClangEx.CXVisibility_DefaultVisibility

    # ArrayType::getIndexTypeQualifiers -- empty qualifiers encode to 0
    aty = rty("td_arr")
    @test aty isa CC.ConstantArrayType
    @test CC.getIndexTypeQualifiers(aty) == 0

    # FunctionProtoType::getEllipsisLoc / hasExtParameterInfos
    fpt = CC.resolve(CC.getTypePtr(CC.getType(rvar("td_fn"))))
    @test fpt isa CC.FunctionProtoType
    @test CC.is_null_handle(CC.getEllipsisLoc(fpt))
    @test !(CC.hasExtParameterInfos(fpt))

    # VariableArrayType::getSizeExpr (VLA in a function body)
    f(I, "td_vla")
    local vaty = nothing
    for n in CC.subtree(CC.resolve(CC.getBody(CC.FunctionDecl(get_decl(f)))))
        if n isa CC.DeclStmt
            for d in CC.getDecls(n)
                rd = CC.resolve(d)
                if rd isa CC.VarDecl
                    t = CC.resolve(CC.getTypePtr(CC.getType(rd)))
                    t isa CC.VariableArrayType && (vaty = t)
                end
            end
        end
    end
    @test vaty isa CC.VariableArrayType
    @test CC.getAsString(CC.getType(CC.getSizeExpr(vaty))) == "int"

    # DependentSizedArrayType::getSizeExpr (template pattern field)
    f(I, "TdArr")
    parr = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    dsaty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(parr)))))
    @test dsaty isa CC.DependentSizedArrayType
    @test CC.resolve(CC.getSizeExpr(dsaty)) isa CC.DeclRefExpr

    # TemplateTypeParmType::getIdentifier (`T` field of the template pattern)
    f(I, "TdParm")
    pparm = CC.getTemplatedDecl(CC.resolve(get_decl(f)))
    ttpt = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(pparm)))))
    @test ttpt isa CC.TemplateTypeParmType
    @test CC.getName(CC.getIdentifier(ttpt)) == "T"

    # PackExpansionType::isSugared / desugar (the `Ts... zs` parameter type)
    f(I, "TdHold")
    hdc = CC.castToDeclContext(CC.getTemplatedDecl(CC.resolve(get_decl(f))))
    local pet = nothing
    for d in CC.decls(hdc)
        d isa CC.CXXMethodDecl || continue
        fd = CC.FunctionDecl(d)
        CC.getNumParams(fd) > 0 || continue
        t = CC.resolve(CC.getTypePtr(CC.getType(CC.getParamDecl(fd, 0))))
        t isa CC.PackExpansionType && (pet = t)
    end
    @test pet isa CC.PackExpansionType
    @test !CC.isSugared(pet)
    @test CC.getTypePtr(CC.desugar(pet)) == pet

    dispose(f)
    dispose(I)
end

@testset "type-e payload accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int te_i;
    const int te_ci = 0;
    volatile int te_vi = 0;
    int te_fn(double a, char b);
    void te_void();
    struct TeQ {
        void te_plain();
        void te_lref() &;
        void te_rref() &&;
        void te_nx() noexcept;
    };
    """)
    f = DeclFinder(I)
    ctx = CC.get_ast_context(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))
    fty(name) = (f(I, name); CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(get_decl(f))))))

    # Type -- the sizeless-builtin / WebAssembly / OpenCL probes, all false for plain `int`
    ity = CC.getTypePtr(qt("te_i"))
    @test CC.isSVESizelessBuiltinType(ity) == false
    @test CC.isRVVSizelessBuiltinType(ity) == false
    @test CC.isWebAssemblyExternrefType(ity) == false
    @test CC.isWebAssemblyTableType(ity) == false
    @test CC.isExtVectorBoolType(ity) == false
    @test CC.isPipeType(ity) == false

    # QualType -- the non-trivial-C-struct family
    @test CC.isNonTrivialToPrimitiveDefaultInitialize(qt("te_i")) ==
          CC.LibClangEx.CXPrimitiveDefaultInitializeKind_PDIK_Trivial
    @test CC.isNonTrivialToPrimitiveCopy(qt("te_i")) == CC.LibClangEx.CXPrimitiveCopyKind_PCK_Trivial
    @test CC.isNonTrivialToPrimitiveCopy(qt("te_vi")) == CC.LibClangEx.CXPrimitiveCopyKind_PCK_VolatileTrivial
    @test CC.isNonTrivialToPrimitiveDestructiveMove(qt("te_i")) == CC.LibClangEx.CXPrimitiveCopyKind_PCK_Trivial
    @test CC.hasNonTrivialToPrimitiveDefaultInitializeCUnion(qt("te_i")) == false
    @test CC.hasNonTrivialToPrimitiveDestructCUnion(qt("te_i")) == false
    @test CC.hasNonTrivialToPrimitiveCopyCUnion(qt("te_i")) == false

    # QualType::isCForbiddenLValueType -- `void` is forbidden, `int` is not
    @test CC.isCForbiddenLValueType(qt("te_i")) == false
    vfty = fty("te_void")
    @test vfty isa CC.FunctionProtoType
    @test CC.isCForbiddenLValueType(CC.getReturnType(vfty)) == true

    # QualType::getNonLValueExprType -- top-level cv drops off a non-class type in C++
    @test CC.getAsString(qt("te_ci")) == "const int"
    @test CC.getAsString(CC.getNonLValueExprType(qt("te_ci"), ctx)) == "int"

    # FunctionProtoType -- ref-qualifier, noexcept classification, SME bitmask
    fpt = fty("te_fn")
    @test fpt isa CC.FunctionProtoType
    @test CC.getRefQualifier(fpt) == CC.LibClangEx.CXRefQualifierKind_RQ_None
    @test CC.canThrow(fpt) == CC.LibClangEx.CXCanThrowResult_CT_Can
    @test CC.getAArch64SMEAttributes(fpt) == 0

    f(I, "TeQ")
    dc = CC.castToDeclContext(CC.resolve(get_decl(f)))
    rqs = Set{Any}()
    cts = Set{Any}()
    for d in CC.decls(dc)
        d isa CC.CXXMethodDecl || continue
        t = CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(d))))
        t isa CC.FunctionProtoType || continue
        push!(rqs, CC.getRefQualifier(t))
        push!(cts, CC.canThrow(t))
    end
    @test CC.LibClangEx.CXRefQualifierKind_RQ_LValue in rqs
    @test CC.LibClangEx.CXRefQualifierKind_RQ_RValue in rqs
    @test CC.LibClangEx.CXCanThrowResult_CT_Cannot in cts

    # FunctionType::getNameForCallConv -- a static over the mirrored CallingConv enum
    @test CC.getNameForCallConv(CC.LibClangEx.CXCallingConv_CC_C) == "cdecl"

    # TypeSourceInfo::getType / overrideType on a freshly built TypeSourceInfo
    f(I, "te_i")
    ivd = CC.resolve(get_decl(f))
    tsi = CC.getTrivialTypeSourceInfo(ctx, CC.getType(ivd), CC.getLocation(ivd))
    @test CC.getAsString(CC.getType(tsi)) == "int"
    CC.overrideType(tsi, qt("te_ci"))
    @test CC.getAsString(CC.getType(tsi)) == "const int"

    dispose(f)
    dispose(I)
end

@testset "type-f payload accessors" begin
    LX = CC.LibClangEx
    I = create_interpreter(String[])
    CC.parse(I, """
    int tf_i;
    const int tf_ci = 0;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    # Qualifiers -- hasOnly* separates an exact set from a superset
    q0 = CC.fromCVRMask(0)
    qc = CC.withConst(q0)
    qv = CC.withVolatile(q0)
    qr = CC.withRestrict(q0)
    qcv = CC.withVolatile(qc)
    @test CC.hasOnlyConst(qc) == true
    @test CC.hasOnlyConst(qcv) == false
    @test CC.hasOnlyVolatile(qv) == true
    @test CC.hasOnlyVolatile(qcv) == false
    @test CC.hasOnlyRestrict(qr) == true
    @test CC.hasOnlyRestrict(qcv) == false

    # Qualifiers -- the CVR/unaligned/emptiness probes
    @test CC.hasCVRQualifiers(q0) == false
    @test CC.hasCVRQualifiers(qcv) == true
    @test CC.getCVRUQualifiers(q0) == 0
    @test CC.getCVRUQualifiers(qcv) == CC.getCVRQualifiers(qcv)
    @test CC.hasUnaligned(qcv) == false
    @test CC.hasQualifiers(q0) == false
    @test CC.hasQualifiers(qcv) == true
    @test CC.hasQualifiers(qcv) == !CC.empty(qcv)

    # Qualifiers -- the address-space tail; a CVR-only set carries LangAS::Default
    @test CC.withoutAddressSpace(qcv) == qcv
    @test CC.hasAddressSpace(CC.withoutAddressSpace(qcv)) == false
    @test CC.hasTargetSpecificAddressSpace(qcv) == false
    @test CC.getAddressSpaceAttributePrintValue(qcv) == 0
    ctx = CC.get_ast_context(I)
    @test CC.isAddressSpaceSupersetOf(LX.CXLangAS_opencl_global, LX.CXLangAS_opencl_global, ctx) == true
    @test CC.isAddressSpaceSupersetOf(LX.CXLangAS_opencl_generic, LX.CXLangAS_opencl_global, ctx) == true
    @test CC.isAddressSpaceSupersetOf(LX.CXLangAS_opencl_global, LX.CXLangAS_opencl_generic, ctx) == false
    @test CC.getAddrSpaceAsString(LX.CXLangAS_Default) == ""
    @test occursin("global", CC.getAddrSpaceAsString(LX.CXLangAS_opencl_global))

    # QualType -- the fast-qualifier constructors, read back through getAsString
    plain = qt("tf_i")
    ci = qt("tf_ci")
    @test CC.getLocalFastQualifiers(plain) == 0
    @test CC.getAsString(CC.withFastQualifiers(plain, CC.getCVRQualifiers(qc))) == "const int"
    @test CC.getAsString(CC.withoutLocalFastQualifiers(ci)) == "int"
    @test CC.getAsString(CC.withExactLocalFastQualifiers(ci, 0)) == "int"
    vol = CC.withExactLocalFastQualifiers(ci, CC.getCVRQualifiers(qv))
    @test CC.isLocalVolatileQualified(vol) == true
    @test CC.isLocalConstQualified(vol) == false
    @test_throws AssertionError CC.withFastQualifiers(plain, 8)
    @test_throws AssertionError CC.withExactLocalFastQualifiers(plain, 8)

    # TypeWithKeyword -- the static keyword <-> tag-kind conversions
    @test CC.getKeywordForTagTypeKind(LX.CXTagTypeKind_Struct) == LX.CXElaboratedTypeKeyword_Struct
    @test CC.getKeywordForTagTypeKind(LX.CXTagTypeKind_Enum) == LX.CXElaboratedTypeKeyword_Enum
    @test CC.getTagTypeKindForKeyword(LX.CXElaboratedTypeKeyword_Union) == LX.CXTagTypeKind_Union
    @test CC.KeywordIsTagTypeKind(LX.CXElaboratedTypeKeyword_Class) == true
    @test CC.KeywordIsTagTypeKind(LX.CXElaboratedTypeKeyword_Typename) == false
    @test CC.KeywordIsTagTypeKind(LX.CXElaboratedTypeKeyword_None) == false
    @test_throws AssertionError CC.getTagTypeKindForKeyword(LX.CXElaboratedTypeKeyword_None)
    @test CC.getKeywordName(LX.CXElaboratedTypeKeyword_Struct) == "struct"
    @test CC.getKeywordName(LX.CXElaboratedTypeKeyword_Typename) == "typename"
    @test CC.getKeywordName(LX.CXElaboratedTypeKeyword_None) == ""
    @test CC.getTagTypeKindName(LX.CXTagTypeKind_Class) == "class"
    @test CC.getTagTypeKindName(LX.CXTagTypeKind_Union) == "union"

    dispose(f)
    dispose(I)
end

@testset "type-g payload accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int tg_i;
    const volatile int tg_cvi = 0;
    int *tg_p;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    # QualType -- the local-qualifier removers return a new value and leave the receiver
    # alone, because a QualType crosses by value.
    cvi = qt("tg_cvi")
    @test CC.isLocalConstQualified(cvi) == true
    @test CC.isLocalVolatileQualified(cvi) == true
    noconst = CC.removeLocalConst(cvi)
    @test CC.isLocalConstQualified(noconst) == false
    @test CC.isLocalVolatileQualified(noconst) == true
    novol = CC.removeLocalVolatile(noconst)
    @test CC.isLocalVolatileQualified(novol) == false
    @test CC.getAsString(novol) == "int"
    @test CC.isLocalConstQualified(cvi) == true
    @test CC.isLocalVolatileQualified(cvi) == true

    # removing a qualifier that is not there is a no-op; removing one that is clears it
    @test CC.isLocalRestrictQualified(CC.removeLocalRestrict(cvi)) == false
    @test CC.getAsString(CC.removeLocalRestrict(novol)) == "int"
    rq = CC.withRestrict(qt("tg_p"))
    @test CC.isLocalRestrictQualified(rq) == true
    @test CC.isLocalRestrictQualified(CC.removeLocalRestrict(rq)) == false
    @test CC.isLocalConstQualified(CC.removeLocalConst(rq)) == false

    ity = CC.getTypePtr(qt("tg_i"))
    pty = CC.getTypePtr(qt("tg_p"))

    # Type -- the ObjC classification family is uniformly false in a C++ translation unit
    for t in (ity, pty)
        @test CC.isObjCObjectPointerType(t) == false
        @test CC.isObjCRetainableType(t) == false
        @test CC.isObjCObjectType(t) == false
        @test CC.isObjCObjectOrInterfaceType(t) == false
        @test CC.isObjCIdType(t) == false
        @test CC.isObjCClassType(t) == false
        @test CC.isObjCSelType(t) == false
        @test CC.isObjCBuiltinType(t) == false
    end
    # isObjCBuiltinType is exactly the disjunction of the three singleton probes
    for t in (ity, pty)
        @test CC.isObjCBuiltinType(t) == (CC.isObjCIdType(t) || CC.isObjCClassType(t) || CC.isObjCSelType(t))
    end

    # Type -- the OpenCL opaque-type family, likewise false outside OpenCL
    for t in (ity, pty)
        @test CC.isImageType(t) == false
        @test CC.isSamplerT(t) == false
        @test CC.isEventT(t) == false
        @test CC.isClkEventT(t) == false
        @test CC.isQueueT(t) == false
        @test CC.isReserveIDT(t) == false
        @test CC.isOCLIntelSubgroupAVCType(t) == false
        @test CC.isOCLExtOpaqueType(t) == false
        @test CC.isOpenCLSpecificType(t) == false
    end
    # isOpenCLSpecificType is exactly the union clang documents
    for t in (ity, pty)
        @test CC.isOpenCLSpecificType(t) == (CC.isSamplerT(t) ||
                                             CC.isEventT(t) ||
                                             CC.isImageType(t) ||
                                             CC.isClkEventT(t) ||
                                             CC.isQueueT(t) ||
                                             CC.isReserveIDT(t) ||
                                             CC.isPipeType(t) ||
                                             CC.isOCLExtOpaqueType(t))
    end

    dispose(f)
    dispose(I)
end

@testset "Qualifiers mutator tail and the placeholder-kind gate" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int qmt_i = 0;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))
    ity = CC.getTypePtr(qt("qmt_i"))

    # Qualifiers has no carrier struct: it crosses as its opaque unsigned encoding, so every
    # wrapper below dispatches on Integer and returns a fresh encoding rather than mutating.
    q0 = CC.fromCVRMask(0)
    qc = CC.withConst(q0)
    qv = CC.withVolatile(q0)
    qr = CC.withRestrict(q0)
    qcv = CC.withVolatile(qc)
    qcvr = CC.withRestrict(qcv)

    # the remove* trio is the exact inverse of the with* trio, and a no-op otherwise
    @test CC.removeConst(qc) == q0
    @test CC.removeVolatile(qv) == q0
    @test CC.removeRestrict(qr) == q0
    @test CC.removeConst(q0) == q0
    @test CC.removeConst(qcv) == qv
    @test CC.hasVolatile(CC.removeConst(qcv))
    @test !CC.hasConst(CC.removeConst(qcv))

    # the CVR mask mutators, and the mask precondition each of them restates
    cvr = CC.getCVRQualifiers(qcvr)
    @test CC.setCVRQualifiers(q0, cvr) == qcvr
    @test CC.setCVRQualifiers(qcvr, 0) == q0
    @test CC.addCVRQualifiers(qc, CC.getCVRQualifiers(qv)) == qcv
    @test CC.addCVRQualifiers(qcvr, 0) == qcvr
    @test CC.removeCVRQualifiers(qcvr, cvr) == q0
    @test CC.removeCVRQualifiers(qcvr, CC.getCVRQualifiers(qc)) == CC.withRestrict(qv)
    @test_throws AssertionError CC.setCVRQualifiers(q0, 8)
    @test_throws AssertionError CC.addCVRQualifiers(q0, 8)
    @test_throws AssertionError CC.removeCVRQualifiers(q0, 8)

    # the unaligned bit: setUnaligned covers clang's addUnaligned/removeUnaligned pair, and
    # the CVRU forms are the CVR ones widened with it
    qu = CC.setUnaligned(q0, true)
    @test CC.hasUnaligned(qu)
    @test CC.setUnaligned(qu, false) == q0
    @test CC.setUnaligned(qu, true) == qu
    qcvru = CC.setUnaligned(qcvr, true)
    @test CC.fromCVRUMask(CC.getCVRUQualifiers(qcvru)) == qcvru
    @test CC.fromCVRUMask(0) == q0
    @test CC.addCVRUQualifiers(qcvr, CC.getCVRUQualifiers(qu)) == qcvru
    @test CC.getCVRQualifiers(qcvru) == cvr
    @test_throws AssertionError CC.fromCVRUMask(16)
    @test_throws AssertionError CC.addCVRUQualifiers(q0, 16)

    # fast qualifiers are that same const/volatile/restrict subset, reached by their own trio
    @test CC.getFastQualifiers(qcvr) == cvr
    @test CC.setFastQualifiers(q0, cvr) == qcvr
    @test CC.setFastQualifiers(qcvr, 0) == q0
    @test CC.addFastQualifiers(q0, cvr) == qcvr
    @test CC.removeFastQualifiers(qcvr, cvr) == q0
    @test CC.hasFastQualifiers(CC.addFastQualifiers(q0, cvr))
    @test_throws AssertionError CC.setFastQualifiers(q0, 8)
    @test_throws AssertionError CC.addFastQualifiers(q0, 8)
    @test_throws AssertionError CC.removeFastQualifiers(q0, 8)

    # whole-set union and difference
    @test CC.addQualifiers(qc, qv) == qcv
    @test CC.addQualifiers(q0, qcvr) == qcvr
    @test CC.removeQualifiers(qcvr, qc) == CC.withRestrict(qv)
    @test CC.removeQualifiers(qcvr, qcvr) == q0
    @test CC.removeQualifiers(qc, qv) == qc

    # the address-space setters: addAddressSpace rejects the default space, setAddressSpace
    # accepts it and is then exactly withoutAddressSpace
    gl = CC.LibClangEx.CXLangAS_opencl_global
    lo = CC.LibClangEx.CXLangAS_opencl_local
    qas = CC.setAddressSpace(q0, gl)
    @test CC.hasAddressSpace(qas)
    @test CC.getAddressSpace(qas) == gl
    @test CC.setAddressSpace(qas, CC.LibClangEx.CXLangAS_Default) == q0
    @test CC.withoutAddressSpace(qas) == q0
    @test CC.addAddressSpace(q0, lo) == CC.setAddressSpace(q0, lo)
    @test CC.getAddressSpace(CC.addAddressSpace(qcvr, lo)) == lo
    @test_throws AssertionError CC.addAddressSpace(q0, CC.LibClangEx.CXLangAS_Default)

    # removeCommonQualifiers hands back the shared set plus both inputs stripped of it
    common, lrest, rrest = CC.removeCommonQualifiers(qcv, CC.withRestrict(qc))
    @test common == qc
    @test lrest == qv
    @test rrest == qr
    nocommon, lsame, rsame = CC.removeCommonQualifiers(qc, qv)
    @test nocommon == q0
    @test lsame == qc
    @test rsame == qv

    # BuiltinType::isPlaceholderTypeKind is `K >= Overload`, so it is monotone from that
    # Kind upwards, and it is the gate isSpecificPlaceholderType asserts on -- probe it
    # rather than hard-coding a Kind. The scan must run well past the "obvious" small
    # range: clang stamps the OpenCL/SVE/RVV types into Kind first, so the placeholders
    # sit in the high 400s (Overload is 489 in clang 18).
    phkinds = filter(k -> CC.isPlaceholderTypeKind(k), 0:1023)
    @test !isempty(phkinds)
    ovl = first(phkinds)
    @test ovl > 0
    @test CC.isPlaceholderTypeKind(ovl)
    @test !CC.isPlaceholderTypeKind(ovl - 1)
    @test all(k -> CC.isPlaceholderTypeKind(k), ovl:1023)

    # an `int` is a placeholder of no kind at all, and a non-placeholder Kind is rejected
    @test CC.isPlaceholderType(ity) == false
    @test CC.isSpecificPlaceholderType(ity, ovl) == false
    @test CC.isSpecificPlaceholderType(ity, last(phkinds)) == false
    @test_throws AssertionError CC.isSpecificPlaceholderType(ity, ovl - 1)

    dispose(f)
    dispose(I)
end

@testset "type-i payload accessors" begin
    I = create_interpreter(String[])
    ctx = CC.get_ast_context(I)
    CC.parse(I, """
    typedef const int ti_ci;
    volatile ti_ci ti_vci = 0;
    int ti_i = 0;
    int *ti_p = &ti_i;
    int *_Nonnull ti_nn = &ti_i;
    enum class TiEnum : int { A };
    using TiUnder = __underlying_type(TiEnum);
    template <class T> struct TiWrap { T val; };
    TiWrap<int> ti_w;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    ity = CC.getTypePtr(qt("ti_i"))
    pty = CC.getTypePtr(qt("ti_p"))

    # AttributedType/Type::hasAttr -- `int *_Nonnull` carries one attribute sugar node and a
    # bare `int` carries none, so hasAttr walks the chain to a definite answer either way.
    nnty = CC.resolve(CC.getTypePtr(qt("ti_nn")))
    @test nnty isa CC.AttributedType
    @test CC.getAttrKind(nnty) == CC.LibClangEx.CXAttrKind_TypeNonNull
    @test CC.hasAttr(nnty, CC.getAttrKind(nnty)) == true
    @test CC.hasAttr(CC.getTypePtr(qt("ti_nn")), CC.LibClangEx.CXAttrKind_TypeNonNull) == true
    @test CC.hasAttr(ity, CC.LibClangEx.CXAttrKind_TypeNonNull) == false
    @test CC.hasAttr(pty, CC.LibClangEx.CXAttrKind_TypeNonNull) == false

    # canHaveNullability is "is this some kind of pointer"; the flag is only consulted for a
    # dependent type, so it changes nothing for these two
    @test CC.canHaveNullability(pty) == true
    @test CC.canHaveNullability(ity) == false
    @test CC.canHaveNullability(ity, false) == false
    @test CC.canHaveNullability(pty, false) == true

    # SplitQualType crosses as (Type_, opaque Qualifiers). `volatile ti_ci` is a volatile
    # typedef of `const int`, so both levels of qualifier come back together.
    vci = qt("ti_vci")
    dty, dquals = CC.getSplitDesugaredType(vci)
    @test CC.getTypeClassName(dty) == "Builtin"
    @test CC.hasConst(dquals) == true
    @test CC.hasVolatile(dquals) == true

    uty, uquals = CC.getSplitUnqualifiedType(vci)
    @test CC.hasConst(uquals) == true
    @test CC.hasVolatile(uquals) == true
    # clang_QualType_constructFromTypePtr is wrapped as the QualType(Type_, quals)
    # constructor, not a free function.
    @test CC.isConstQualified(CC.QualType(uty, 0)) == false

    @test_throws AssertionError CC.getSplitDesugaredType(CC.QualType(C_NULL))
    @test_throws AssertionError CC.getSplitUnqualifiedType(CC.QualType(C_NULL))

    # address spaces: everything in a plain C++ TU sits in the default space, which overlaps
    # itself and every other default-space type
    @test CC.isAddressSpaceOverlapping(qt("ti_i"), qt("ti_p"), ctx) == true
    @test CC.isAddressSpaceOverlapping(vci, vci, ctx) == true
    @test_throws AssertionError CC.isAddressSpaceOverlapping(CC.QualType(C_NULL), vci, ctx)
    @test_throws AssertionError CC.isAddressSpaceOverlapping(vci, CC.QualType(C_NULL), ctx)

    # BuiltinType -- the Kind round-trips through the Type-level kind queries. clang stamps
    # the OpenCL/SVE/RVV builtins into Kind first, so `int` lands in the 400s; assert the
    # round-trip, never a literal.
    bty = CC.resolve(ity)
    @test bty isa CC.BuiltinType
    k = CC.getKind(bty)
    @test CC.isSpecificBuiltinType(ity, k) == true
    @test CC.isPlaceholderTypeKind(k) == false
    @test CC.isPlaceholderType(bty) == false
    @test CC.isNonOverloadPlaceholderType(bty) == false
    # the BuiltinType receivers agree with the Type-level ones they shadow
    @test CC.isPlaceholderType(bty) == CC.isPlaceholderType(ity)
    @test CC.isNonOverloadPlaceholderType(bty) == CC.isNonOverloadPlaceholderType(ity)

    # ConstantArrayType's size cap is target-decided -- positivity is the portable polarity
    mb = CC.getMaxSizeBits(ctx)
    @test mb > 0

    # which element types a matrix takes is a static, decided by the type and the language
    lo = CC.getLangOpts(ctx)
    @test CC.isValidElementType(qt("ti_i"), lo) == true
    @test CC.isValidElementType(qt("ti_p"), lo) == false
    @test_throws AssertionError CC.isValidElementType(CC.QualType(C_NULL), lo)

    # the AArch64 SME state fields are a pure bit decode: ZA at bits 2-4, ZT0 at bits 5-7
    none = CC.LibClangEx.CXArmStateValue_ARM_None
    @test CC.getArmZAState(0) == none
    @test CC.getArmZT0State(0) == none
    @test CC.getArmZAState(2 << 2) == CC.LibClangEx.CXArmStateValue_ARM_In
    @test CC.getArmZAState(4 << 2) == CC.LibClangEx.CXArmStateValue_ARM_InOut
    @test CC.getArmZT0State(3 << 5) == CC.LibClangEx.CXArmStateValue_ARM_Out
    @test CC.getArmZT0State(1 << 5) == CC.LibClangEx.CXArmStateValue_ARM_Preserves
    # neither field bleeds into the other
    @test CC.getArmZAState(3 << 5) == none
    @test CC.getArmZT0State(2 << 2) == none
    # 5..7 fit the three-bit field but name no ArmStateValue, so the wrappers reject them
    @test_throws AssertionError CC.getArmZAState(7 << 2)
    @test_throws AssertionError CC.getArmZT0State(5 << 5)

    # UnaryTransformType -- `__underlying_type(E)` keeps its trait kind in the sugar
    @assert f(I, "TiUnder") "lookup failed: TiUnder"
    tad = CC.resolve(get_decl(f))
    @test tad isa CC.TypeAliasDecl
    utt = CC.resolve(CC.getTypePtr(CC.getUnderlyingType(tad)))
    @test utt isa CC.UnaryTransformType
    @test CC.getUTTKind(utt) == CC.LibClangEx.CXUTTKind_EnumUnderlyingType
    @test CC.getAsString(CC.getUnderlyingType(utt)) == "int"

    # SubstTemplateTypeParmType -- TiWrap<int>::val replaces a non-pack parameter, so the
    # optional pack index is disengaged
    w_crt = CC.resolve(CC.getTypePtr(CC.getCanonicalType(qt("ti_w"))))
    @test w_crt isa CC.RecordType
    sttp = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(CC.getDecl(w_crt))))))
    @test sttp isa CC.SubstTemplateTypeParmType
    @test CC.getPackIndex(sttp) === nothing

    # AutoType -- the canonical undeduced `auto` carries no type-constraint arguments
    aty = CC.resolve(CC.getTypePtr(CC.getAutoDeductType(ctx)))
    @test aty isa CC.AutoType
    @test CC.isConstrained(aty) == false
    @test CC.getTypeConstraintArguments(aty).Length == 0

    dispose(f)
    dispose(I)
end

@testset "type-j payload accessors" begin
    I = create_interpreter(String[])
    ctx = CC.get_ast_context(I)
    CC.parse(I, """
    struct TjRec { int a; };
    int tj_i = 0;
    int *tj_p = &tj_i;
    void *tj_vp = nullptr;
    TjRec tj_r;
    TjRec *tj_rp = &tj_r;
    float tj_f = 0.0f;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    ity = CC.getTypePtr(qt("tj_i"))
    pty = CC.getTypePtr(qt("tj_p"))
    vpty = CC.getTypePtr(qt("tj_vp"))
    rty = CC.getTypePtr(qt("tj_r"))
    rpty = CC.getTypePtr(qt("tj_rp"))

    # Type -- the ObjC lifetime/ARC family. Nothing in a C++ TU is retainable, so the whole
    # family answers false. isCARCBridgableType is the exception: it asks only about the C
    # shape (a pointer to void or to a record), so it fires on plain C++ pointers.
    @test CC.isObjCLifetimeType(ity) == false
    @test CC.isObjCLifetimeType(rpty) == false
    @test CC.isObjCIndirectLifetimeType(pty) == false
    @test CC.isObjCIndirectLifetimeType(ity) == false
    @test CC.isObjCNSObjectType(ity) == false
    @test CC.isObjCIndependentClassType(rty) == false
    @test CC.isObjCQualifiedIdType(pty) == false
    @test CC.isObjCInertUnsafeUnretainedType(ity) == false
    @test CC.isObjCARCBridgableType(pty) == false
    @test CC.acceptsObjCTypeParams(rty) == false
    @test CC.isCARCBridgableType(vpty) == true
    @test CC.isCARCBridgableType(rpty) == true
    @test CC.isCARCBridgableType(pty) == false
    @test CC.isCARCBridgableType(ity) == false

    # isObjCARCImplicitlyUnretainedType asserts isObjCLifetimeType() on entry; nothing here
    # passes that gate, so the wrapper must refuse instead of reaching the C shim.
    @test_throws AssertionError CC.isObjCARCImplicitlyUnretainedType(ity)
    @test_throws AssertionError CC.isObjCARCImplicitlyUnretainedType(rpty)

    # the CUDA device builtins are attribute-tagged records; a plain struct carries neither
    @test CC.isCUDADeviceBuiltinSurfaceType(rty) == false
    @test CC.isCUDADeviceBuiltinTextureType(rty) == false
    @test CC.isCUDADeviceBuiltinSurfaceType(ity) == false
    @test CC.isCUDADeviceBuiltinTextureType(ity) == false

    # SVE/RVV VLS builtins exist only on AArch64+SVE and RISC-V+V, so both probes are false
    # on every CI host and both gated element accessors must refuse.
    @test CC.isSveVLSBuiltinType(ity) == false
    @test CC.isRVVVLSBuiltinType(ity) == false
    @test_throws AssertionError CC.getSveEltType(ity, ctx)
    @test_throws AssertionError CC.getRVVEltType(ity, ctx)

    # QualType -- the WebAssembly reference-type probes. isWebAssemblyReferenceType is the
    # disjunction of the other two, which is the relation to assert on a non-wasm host.
    for n in ("tj_i", "tj_p", "tj_vp")
        t = qt(n)
        @test CC.isWebAssemblyReferenceType(t) == (CC.isWebAssemblyExternrefType(t) || CC.isWebAssemblyFuncrefType(t))
        @test CC.isWebAssemblyReferenceType(t) == false
    end
    # the QualType receiver is a distinct method from the Type_ one of the same name
    @test CC.isWebAssemblyExternrefType(ity) == false

    # UseExcessPrecision is decided by the target's float-eval method, so assert shape only
    @test !(CC.UseExcessPrecision(qt("tj_f"), ctx))
    @test !(CC.UseExcessPrecision(qt("tj_i"), ctx))

    # all four QualType receivers reach the type through getTypePtr, which asserts !isNull
    @test_throws AssertionError CC.isWebAssemblyReferenceType(CC.QualType(C_NULL))
    @test_throws AssertionError CC.isWebAssemblyExternrefType(CC.QualType(C_NULL))
    @test_throws AssertionError CC.isWebAssemblyFuncrefType(CC.QualType(C_NULL))
    @test_throws AssertionError CC.UseExcessPrecision(CC.QualType(C_NULL), ctx)

    dispose(f)
    dispose(I)
end

@testset "type-k nullability and ExtParameterInfo" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int tk_i = 0;
    int *_Nonnull tk_nn = &tk_i;
    int *_Nullable tk_nb = nullptr;
    int *tk_p = &tk_i;
    int tk_fn(double a, char b) noexcept;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    # Type::getNullability is a sugar-only query: the annotated pointers answer, the bare
    # pointer and the bare int carry no nullability node and come back `nothing`.
    nnty = CC.getTypePtr(qt("tk_nn"))
    nbty = CC.getTypePtr(qt("tk_nb"))
    @test CC.getNullability(nnty) == CC.LibClangEx.CXNullabilityKind_NonNull
    @test CC.getNullability(nbty) == CC.LibClangEx.CXNullabilityKind_Nullable
    @test CC.getNullability(CC.getTypePtr(qt("tk_p"))) === nothing
    @test CC.getNullability(CC.getTypePtr(qt("tk_i"))) === nothing

    # AttributedType::getImmediateNullability answers for one node without a sugar walk.
    nnattr = CC.resolve(nnty)
    @test nnattr isa CC.AttributedType
    @test CC.getImmediateNullability(nnattr) == CC.LibClangEx.CXNullabilityKind_NonNull

    # The static kind -> attr::Kind mapping agrees with what the node itself reports.
    @test CC.getNullabilityAttrKind(CC.LibClangEx.CXNullabilityKind_NonNull) == CC.LibClangEx.CXAttrKind_TypeNonNull
    @test CC.getNullabilityAttrKind(CC.LibClangEx.CXNullabilityKind_Nullable) == CC.LibClangEx.CXAttrKind_TypeNullable
    @test CC.getNullabilityAttrKind(CC.getImmediateNullability(nnattr)) == CC.getAttrKind(nnattr)

    # stripOuterNullability peels exactly one nullability node and reports what it removed;
    # a type with none comes back unchanged and disengaged.
    stripped, kind = CC.stripOuterNullability(qt("tk_nn"))
    @test kind == CC.LibClangEx.CXNullabilityKind_NonNull
    @test CC.getNullability(CC.getTypePtr(stripped)) === nothing
    @test CC.isPointerType(CC.getTypePtr(stripped))
    same, none = CC.stripOuterNullability(qt("tk_p"))
    @test none === nothing
    @test CC.getAsString(same) == CC.getAsString(qt("tk_p"))

    # An ordinary C++ prototype carries no ExtParameterInfo, so every parameter reads back
    # the zero encoding and the Ordinary ABI.
    @test f(I, "tk_fn")
    fpt = CC.resolve(CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(get_decl(f))))))
    @test fpt isa CC.FunctionProtoType
    @test CC.hasExtParameterInfos(fpt) == false
    @test CC.getNumParams(fpt) == 2
    @test CC.getExtParameterInfo(fpt, 0) == 0x00
    @test CC.getExtParameterInfo(fpt, 1) == 0x00
    @test CC.getParameterABI(fpt, 1) == CC.LibClangEx.CXParameterABI_Ordinary
    @test_throws AssertionError CC.getExtParameterInfo(fpt, 2)
    @test_throws AssertionError CC.getParameterABI(fpt, 2)

    # ExtParameterInfo crosses as one opaque byte; the with* builders round-trip and the
    # four fields are independent bits of it.
    zero_info = CC.getExtParameterInfo(fpt, 0)
    @test CC.getABI(zero_info) == CC.LibClangEx.CXParameterABI_Ordinary
    @test CC.isConsumed(zero_info) == false
    @test CC.isNoEscape(zero_info) == false
    @test CC.hasPassObjectSize(zero_info) == false

    swift = CC.withABI(zero_info, CC.LibClangEx.CXParameterABI_SwiftContext)
    @test CC.getABI(swift) == CC.LibClangEx.CXParameterABI_SwiftContext
    @test CC.getABI(CC.withABI(swift, CC.LibClangEx.CXParameterABI_Ordinary)) == CC.LibClangEx.CXParameterABI_Ordinary

    consumed = CC.withIsConsumed(zero_info, true)
    @test CC.isConsumed(consumed) == true
    @test CC.isConsumed(CC.withIsConsumed(consumed, false)) == false
    @test CC.getABI(consumed) == CC.LibClangEx.CXParameterABI_Ordinary

    noesc = CC.withIsNoEscape(zero_info, true)
    @test CC.isNoEscape(noesc) == true
    @test CC.isNoEscape(CC.withIsNoEscape(noesc, false)) == false
    @test CC.isConsumed(noesc) == false

    pos = CC.withHasPassObjectSize(zero_info)
    @test CC.hasPassObjectSize(pos) == true
    @test CC.isConsumed(pos) == false
    @test CC.isNoEscape(pos) == false

    dispose(f)
    dispose(I)
end

@testset "type-l printing, dependence and accessor decoders" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int tyl_i = 0;
    int *tyl_p = &tyl_i;
    int tyl_fn_noexcept(double a) noexcept;
    int tyl_fn_plain(double a);
    template <int N> struct TylDep { int tyl_arr[N]; };
    """)
    ctx = CC.get_ast_context(I)
    f = DeclFinder(I)
    function vqt(name)
        @assert f(I, name) "lookup failed: $name"
        return CC.getType(CC.VarDecl(get_decl(f)))
    end
    function proto(name)
        @assert f(I, name) "lookup failed: $name"
        return CC.resolve(CC.resolve(CC.getTypePtr(CC.getType(CC.FunctionDecl(get_decl(f))))))
    end

    # Qualifiers printing runs under the context's own policy; the flag only ever adds a
    # trailing space to a set that printed something.
    @test CC.isEmptyWhenPrinted(0, ctx) == true
    cq = CC.withConst(0)
    @test CC.isEmptyWhenPrinted(cq, ctx) == false
    @test CC.printAsString(0, ctx) == ""
    @test CC.printAsString(0, ctx, true) == ""
    cq_s = CC.printAsString(cq, ctx)
    @test occursin("const", cq_s)
    @test CC.printAsString(cq, ctx, true) == cq_s * " "

    # QualType printing: the placeholder is the declarator name printed *inside* the type.
    pqt = vqt("tyl_p")
    bare = CC.printAsString(pqt, ctx)
    named = CC.printAsString(pqt, ctx, "tyl_p")
    @test occursin("int", bare)
    @test occursin("tyl_p", named)
    @test length(named) > length(bare)
    @test !isempty(CC.printAsString(pqt, ctx, "", 2))

    # The copied and the borrowed builtin spelling are the same string.
    # resolve() lands on the BuiltinType carrier; IntTy is the separate carrier the
    # ASTContext canonical-type accessors hand back, not a resolve() result.
    bt = CC.resolve(CC.getTypePtr(vqt("tyl_i")))
    @test bt isa CC.BuiltinType
    @test CC.getName(bt, ctx) == "int"
    @test CC.getNameAsCString(bt, ctx) == CC.getName(bt, ctx)

    # Type::getDependence is the bitmask the five single-bit predicates each read one bit of.
    ity = CC.getTypePtr(vqt("tyl_i"))
    d = CC.getDependence(ity)
    @test d == 0
    @test ((d & 0x01) != 0) == CC.containsUnexpandedParameterPack(ity)
    @test ((d & 0x02) != 0) == CC.isInstantiationDependentType(ity)
    @test ((d & 0x04) != 0) == CC.isDependentType(ity)
    @test ((d & 0x08) != 0) == CC.isVariablyModifiedType(ity)
    @test ((d & 0x10) != 0) == CC.containsErrors(ity)

    @assert f(I, "TylDep")
    patt = CC.getTemplatedDecl(CC.ClassTemplateDecl(get_decl(f)))
    dsaty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(patt)))))
    @test dsaty isa CC.DependentSizedArrayType
    dd = CC.getDependence(dsaty)
    @test dd != 0
    @test ((dd & 0x04) != 0) == CC.isDependentType(dsaty)
    @test ((dd & 0x02) != 0) == CC.isInstantiationDependentType(dsaty)

    # getAttributeLoc reads back the location the ASTContext builder was handed.
    int_qt = CC.get_qual_type(CC.IntTy(ctx))
    dep_e = CC.getSizeExpr(dsaty)
    loc = CC.getLocation(patt)
    das = CC.resolve(CC.getTypePtr(CC.getDependentAddressSpaceType(ctx, int_qt, dep_e, loc)))
    @test das isa CC.DependentAddressSpaceType
    @test !CC.is_null_handle(CC.getAttributeLoc(das))
    @test CC.getRawEncoding(CC.getAttributeLoc(das)) == CC.getRawEncoding(loc)
    dev = CC.resolve(CC.getTypePtr(CC.getDependentSizedExtVectorType(ctx, int_qt, dep_e, loc)))
    @test dev isa CC.DependentSizedExtVectorType
    @test !CC.is_null_handle(CC.getAttributeLoc(dev))
    @test CC.getRawEncoding(CC.getAttributeLoc(dev)) == CC.getRawEncoding(loc)

    # The ExtVectorType decoders are pure static character tables, -1 meaning "no component".
    @test CC.getPointAccessorIdx('x') == 0
    @test CC.getPointAccessorIdx('r') == 0
    @test CC.getPointAccessorIdx('w') == 3
    @test CC.getPointAccessorIdx('q') == -1
    @test CC.getNumericAccessorIdx('0') == 0
    @test CC.getNumericAccessorIdx('9') == 9
    @test CC.getNumericAccessorIdx('a') == 10
    @test CC.getNumericAccessorIdx('F') == 15
    @test CC.getNumericAccessorIdx('g') == -1
    @test CC.getAccessorIdx('z', false) == 2
    @test CC.getAccessorIdx('2', true) == 2
    @test CC.getAccessorIdx('z', true) == -1

    # ExtInfo ABI bits are attribute-driven, so an ordinary C++ prototype reads back all false.
    ne = proto("tyl_fn_noexcept")
    @test ne isa CC.FunctionProtoType
    @test CC.getProducesResult(ne) == false
    @test CC.getNoCallerSavedRegs(ne) == false
    @test CC.getNoCfCheck(ne) == false
    @test occursin("noexcept", CC.printExceptionSpecificationAsString(ne, ctx))
    pl = proto("tyl_fn_plain")
    @test pl isa CC.FunctionProtoType
    @test CC.printExceptionSpecificationAsString(pl, ctx) == ""

    # The DeclSpec::TST conversions: exactly the tag specifiers answer a keyword, and the two
    # static maps agree on each of them. TST_unspecified is 0 and gates the assert.
    kw_none = CC.LibClangEx.CXElaboratedTypeKeyword_None
    tagspecs = [ts for ts = 0:63 if CC.getKeywordForTypeSpec(ts) != kw_none]
    # enum, union, struct, class, interface AND typename -- TST_typename maps to the
    # Typename keyword, so the set has six members, not the five tag kinds alone.
    @test length(tagspecs) == 6
    # The TagTypeKind round-trip only holds for the five genuine TAG specs: TST_typename
    # has a keyword but no tag kind, so getTagTypeKindForTypeSpec cannot round-trip it.
    kw_typename = CC.LibClangEx.CXElaboratedTypeKeyword_Typename
    for ts in tagspecs
        CC.getKeywordForTypeSpec(ts) == kw_typename && continue
        @test CC.getKeywordForTagTypeKind(CC.getTagTypeKindForTypeSpec(ts)) == CC.getKeywordForTypeSpec(ts)
    end
    @test CC.getKeywordForTypeSpec(0) == kw_none
    @test_throws AssertionError CC.getTagTypeKindForTypeSpec(0)

    dispose(f)
    dispose(I)
end

@testset "type-m ObjC garbage-collection and ARC lifetime qualifiers" begin
    LX = CC.LibClangEx
    I = create_interpreter(String[])
    CC.parse(I, """
    int tym_i = 0;
    """)
    f = DeclFinder(I)
    qt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    # A C++ translation unit never produces an ObjC GC attribute or an ARC lifetime, so both
    # families are exercised on hand-built encodings: the qualifier set is the opaque
    # unsigned of MARSHALLING.md 7, so every mutator returns a fresh encoding.
    q0 = CC.fromCVRMask(0)
    @test CC.hasObjCGCAttr(q0) == false
    @test CC.getObjCGCAttr(q0) == LX.CXQualifiers_GCNone
    qw = CC.setObjCGCAttr(q0, LX.CXQualifiers_Weak)
    @test CC.hasObjCGCAttr(qw)
    @test CC.getObjCGCAttr(qw) == LX.CXQualifiers_Weak
    @test CC.getObjCGCAttr(CC.setObjCGCAttr(q0, LX.CXQualifiers_Strong)) == LX.CXQualifiers_Strong
    # setObjCGCAttr(GCNone) is clang's removeObjCGCAttr, and withoutObjCGCAttr the copying
    # spelling of the same clear.
    @test CC.setObjCGCAttr(qw, LX.CXQualifiers_GCNone) == q0
    @test CC.withoutObjCGCAttr(qw) == q0
    @test CC.withoutObjCGCAttr(q0) == q0
    @test CC.addObjCGCAttr(q0, LX.CXQualifiers_Strong) == CC.setObjCGCAttr(q0, LX.CXQualifiers_Strong)
    @test_throws AssertionError CC.addObjCGCAttr(q0, LX.CXQualifiers_GCNone)

    # The ARC lifetime rides the same encoding in its own bitfield, so it composes with the
    # GC attribute and with the CVR set instead of replacing them.
    @test CC.hasObjCLifetime(q0) == false
    @test CC.getObjCLifetime(q0) == LX.CXQualifiers_OCL_None
    @test CC.hasNonTrivialObjCLifetime(q0) == false
    @test CC.hasStrongOrWeakObjCLifetime(q0) == false
    qs = CC.setObjCLifetime(q0, LX.CXQualifiers_OCL_Strong)
    @test CC.hasObjCLifetime(qs)
    @test CC.getObjCLifetime(qs) == LX.CXQualifiers_OCL_Strong
    @test CC.hasNonTrivialObjCLifetime(qs)
    @test CC.hasStrongOrWeakObjCLifetime(qs)
    @test CC.getObjCGCAttr(CC.setObjCGCAttr(qs, LX.CXQualifiers_Weak)) == LX.CXQualifiers_Weak
    @test CC.getObjCLifetime(CC.setObjCGCAttr(qs, LX.CXQualifiers_Weak)) == LX.CXQualifiers_OCL_Strong
    qe = CC.setObjCLifetime(q0, LX.CXQualifiers_OCL_ExplicitNone)
    @test CC.hasObjCLifetime(qe)
    @test CC.hasNonTrivialObjCLifetime(qe) == false
    @test CC.hasStrongOrWeakObjCLifetime(qe) == false
    qwk = CC.setObjCLifetime(q0, LX.CXQualifiers_OCL_Weak)
    @test CC.hasNonTrivialObjCLifetime(qwk)
    @test CC.hasStrongOrWeakObjCLifetime(qwk)
    qa = CC.setObjCLifetime(q0, LX.CXQualifiers_OCL_Autoreleasing)
    @test CC.hasNonTrivialObjCLifetime(qa)
    @test CC.hasStrongOrWeakObjCLifetime(qa) == false
    # setObjCLifetime(OCL_None) is clang's removeObjCLifetime; withoutObjCLifetime copies.
    @test CC.setObjCLifetime(qs, LX.CXQualifiers_OCL_None) == q0
    @test CC.withoutObjCLifetime(qs) == q0
    @test CC.withoutObjCLifetime(q0) == q0
    @test CC.addObjCLifetime(q0, LX.CXQualifiers_OCL_Strong) == qs
    @test_throws AssertionError CC.addObjCLifetime(q0, LX.CXQualifiers_OCL_None)
    @test_throws AssertionError CC.addObjCLifetime(qs, LX.CXQualifiers_OCL_Weak)

    # compatiblyIncludesObjCLifetime: equal lifetimes always match, __weak never mixes with a
    # different one, an OCL_None on either side is compatible, and otherwise the expected set
    # must carry const.
    @test CC.compatiblyIncludesObjCLifetime(q0, q0)
    @test CC.compatiblyIncludesObjCLifetime(qs, qs)
    @test CC.compatiblyIncludesObjCLifetime(q0, qs)
    @test CC.compatiblyIncludesObjCLifetime(qs, q0)
    @test CC.compatiblyIncludesObjCLifetime(qs, qwk) == false
    @test CC.compatiblyIncludesObjCLifetime(qwk, qs) == false
    @test CC.compatiblyIncludesObjCLifetime(qs, qe) == false
    @test CC.compatiblyIncludesObjCLifetime(CC.withConst(qs), qe)

    # QualType asks the same two questions of its own qualifier set. A C++ type carries
    # neither attribute, so these are the negative cases plus the null-receiver gate.
    ity = qt("tym_i")
    @test CC.getObjCGCAttr(ity) == LX.CXQualifiers_GCNone
    @test CC.isObjCGCWeak(ity) == false
    @test CC.isObjCGCStrong(ity) == false
    @test CC.getObjCLifetime(ity) == LX.CXQualifiers_OCL_None
    @test CC.hasNonTrivialObjCLifetime(ity) == false
    @test CC.hasStrongOrWeakObjCLifetime(ity) == false
    @test_throws AssertionError CC.getObjCGCAttr(CC.QualType(C_NULL))
    @test_throws AssertionError CC.isObjCGCWeak(CC.QualType(C_NULL))
    @test_throws AssertionError CC.isObjCGCStrong(CC.QualType(C_NULL))
    @test_throws AssertionError CC.getObjCLifetime(CC.QualType(C_NULL))
    @test_throws AssertionError CC.hasNonTrivialObjCLifetime(CC.QualType(C_NULL))
    @test_throws AssertionError CC.hasStrongOrWeakObjCLifetime(CC.QualType(C_NULL))

    # Type::getObjCARCImplicitLifetime is only defined where the lifetime is inferrable; an
    # int is not such a type, so the restated precondition is what is observable here.
    ity_p = CC.getTypePtr(ity)
    @test CC.isObjCLifetimeType(ity_p) == false
    @test_throws AssertionError CC.getObjCARCImplicitLifetime(ity_p)

    dispose(f)
    dispose(I)
end

@testset "typeof / _BitInt type nodes and the canonical-unqualified tail" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    typedef const int tn_calias;
    int tn_base = 3;
    __typeof__(tn_base + 1) tn_toe = 0;
    __typeof__(int) tn_tot = 0;
    _BitInt(17) tn_bi = 0;
    unsigned _BitInt(9) tn_ubi = 0;
    tn_calias tn_cv = 7;
    const int tn_cq = 5;
    """)
    f = DeclFinder(I)
    qtof(name) = (@assert f(I, name); CC.getType(CC.VarDecl(get_decl(f))))
    tyof(name) = CC.resolve(CC.getTypePtr(qtof(name)))

    # `__typeof__(expr)` builds a TypeOfExprType; the sugar it provides is the operand's
    # own type, so one desugaring step lands on `int`.
    toe = tyof("tn_toe")
    @test toe isa CC.TypeOfExprType
    @test !CC.is_null_handle(CC.getUnderlyingExpr(toe))
    @test CC.getKind(toe) == CC.LibClangEx.CXTypeOfKind_Qualified
    @test CC.isSugared(toe) == true
    @test CC.get_name(CC.desugar(toe)) == "int"

    # `__typeof__(type)` builds a TypeOfType, which keeps the written type verbatim.
    tot = tyof("tn_tot")
    @test tot isa CC.TypeOfType
    @test CC.get_name(CC.getUnmodifiedType(tot)) == "int"
    @test CC.getKind(tot) == CC.LibClangEx.CXTypeOfKind_Qualified
    @test CC.isSugared(tot) == true
    @test CC.get_name(CC.desugar(tot)) == "int"

    # `_BitInt(N)` is a leaf type: no sugar, and desugaring returns the node itself.
    bi = tyof("tn_bi")
    @test bi isa CC.BitIntType
    @test CC.getNumBits(bi) == 17
    @test CC.isSigned(bi) == true
    @test CC.isUnsigned(bi) == false
    @test CC.isSugared(bi) == false
    @test CC.get_name(CC.desugar(bi)) == "_BitInt(17)"

    ubi = tyof("tn_ubi")
    @test ubi isa CC.BitIntType
    @test CC.getNumBits(ubi) == 9
    @test CC.isUnsigned(ubi) == true
    @test CC.isSigned(ubi) == false

    # `tn_calias` is a typedef for `const int`, and only one of the two accessors drops the const
    cvty = CC.getTypePtr(qtof("tn_cv"))
    @test CC.get_name(CC.getCanonicalTypeInternal(cvty)) == "const int"
    @test CC.get_name(CC.getCanonicalTypeUnqualified(cvty)) == "int"

    # split reports only the qualifiers written at this level: `const int` splits into the
    # builtin plus a const set, while the typedef hides its const below the sugar.
    cq = qtof("tn_cq")
    sty, squals = CC.split(cq)
    @test sty.ptr == CC.getTypePtr(cq).ptr
    @test CC.hasConst(squals) == true
    @test CC.hasConst(CC.split(qtof("tn_cv"))[2]) == false

    # merging two qualifier sets that cannot conflict (fast qualifiers only)
    merged = CC.addConsistentQualifiers(CC.withConst(UInt32(0)), CC.withVolatile(UInt32(0)))
    @test CC.hasConst(merged) == true
    @test CC.hasVolatile(merged) == true
    @test CC.addConsistentQualifiers(merged, UInt32(0)) == merged

    dispose(f)
    dispose(I)
end

@testset "block-pointer, matrix and dependent vector/_BitInt payloads" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    template <int TyoN> struct TyoDepMat { int tyo_arr[TyoN]; };
    void tyo_fn(int);
    """)
    ctx = CC.get_ast_context(I)
    f = DeclFinder(I)
    int_qt = CC.get_qual_type(CC.IntTy(ctx))
    float_qt = CC.get_qual_type(CC.FloatTy(ctx))

    # BlockPointerType is built through the ASTContext rather than parsed: a `void (^)(int)`
    # spelling needs -fblocks, which the default interpreter args do not pass. The builder
    # asserts a function-type pointee, so the declared function's type is what it is handed.
    @assert f(I, "tyo_fn")
    fn_qt = CC.getType(CC.FunctionDecl(get_decl(f)))
    bpt = CC.resolve(CC.getTypePtr(CC.getBlockPointerType(ctx, fn_qt)))
    @test bpt isa CC.BlockPointerType
    @test !CC.is_null_handle(CC.getPointeeType(bpt))
    @test CC.isFunctionType(CC.getTypePtr(CC.getPointeeType(bpt)))
    @test CC.isSugared(bpt) == false
    @test CC.getTypePtr(CC.desugar(bpt)).ptr == bpt.ptr

    # ConstantMatrixType: the dimensions read back are the ones the builder was handed, and
    # the element type is reached through the MatrixType base accessor.
    cm = CC.resolve(CC.getTypePtr(CC.getConstantMatrixType(ctx, float_qt, 2, 3)))
    @test cm isa CC.ConstantMatrixType
    @test CC.getNumRows(cm) == 2
    @test CC.getNumColumns(cm) == 3
    @test CC.getNumElementsFlattened(cm) == 6
    @test CC.getTypePtr(CC.getElementType(cm)).ptr == CC.getTypePtr(float_qt).ptr
    @test CC.isSugared(cm) == false
    @test CC.getTypePtr(CC.desugar(cm)).ptr == cm.ptr

    # The dependent nodes each need a value-dependent Expr; the template pattern's
    # `int tyo_arr[TyoN]` supplies one and the pattern's location doubles as the attr loc.
    @assert f(I, "TyoDepMat")
    patt = CC.getTemplatedDecl(CC.ClassTemplateDecl(get_decl(f)))
    dsaty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(patt)))))
    @test dsaty isa CC.DependentSizedArrayType
    dep_e = CC.getSizeExpr(dsaty)
    loc = CC.getLocation(patt)

    dsm = CC.resolve(CC.getTypePtr(CC.getDependentSizedMatrixType(ctx, int_qt, dep_e, dep_e, loc)))
    @test dsm isa CC.DependentSizedMatrixType
    @test CC.getRowExpr(dsm).ptr == dep_e.ptr
    @test CC.getColumnExpr(dsm).ptr == dep_e.ptr
    @test !CC.is_null_handle(CC.getAttributeLoc(dsm))
    @test CC.getRawEncoding(CC.getAttributeLoc(dsm)) == CC.getRawEncoding(loc)
    @test CC.getTypePtr(CC.getElementType(dsm)).ptr == CC.getTypePtr(int_qt).ptr
    @test CC.isSugared(dsm) == false

    kind = CC.LibClangEx.CXVectorKind_Generic
    dvt = CC.resolve(CC.getTypePtr(CC.getDependentVectorType(ctx, int_qt, dep_e, loc, kind)))
    @test dvt isa CC.DependentVectorType
    @test CC.getSizeExpr(dvt).ptr == dep_e.ptr
    @test CC.getTypePtr(CC.getElementType(dvt)).ptr == CC.getTypePtr(int_qt).ptr
    @test CC.getVectorKind(dvt) == kind
    @test CC.getRawEncoding(CC.getAttributeLoc(dvt)) == CC.getRawEncoding(loc)
    @test CC.isSugared(dvt) == false
    @test CC.getTypePtr(CC.desugar(dvt)).ptr == dvt.ptr

    # DependentBitIntType: both the signedness flag and the width expression round-trip.
    dbi = CC.resolve(CC.getTypePtr(CC.getDependentBitIntType(ctx, true, dep_e)))
    @test dbi isa CC.DependentBitIntType
    @test CC.isUnsigned(dbi) == true
    @test CC.getNumBitsExpr(dbi).ptr == dep_e.ptr

    dispose(I)
end

@testset "Objective-C type queries, type linkage, ext-vector accessors and dependent _BitInt" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    template <int WlptN> struct WlptDep { int wlpt_arr[WlptN]; };
    """)
    ctx = CC.get_ast_context(I)
    f = DeclFinder(I)
    int_qt = CC.get_qual_type(CC.IntTy(ctx))
    float_qt = CC.get_qual_type(CC.FloatTy(ctx))
    ity = CC.getTypePtr(int_qt)

    # The Objective-C tail of the Type/QualType query surface. The interpreter parses C++,
    # so no ObjCObjectPointerType is ever built and every one of these answers false; what
    # the assertions pin down is that each stays total on an ordinary builtin type.
    @test CC.isObjCQualifiedInterfaceType(ity) === false
    @test CC.isObjCQualifiedClassType(ity) === false
    @test CC.isObjCClassOrClassKindOfType(ity) === false
    @test CC.isBlockCompatibleObjCPointerType(ity, ctx) === false
    @test CC.isNonWeakInMRRWithObjCWeak(int_qt, ctx) === false

    # stripObjCKindOfType is the identity on a type carrying no __kindof sugar.
    @test CC.getTypePtr(CC.stripObjCKindOfType(int_qt, ctx)).ptr === ity.ptr

    # LinkageInfo crosses field by field. Its components are host-decided, so the assertion
    # is that they agree with the single-field accessors clang defines in terms of them.
    linkage, visibility, vis_explicit = CC.getLinkageAndVisibility(ity)
    @test linkage === CC.getLinkage(ity)
    @test visibility === CC.getVisibility(ity)
    @test vis_explicit === CC.isVisibilityExplicit(ity)

    # isNonConstantStorage carries the reason isConstantStorage drops; the two must stay
    # exact complements for both a non-const and a const-qualified receiver.
    # a plain `int` is not constant storage, and the reason says which of the three it is
    reason = CC.isNonConstantStorage(int_qt, ctx, false, false)
    @test reason === CC.LibClangEx.CXNonConstantStorageReason_NonConstNonReferenceType
    @test CC.isConstantStorage(int_qt, ctx, false, false) === (reason === nothing)
    const_qt = CC.withConst(int_qt)
    const_reason = CC.isNonConstantStorage(const_qt, ctx, false, false)
    @test CC.isConstantStorage(const_qt, ctx, false, false) === (const_reason === nothing)

    # ExtVectorType: `x`/`y`/`z`/`w` (and `r`/`g`/`b`/`a`) are the point accessors for
    # components 0-3, so all four fit a 4-vector while a character naming no component is
    # rejected outright; the numeric spelling decodes '0'-'9' and 'a'-'f' as 0-15.
    evt = CC.resolve(CC.getTypePtr(CC.getExtVectorType(ctx, float_qt, 4)))
    @test evt isa CC.ExtVectorType
    @test CC.getNumElements(evt) == 4
    @test CC.isAccessorWithinNumElements(evt, 'w', false) === true
    @test CC.isAccessorWithinNumElements(evt, 'q', false) === false
    @test CC.isAccessorWithinNumElements(evt, '3', true) === true
    @test CC.isAccessorWithinNumElements(evt, '7', true) === false

    # The dependent nodes need a value-dependent Expr; the template pattern's
    # `int wlpt_arr[WlptN]` supplies one.
    @assert f(I, "WlptDep")
    patt = CC.getTemplatedDecl(CC.ClassTemplateDecl(get_decl(f)))
    dsaty = CC.resolve(CC.getTypePtr(CC.getType(first(CC.getFields(patt)))))
    @test dsaty isa CC.DependentSizedArrayType
    dep_e = CC.getSizeExpr(dsaty)

    # DependentBitIntType: signedness is the negation of isUnsigned, and the node is a leaf
    # -- no sugar, and desugaring hands back the node itself.
    dbi = CC.resolve(CC.getTypePtr(CC.getDependentBitIntType(ctx, false, dep_e)))
    @test dbi isa CC.DependentBitIntType
    @test CC.isSigned(dbi) === true
    @test CC.isUnsigned(dbi) === false
    @test CC.isSugared(dbi) === false
    # `desugar` hands back a `Type_` and `resolve` handed back the subclass; carrier
    # equality is the `clang::Type *` they share, so the two compare directly
    @test CC.getTypePtr(CC.desugar(dbi)) == dbi

    dispose(I)
end

@testset "the split single-step desugar and the Objective-C probes on clang::Type" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    typedef int TrqInt;
    typedef const TrqInt TrqCInt;
    TrqCInt trq_ci = 0;
    int trq_i = 0;
    struct TrqRec { int m; };
    TrqRec trq_r;
    """)
    f = DeclFinder(I)
    vqt(name) = (f(I, name); CC.getType(CC.VarDecl(get_decl(f))))

    # SplitQualType::getSingleStepDesugaredType peels one level off the pair `split` returns
    # and carries the qualifiers collected so far along with it. TrqCInt hides its const inside
    # the typedef, so the local split sees no qualifier and the first step exposes the const.
    ty0, q0 = CC.split(vqt("trq_ci"))
    @test CC.hasConst(q0) == false

    # The number of steps to the leaf is a property of how the sugar nests, not something to
    # hard-code. Walk to the fixed point and check the invariants that do hold: qualifiers
    # only accumulate, and the leaf is exactly what the one-shot full desugar reports.
    ty, q = ty0, q0
    steps = 0
    while steps < 16
        tnext, qnext = CC.getSingleStepDesugaredType(ty, q)
        tnext.ptr == ty.ptr && break
        @test CC.hasConst(qnext) >= CC.hasConst(q)   # false <= true; never lost
        ty, q = tnext, qnext
        steps += 1
    end
    @test steps > 0
    @test CC.resolve(ty) isa CC.BuiltinType
    @test CC.hasConst(q) == true                     # the const written into TrqCInt survived

    tyN, qN = CC.getSplitDesugaredType(vqt("trq_ci"))
    @test ty.ptr == tyN.ptr
    @test q == qN
    @test CC.hasConst(qN) == true

    # The Objective-C probes on clang::Type are total: they dig through sugar for the shape
    # they name and answer NULL otherwise, and a C++ translation unit holds no Objective-C
    # object type at all, so each of them reports a NULL carrier here.
    for t in (CC.getTypePtr(vqt("trq_i")), CC.getTypePtr(vqt("trq_r")))
        @test CC.is_null_handle(CC.getAsObjCInterfaceType(t))
        @test CC.is_null_handle(CC.getAsObjCInterfacePointerType(t))
        @test CC.is_null_handle(CC.getAsObjCQualifiedIdType(t))
        @test CC.is_null_handle(CC.getAsObjCQualifiedClassType(t))
        @test CC.is_null_handle(CC.getAsObjCQualifiedInterfaceType(t))
    end

    dispose(I)
end

@testset "pipe types, the extended-vector leaf and the Objective-C kind-of probe" begin
    I = create_interpreter(String[])
    CC.parse(I, """
    int tps_anchor = 0;
    """)
    ctx = CC.get_ast_context(I)
    ity = CC.IntTy(ctx)
    int_qt = CC.get_qual_type(ity)
    float_qt = CC.get_qual_type(CC.FloatTy(ctx))

    # PipeType is built through the ASTContext rather than parsed: the `pipe` keyword needs
    # an OpenCL translation unit, while getReadPipeType/getWritePipeType build the node in
    # any language mode. The element type read back is the one the builder was handed, and
    # the node is a canonical leaf -- no sugar, and desugaring hands back the node itself.
    #
    # `desugar` hands back a `Type_` while `resolve` hands back the subclass; carrier equality
    # is the `clang::Type *` the two share, so they compare directly.
    rp = CC.resolve(CC.getTypePtr(CC.getReadPipeType(ctx, int_qt)))
    @test rp isa CC.PipeType
    @test CC.getTypePtr(CC.getElementType(rp)).ptr === CC.getTypePtr(int_qt).ptr
    @test CC.isReadOnly(rp) === true
    @test CC.isSugared(rp) === false
    @test CC.getTypePtr(CC.desugar(rp)) == rp

    # The read/write flag is part of the folding profile, so the two pipes over the same
    # element type are distinct nodes.
    wp = CC.resolve(CC.getTypePtr(CC.getWritePipeType(ctx, int_qt)))
    @test wp isa CC.PipeType
    @test CC.isReadOnly(wp) === false
    @test wp != rp

    # ExtVectorType is a canonical leaf too.
    evt = CC.resolve(CC.getTypePtr(CC.getExtVectorType(ctx, float_qt, 4)))
    @test evt isa CC.ExtVectorType
    @test CC.isSugared(evt) === false
    @test CC.getTypePtr(CC.desugar(evt)) == evt

    # isObjCIdOrObjectKindOfType matches `id` and __kindof object types, neither of which a
    # C++ translation unit can spell; what is worth asserting here is that the bound
    # out-param comes back defined -- a NULL carrier, not uninitialised memory.
    matched, bound = CC.isObjCIdOrObjectKindOfType(ity, ctx)
    @test matched === false
    @test CC.is_null_handle(bound)

    dispose(I)
end

@testset "a null QualType is rejected however its qualifier bits are set" begin
    # A QualType's opaque value is a PointerIntPair of the type pointer and the fast
    # qualifiers, so comparing it against C_NULL is NOT the same question as asking clang
    # whether a type is there. `@check_ptrs` goes through `is_null_handle`, which has a
    # QualType method delegating to isNull, so both spellings of "absent" are refused.
    I = create_interpreter()
    ctx = CC.getASTContext(CC.get_sema(I))

    plain = CC.QualType(C_NULL)
    @test CC.isNull(plain)
    @test CC.is_null_handle(plain)

    # A null type carrying only qualifier bits: the fast qualifiers live in the opaque
    # value's low bits, and 0x1 is `const`, so the handle is non-zero with no type behind it.
    qualified = CC.QualType(Ptr{Cvoid}(UInt(0x1)))
    @test qualified.ptr != C_NULL          # the raw handle looks non-null ...
    @test CC.isNull(qualified)             # ... but clang says there is no type
    @test CC.is_null_handle(qualified)     # so the gate must still refuse it

    # a real type is accepted by both
    int_ty = CC.get_qual_type(CC.jlty_to_clty(Int32, ctx))
    @test !CC.isNull(int_ty)
    @test !CC.is_null_handle(int_ty)

    dispose(I)
end

@testset "TagType injection and template, PredefinedSugarType" begin
    I = create_interpreter(String[])
    CC.parse(I, """
             struct TgSelf { TgSelf *me; };
             TgSelf tg_self;
             template <class T> struct TgTpl {};
             TgTpl<int> tg_tpl;
             auto tg_size = sizeof(int);
             """)
    ctx = CC.get_ast_context(I)
    var(name) = CC.VarDecl(CC.find_decl(I, name))
    outside = CC.resolve(CC.getTypePtr(CC.getType(var("tg_self"))))
    @test outside isa CC.RecordType
    @test !CC.isInjected(outside)
    @test CC.is_null_handle(CC.getTemplateDecl(outside))

    # inside its own class the name found is the injected one
    me = only(CC.getFields(CC.CXXRecordDecl(CC.find_decl(I, "TgSelf"))))
    inside = CC.resolve(CC.getTypePtr(CC.getPointeeType(CC.getTypePtr(CC.getType(me)))))
    @test inside isa CC.RecordType
    @test CC.isInjected(inside)

    spec = CC.resolve(CC.getTypePtr(CC.getCanonicalType(ctx, CC.getType(var("tg_tpl")))))
    @test spec isa CC.RecordType
    @test CC.getName(CC.getTemplateDecl(spec)) == "TgTpl"

    # `sizeof` has a named type that no header declares; the integer under it is the target's
    size = only(n for n in CC.subtree(CC.getInit(var("tg_size"))) if n isa CC.UnaryExprOrTypeTraitExpr)
    sugar = CC.resolve(CC.getTypePtr(CC.getType(size)))
    @test sugar isa CC.PredefinedSugarType
    @test CC.getName(CC.getIdentifier(sugar)) == "__size_t"
    @test CC.isSugared(sugar)
    @test CC.getCanonicalType(ctx, CC.desugar(sugar)).ptr == CC.getCanonicalType(ctx, CC.getSizeType(ctx)).ptr
    @test CC.resolve(CC.getTypePtr(CC.desugar(sugar))) isa CC.BuiltinType
    dispose(I)
end
