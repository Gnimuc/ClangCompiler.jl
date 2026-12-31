using ClangCompiler
import ClangCompiler as CC
using ClangCompiler: dispose
using Test

const SER_LXB = CC.LibClangEx

@testset "Serialization | ASTReader file inspection" begin
    # A buffering client rather than the default printer, so the deliberate failures below
    # are recorded instead of printed -- and so the buffer can prove the failure path ran
    # at all, which an empty return value on its own cannot.
    buf = CC.TextDiagnosticBuffer()
    diag = CC.DiagnosticsEngine(CC.DiagnosticIDs(), CC.DiagnosticOptions(), buf, false)
    fm = CC.FileManager()

    inv = CC.CompilerInvocation()
    lang_opts = CC.getLangOpts(inv)
    target_opts = CC.getTargetOpts(inv)
    pp_opts = CC.getPreprocessorOpts(inv)
    cg_opts = CC.getCodeGenOpts(inv)
    hs_opts = CC.getHeaderSearchOpts(inv)

    missing_pch = joinpath(mktempdir(), "no-such-file.pch")
    @test !isfile(missing_pch)
    plain_source = normpath(joinpath(@__DIR__, "..", "..", "..", "cxx", "main.cpp"))
    @test isfile(plain_source)

    errs() = Base.size(buf, SER_LXB.CXTextDiagnosticBuffer_Error)
    n0 = errs()

    # Nothing to read: the empty name is the failure report, and the diagnostic is what
    # says the call reached clang's reader rather than falling out early.
    @test CC.getOriginalSourceFile(missing_pch, fm, diag) == ""
    n1 = errs()
    @test n1 > n0
    @test occursin("no-such-file.pch", CC.getMessage(buf, SER_LXB.CXTextDiagnosticBuffer_Error, n1 - 1))

    # Readable, but not an AST file: same empty answer, and another diagnostic — so the two
    # failures are distinguishable from "the reader was never asked".
    @test CC.getOriginalSourceFile(plain_source, fm, diag) == ""
    n2 = errs()
    @test n2 > n1

    # isAcceptableASTFile answers with the bool alone and reports nothing, which is what
    # makes it usable as a pre-flight check: neither file is acceptable, and the error
    # count is exactly where the previous call left it.
    @test CC.isAcceptableASTFile(missing_pch, fm, lang_opts, cg_opts, target_opts, pp_opts, hs_opts) == false
    @test CC.isAcceptableASTFile(plain_source, fm, lang_opts, cg_opts, target_opts, pp_opts, hs_opts) == false
    @test CC.isAcceptableASTFile(plain_source, fm, lang_opts, cg_opts, target_opts, pp_opts, hs_opts;
                                 require_strict_option_matches=true) == false
    @test CC.isAcceptableASTFile(plain_source, fm, lang_opts, cg_opts, target_opts, pp_opts, hs_opts;
                                 specific_module_cache_path="/nonexistent/cache") == false
    @test errs() == n2

    # The success half the two failures exist to partition: a PCH this instance just
    # wrote names the source it was built from, and is acceptable under the options
    # it was compiled with. A wrapper stuck at the empty / false answers of the
    # missing-file path fails both.
    mktempdir() do dir
        src = joinpath(dir, "ser_input.cpp")
        write(src, "int ser_value = 1;\n")
        pch = joinpath(dir, "ser_input.pch")

        invok = CC.create_invocation(src, ["-std=c++17"])
        ci = CC.CompilerInstance(invok)  # adopts invok -- no dispose
        CC.createDiagnostics(ci)
        CC.setOutputFile(CC.getFrontendOpts(ci), pch)
        act = CC.GeneratePCHAction()
        @test CC.ExecuteAction(ci, act) == true
        dispose(act)
        @test isfile(pch)
        @test read(pch, 4) == b"CPCH"

        orig = CC.getOriginalSourceFile(pch, fm, diag)
        @test basename(orig) == "ser_input.cpp"
        @test CC.isAcceptableASTFile(pch, fm, CC.getLangOpts(ci), CC.getCodeGenOpts(ci),
                                     CC.getTargetOpts(ci), CC.getPreprocessorOpts(ci), CC.getHeaderSearchOpts(ci))
        dispose(ci)
    end

    dispose(inv)
    dispose(fm)
    dispose(diag)
    dispose(buf)
end
