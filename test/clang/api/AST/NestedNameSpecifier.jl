using ClangCompiler
import ClangCompiler as CC
using ClangCompiler: create_interpreter, dispose, DeclFinder, get_decl
using Test

@testset "NestedNameSpecifier navigation" begin
    I = create_interpreter(["-std=c++20"])
    CC.parse(I, """
    namespace A { namespace B { struct S {}; } }
    A::B::S nns_ab;
    struct Outer { struct Inner {}; };
    Outer::Inner nns_oi;
    namespace Shrt = A::B;
    Shrt::S nns_alias;
    ::A::B::S nns_fq;
    template<typename T> struct Dep { typename T::foo::type m; };
    """)
    f = DeclFinder(I)
    varof(name) = (@test f(I, name); CC.VarDecl(get_decl(f)))

    tyof(name) = CC.resolve(CC.getTypePtr(CC.getType(varof(name))))

    ty_ab = tyof("nns_ab")
    @test ty_ab isa CC.RecordType
    nns_ab = CC.getQualifier(ty_ab)
    @test CC.getKind(nns_ab) == CC.LibClangEx.CXNestedNameSpecifierKind_Namespace
    @test CC.getName(nns_ab) == "A::B::"
    ns_ab, prefix = CC.getAsNamespaceAndPrefix(nns_ab)
    @test CC.getName(ns_ab) == "B"
    # canonically a namespace is itself, however it was reached
    @test !CC.isCanonical(nns_ab)
    canon_ab = CC.getCanonical(nns_ab)
    @test CC.isCanonical(canon_ab)
    @test CC.getAsNamespaceAndPrefix(canon_ab)[1].ptr == ns_ab.ptr
    @test !CC.isFullyQualified(nns_ab)
    @test CC.isDependent(nns_ab) == false
    @test CC.isInstantiationDependent(nns_ab) == false
    @test !(CC.containsUnexpandedParameterPack(nns_ab))
    @test !(CC.containsErrors(nns_ab))
    redirect_stdio(; stderr=devnull) do
        @test CC.dump(nns_ab) === nothing
    end

    @test CC.getKind(prefix) == CC.LibClangEx.CXNestedNameSpecifierKind_Namespace
    @test CC.getName(prefix) == "A::"
    ns_a, outermost = CC.getAsNamespaceAndPrefix(prefix)
    @test CC.getName(ns_a) == "A"
    # the empty specifier is a value of its own: a NULL handle, with a kind and nothing else
    @test CC.is_null_handle(outermost)
    @test CC.getKind(outermost) == CC.LibClangEx.CXNestedNameSpecifierKind_Null
    @test_throws AssertionError CC.getName(outermost)

    # the builder inverts the accessor, and the arena uniques what it builds
    ctx = CC.get_ast_context(I)
    @test CC.NestedNameSpecifier(ctx, ns_ab, prefix).ptr == nns_ab.ptr
    @test CC.NestedNameSpecifier(ctx, ns_a, outermost).ptr == prefix.ptr

    # `::A::B::S` is the same type written from the global scope
    nns_fq = CC.getQualifier(tyof("nns_fq"))
    @test CC.isFullyQualified(nns_fq)
    @test CC.getName(nns_fq) == "::A::B::"
    fq_root = CC.getAsNamespaceAndPrefix(CC.getAsNamespaceAndPrefix(nns_fq)[2])[2]
    @test CC.getKind(fq_root) == CC.LibClangEx.CXNestedNameSpecifierKind_Global
    @test fq_root.ptr == CC.getGlobal(CC.NestedNameSpecifier).ptr

    nns_oi = CC.getQualifier(tyof("nns_oi"))
    @test CC.getKind(nns_oi) == CC.LibClangEx.CXNestedNameSpecifierKind_Type
    # each accessor belongs to one kind, and refuses the others
    @test_throws AssertionError CC.getAsNamespaceAndPrefix(nns_oi)
    @test_throws AssertionError CC.getAsType(nns_ab)
    @test_throws AssertionError CC.getAsMicrosoftSuper(nns_oi)
    @test CC.getName(nns_oi) == "Outer::"
    @test CC.getName(CC.getAsRecordDecl(nns_oi)) == "Outer"
    @test CC.getAsString(CC.QualType(CC.getAsType(nns_oi))) == "Outer"

    # an alias is a namespace component like any other, holding the alias as written
    nns_al = CC.getQualifier(tyof("nns_alias"))
    @test CC.getKind(nns_al) == CC.LibClangEx.CXNestedNameSpecifierKind_Namespace
    @test CC.getName(nns_al) == "Shrt::"
    ns_al = CC.getAsNamespaceAndPrefix(nns_al)[1]
    @test CC.getName(ns_al) == "Shrt"
    @test CC.resolve(ns_al) isa CC.NamespaceAliasDecl
    @test CC.resolve(ns_ab) isa CC.NamespaceDecl
    # and the canonical specifier looks through it
    @test !CC.isCanonical(nns_al)
    @test CC.getCanonical(nns_al).ptr == canon_ab.ptr

    @test f(I, "Dep")
    ctd = CC.ClassTemplateDecl(get_decl(f))
    found_dep = false
    for fld in CC.getFields(CC.getTemplatedDecl(ctd))
        dnt = CC.resolve(CC.getTypePtr(CC.getType(fld)))
        dnt isa CC.DependentNameType || continue
        nns_dep = CC.getQualifier(dnt)
        @test CC.getKind(nns_dep) == CC.LibClangEx.CXNestedNameSpecifierKind_Type
        @test CC.getName(nns_dep) == "T::foo::"
        @test CC.isDependent(nns_dep)
        # `T::foo` is a dependent name standing where a type goes, and `T` is its prefix
        foo = CC.resolve(CC.getAsType(nns_dep))
        @test foo isa CC.DependentNameType
        @test CC.getName(CC.getIdentifier(foo)) == "foo"
        @test CC.getPrefix(foo).ptr == CC.getQualifier(foo).ptr
        @test CC.getName(CC.getPrefix(foo)) == "T::"
        found_dep = true
    end
    @test found_dep

    dispose(f)
    dispose(I)
end
