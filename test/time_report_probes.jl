# Run by test/time_report.jl, which says why it has a process to itself, and not included by
# test/runtests.jl.
#
# `-ftime-report` has code generation time itself against the instance's timer group, which exists
# only if something created it: without one, generating code reads through a null pointer.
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

@testset "EmitBackendOutput under -ftime-report" begin
    # An interpreter was given its timer when it was built, so its own module goes through the
    # timed pipeline. That rewrites the increment's module in place, so the interpreter is left
    # undisposed, as in test/clang/api/CodeGen/BackendUtil.jl.
    J = create_interpreter(["-ftime-report"])
    mod = CC.getModule(CC.parse(J, "extern \"C\" int beu_timed(int a) { return a; }"))
    out = joinpath(mktempdir(), "timed.ll")
    @test CC.hasFrontendTimer(get_instance(J))
    @test CC.EmitBackendOutput(get_instance(J), mod, CC.LibClangEx.CXBackendAction_Backend_EmitLL, out)
    @test occursin("beu_timed", read(out, String))
end

@testset "IRGenerator | under -ftime-report" begin
    gen = create_irgenerator("""extern "C" int irg_t(int a) { return a; }"""; args=["-ftime-report"])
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
