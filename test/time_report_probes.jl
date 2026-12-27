# Run by test/time_report.jl, which says why it has a process to itself and reads the reports this
# one leaves on stderr, and not included by test/runtests.jl.
#
# `-ftime-report` has code generation time itself against the instance's timer group, which exists
# only if something created it: without one, generating code reads through a null pointer. It stops
# the instance's frontend timer while its own runs, so that one has to be running already.
using ClangCompiler
import ClangCompiler as CC
using ClangCompiler: LLVM, create_interpreter, create_irgenerator, take_module, compile, get_function_pointer,
                     get_instance, dispose
using Test

@testset "the drivers give an instance its timer only under -ftime-report" begin
    plain = create_interpreter(String[])
    @test !CC.getTimePasses(CC.getCodeGenOpts(get_instance(plain)))
    @test !CC.hasFrontendTimer(get_instance(plain))
    dispose(plain)
    timed = create_interpreter(["-ftime-report"])
    @test CC.getTimePasses(CC.getCodeGenOpts(get_instance(timed)))
    @test CC.hasFrontendTimer(get_instance(timed))
    dispose(timed)
end

@testset "the interpreter's frontend timer runs only while clang does" begin
    # Clang starts the timer again whenever it is done generating code, so each of these finds it
    # stopped only because this package stopped it. Left running, it would count the time until
    # the next increment.
    I = create_interpreter(["-ftime-report"])
    ci = get_instance(I)
    @test !CC.isFrontendTimerRunning(ci)
    CC.parse(I, """
             template <class T> constexpr int fet_size() { return sizeof(T); }
             template <int N> struct FetN { using type = int; };
             template <class T> struct FetT { int a[fet_size<T>()]; using type = T; };
             """)
    @test !CC.isFrontendTimerRunning(ci)

    # Looking a name up generates code as well when clang has to instantiate a function for it:
    # to work out a template argument, and to complete the class the name is looked up in.
    spec = CC.CXXScopeSpec()
    @test CC.parse_cxx_scope_spec(I, spec, "FetN<fet_size<int>()>::type") == "type"
    @test !CC.isFrontendTimerRunning(ci)
    dispose(spec)
    @test CC.decl_name(CC.find_decl(I, "FetT<char>::type")) == "type"
    @test !CC.isFrontendTimerRunning(ci)
    dispose(I)
end

@testset "EmitBackendOutput under -ftime-report" begin
    # An interpreter was given its timer when it was built, so its own module goes through the
    # timed pipeline. That rewrites the increment's module in place, so the interpreter is left
    # undisposed, as in test/clang/api/CodeGen/BackendUtil.jl.
    J = create_interpreter(["-ftime-report"])
    ci = get_instance(J)
    mod = CC.getModule(CC.parse(J, "extern \"C\" int beu_timed(int a) { return a; }"))
    out = joinpath(mktempdir(), "timed.ll")
    @test CC.hasFrontendTimer(ci)
    CC.startFrontendTimer(ci)
    @test CC.EmitBackendOutput(ci, mod, CC.LibClangEx.CXBackendAction_Backend_EmitLL, out)
    @test CC.isFrontendTimerRunning(ci)
    CC.stopFrontendTimer(ci)
    @test occursin("beu_timed", read(out, String))
end

@testset "IRGenerator | under -ftime-report" begin
    gen = create_irgenerator("""extern "C" int irg_t(int a) { return a; }"""; args=["-ftime-report"])
    @test !CC.isFrontendTimerRunning(get_instance(gen))
    mod = take_module(gen)
    @test occursin("irg_t", string(mod))
    LLVM.dispose(mod)
    dispose(gen)
end

@testset "Execution | under -ftime-report" begin
    I = create_interpreter(["-ftime-report"])
    compile(I, """extern "C" int timed_answer() { return 41 + 1; }""")
    @test ccall(get_function_pointer(I, "timed_answer"), Cint, ()) == 42
    dispose(I)
end
