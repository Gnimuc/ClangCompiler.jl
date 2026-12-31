using ClangCompiler
import ClangCompiler as CC
using ClangCompiler: create_interpreter, dispose, DeclFinder, get_decl
using Test

const TLX = CC.LibClangEx
# TypeLoc payload walk: parse declarators, then getTypeLoc -> resolve ->
# per-class payload accessors. Every non-NULL TypeLoc carrier is an owned heap
# box (create -> use -> dispose); resolve hits are second boxes disposed
# independently of their source. Assertions are host-portable: classof via
# resolve, validity, counts, and same-line written-order of encoded locations.

@testset "payload accessors" begin
    I = create_interpreter(String[])
    CC.parse(I, """
        int gi = 0;
        int *tp = &gi;
        int &lref = gi;
        int &&rref = 0;
        struct SBox { int fld; };
        int SBox::*mptr = &SBox::fld;
        int garr[7];
        int gfn(int a, double b);
        int (*pfn)(int) = nullptr;
        const int cqi = 1;
        template <typename T> struct TplBox { T v; };
        TplBox<int> tbox;
        struct SBox sval;
        int *_Nonnull nnp = &gi;
    """)
    f = DeclFinder(I)

    function tl_of(name)
        @assert f(I, name) "lookup failed: $name"
        return CC.getTypeLoc(CC.getTypeSourceInfo(CC.DeclaratorDecl(get_decl(f))))
    end

    # pointer declarator: star loc + pointee chain
    tl = tl_of("tp")
    @test !CC.isNull(tl)
    @test CC.getTypeLocClass(tl) == TLX.CXTypeLocClass_Pointer
    ptl = CC.resolve(tl)
    @test ptl isa CC.PointerTypeLoc
    @test CC.isValid(CC.getStarLoc(ptl))
    # the base method reached through a carrier still has to return this declarator's own
    # written extent; a default-constructed range would satisfy `isa SourceRange`
    ptl_rng = CC.getSourceRange(ptl)
    @test CC.isValid(ptl_rng.begin_loc)
    @test CC.isValid(ptl_rng.end_loc)
    # a pointer location is no array location, and the cast names both classes rather than
    # handing back a box over nothing — nothing to dispose on the failing path
    @test_throws CC.CastError CC.ArrayTypeLoc(ptl)
    nxt = CC.getNextTypeLoc(ptl)
    btl = CC.resolve(nxt)
    @test btl isa CC.BuiltinTypeLoc
    @test CC.isValid(CC.getBuiltinLoc(btl))
    CC.dispose(btl)
    CC.dispose(nxt)
    CC.dispose(ptl)
    CC.dispose(tl)

    # references: amp / amp-amp sigils
    tl = tl_of("lref")
    lv = CC.resolve(tl)
    @test lv isa CC.LValueReferenceTypeLoc
    @test CC.isValid(CC.getAmpLoc(lv))
    CC.dispose(lv)
    CC.dispose(tl)

    tl = tl_of("rref")
    rv = CC.resolve(tl)
    @test rv isa CC.RValueReferenceTypeLoc
    @test CC.isValid(CC.getAmpAmpLoc(rv))
    CC.dispose(rv)
    CC.dispose(tl)

    # member pointer
    tl = tl_of("mptr")
    mp = CC.resolve(tl)
    @test mp isa CC.MemberPointerTypeLoc
    @test CC.isValid(CC.getStarLoc(mp))
    CC.dispose(mp)
    CC.dispose(tl)

    # array: brackets + size expression
    tl = tl_of("garr")
    ar = CC.resolve(tl)
    @test ar isa CC.ArrayTypeLoc
    lb = CC.getLBracketLoc(ar)
    rb = CC.getRBracketLoc(ar)
    @test CC.isValid(lb) && CC.isValid(rb)
    @test UInt(lb.ptr) < UInt(rb.ptr)    # [ is written before ]
    sz = CC.getSizeExpr(ar)
    szr = CC.resolve(sz)
    @test szr isa CC.IntegerLiteral || szr isa CC.ConstantExpr
    CC.dispose(ar)
    CC.dispose(tl)

    # function: params + parens + local range
    @assert f(I, "gfn")
    fd = CC.FunctionDecl(get_decl(f))
    tl = CC.getTypeLoc(CC.getTypeSourceInfo(fd))
    fn = CC.resolve(tl)
    @test fn isa CC.FunctionTypeLoc
    @test CC.getNumParams(fn) == 2
    p0 = CC.getParam(fn, 0)
    p1 = CC.getParam(fn, 1)
    @test CC.getName(p0) == "a"
    @test CC.getName(p1) == "b"
    lp = CC.getLParenLoc(fn)
    rp = CC.getRParenLoc(fn)
    @test CC.isValid(lp) && CC.isValid(rp)
    @test UInt(lp.ptr) < UInt(rp.ptr)
    @test CC.isValid(CC.getLocalRangeBegin(fn))
    @test CC.isValid(CC.getLocalRangeEnd(fn))
    CC.dispose(fn)
    CC.dispose(tl)

    # parens around a declarator + IgnoreParens
    tl = tl_of("pfn")
    pp = CC.resolve(tl)
    @test pp isa CC.PointerTypeLoc
    inner = CC.getNextTypeLoc(pp)
    pr = CC.resolve(inner)
    @test pr isa CC.ParenTypeLoc
    @test CC.isValid(CC.getLParenLoc(pr)) && CC.isValid(CC.getRParenLoc(pr))
    unp = CC.IgnoreParens(pr)
    @test CC.getTypeLocClass(unp) == TLX.CXTypeLocClass_FunctionProto
    CC.dispose(unp)
    CC.dispose(pr)
    CC.dispose(inner)
    CC.dispose(pp)
    CC.dispose(tl)

    # qualified: const int
    tl = tl_of("cqi")
    @test CC.getTypeLocClass(tl) == TLX.CXTypeLocClass_Qualified
    q = CC.resolve(tl)
    @test q isa CC.QualifiedTypeLoc
    uq = CC.getUnqualifiedLoc(q)
    @test CC.getTypeLocClass(uq) == TLX.CXTypeLocClass_Builtin
    uq2 = CC.getUnqualifiedLoc(tl)    # base-level qualifier skip on the same box
    @test CC.getTypeLocClass(uq2) == TLX.CXTypeLocClass_Builtin
    CC.dispose(uq2)
    CC.dispose(uq)
    CC.dispose(q)
    CC.dispose(tl)

    # template specialization, written with no keyword
    tl = tl_of("tbox")
    ts = CC.resolve(tl)
    @test ts isa CC.TemplateSpecializationTypeLoc
    @test !CC.isValid(CC.getElaboratedKeywordLoc(ts))
    @test CC.getNumArgs(ts) == 1
    @test CC.isValid(CC.getTemplateNameLoc(ts))
    la = CC.getLAngleLoc(ts)
    ra = CC.getRAngleLoc(ts)
    @test CC.isValid(la) && CC.isValid(ra)
    @test UInt(la.ptr) < UInt(ra.ptr)
    CC.dispose(ts)
    CC.dispose(tl)

    # a record written with its keyword carries both locations itself
    tl = tl_of("sval")
    se = CC.resolve(tl)
    @test CC.getTypeLocClass(tl) == TLX.CXTypeLocClass_Record
    @test se isa CC.AbstractTagTypeLoc
    kw_loc = CC.getElaboratedKeywordLoc(se)
    name_loc = CC.getNameLoc(se)
    @test CC.isValid(kw_loc)
    @test CC.isValid(name_loc)
    @test UInt(kw_loc.ptr) < UInt(name_loc.ptr)
    CC.dispose(se)
    CC.dispose(tl)

    # attributed: nullability sugar over the pointer
    tl = tl_of("nnp")
    @test CC.getTypeLocClass(tl) == TLX.CXTypeLocClass_Attributed
    at = CC.resolve(tl)
    @test at isa CC.AttributedTypeLoc
    attr = CC.getAttr(at)
    @test CC.getKind(attr) == TLX.CXAttrKind_TypeNonNull
    mloc = CC.getModifiedLoc(at)
    @test CC.getTypeLocClass(mloc) == TLX.CXTypeLocClass_Pointer
    CC.dispose(mloc)
    CC.dispose(at)
    CC.dispose(tl)

    dispose(f)
    dispose(I)
end

@testset "TypeLoc resolve and navigation" begin
    I = create_interpreter(String[])
    CC.parse(I, "int *tlp;")
    f = DeclFinder(I)
    @test f(I, "tlp")
    vd = CC.VarDecl(get_decl(f))
    tl = CC.getTypeLoc(CC.getTypeSourceInfo(vd))   # owned box
    @test !CC.isNull(tl)
    @test CC.resolve(CC.getTypePtr(CC.getType(tl))) isa CC.PointerType
    @test CC.isValid((CC.getSourceRange(tl)).begin_loc)
    @test CC.isValid((CC.getSourceRange(tl)).end_loc)
    @test CC.isValid(CC.getBeginLoc(tl))

    nxt = CC.getNextTypeLoc(tl)                     # the pointee (int) loc; owned box
    @test CC.resolve(CC.getTypePtr(CC.getType(nxt))) isa CC.BuiltinType
    CC.dispose(nxt)
    CC.dispose(tl)
    dispose(f)
    dispose(I)
end

@testset "the keyword, qualifier and name every named type location carries" begin
    I = create_interpreter(["-std=c++20"])
    CC.parse(I, """
        namespace tlk { typedef int Td; template <class T> struct Ct { Ct(T); }; }
        namespace tlu { using tlk::Td; }
        typedef int TlkTd;
        using tlu::Td;
        using tlk::Ct;
        template <class T> struct TlkBase { typedef T type; };
        template <class T> struct TlkDep : TlkBase<T> {
            using typename TlkBase<T>::type;
            type uu;
            typename T::x dn_kw;
            T::x dn;
        };
        TlkTd td_bare; typename tlk::Td td_kw;
        Td us_bare; tlu::Td us_qual;
        tlk::Ct ct_qual(1); typename tlk::Ct ct_kw(1);
        struct TlkRec {}; TlkRec rec_bare; struct ::TlkRec rec_kw;
    """)
    fields = CC.getFields(CC.getTemplatedDecl(CC.ClassTemplateDecl(CC.find_decl(I, "TlkDep"))))
    field(name) = only(d for d in fields if CC.getName(d) == name)

    # one row per declaration: its location class, whether a keyword and a qualifier are written
    rows = [(CC.find_decl(I, "td_bare"), CC.TypedefTypeLoc, false, false),
            (CC.find_decl(I, "td_kw"), CC.TypedefTypeLoc, true, true),
            (CC.find_decl(I, "us_bare"), CC.UsingTypeLoc, false, false),
            (CC.find_decl(I, "us_qual"), CC.UsingTypeLoc, false, true),
            (CC.find_decl(I, "ct_qual"), CC.DeducedTemplateSpecializationTypeLoc, false, true),
            (CC.find_decl(I, "ct_kw"), CC.DeducedTemplateSpecializationTypeLoc, true, true),
            (CC.find_decl(I, "rec_bare"), CC.TagTypeLoc, false, false),
            (CC.find_decl(I, "rec_kw"), CC.TagTypeLoc, true, true),
            (field("uu"), CC.UnresolvedUsingTypeLoc, false, false),
            (field("dn_kw"), CC.DependentNameTypeLoc, true, true), (field("dn"), CC.DependentNameTypeLoc, false, true)]
    for (d, T, has_keyword, has_qualifier) in rows
        @testset "$(CC.getName(d))" begin
            decl = CC.DeclaratorDecl(d)
            tl = CC.getTypeLoc(CC.getTypeSourceInfo(decl))
            r = CC.resolve(tl)
            @test typeof(r) == T
            kw = CC.getElaboratedKeywordLoc(r)
            @test CC.isValid(kw) == has_keyword
            has_keyword && @test CC.getRawEncoding(kw) == CC.getRawEncoding(CC.getBeginLoc(tl))
            prefix = CC.getPrefix(tl)
            @test CC.hasQualifier(prefix) == has_qualifier
            if !(r isa CC.DeducedTemplateSpecializationTypeLoc)
                # the name is the last thing written in the type
                @test CC.getRawEncoding(CC.getNameLoc(r)) == CC.getRawEncoding(CC.getEndLoc(tl))
            end
            # the checked cast agrees with `resolve`, and refuses the class next to it
            again = T(tl)
            @test CC.getRawEncoding(CC.getElaboratedKeywordLoc(again)) == CC.getRawEncoding(kw)
            @test_throws CC.CastError (T === CC.TagTypeLoc ? CC.TypedefTypeLoc : CC.TagTypeLoc)(tl)
            foreach(CC.dispose, (again, prefix, r, tl))
        end
    end
    dispose(I)
end
