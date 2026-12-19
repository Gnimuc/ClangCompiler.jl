using ClangCompiler
using Test

# LLVM.jl's memcheck is a compile-time preference, so these run in a process of their own: an
# environment ahead of this one on the load path turns it on, and test/memcheck_probes.jl says
# which probe each report belongs to.
@testset "memcheck | a module clang lends out is not mistaken for a disposed one" begin
    out, err, ok = mktempdir() do env
        write(joinpath(env, "Project.toml"), "[extras]\nLLVM = \"929cbde3-209d-540e-8aea-75f648917ca0\"\n")
        write(joinpath(env, "LocalPreferences.toml"), "[LLVM]\nmemcheck = \"true\"\n")
        load_path = join([env, "@", "@stdlib"], Sys.iswindows() ? ';' : ':')
        cmd = `$(Base.julia_cmd()) --startup-file=no --project=$(Base.active_project())
               $(joinpath(@__DIR__, "memcheck_probes.jl"))`
        out, err = IOBuffer(), IOBuffer()
        proc = run(pipeline(ignorestatus(addenv(cmd, "JULIA_LOAD_PATH" => load_path)); stdout=out, stderr=err))
        String(take!(out)), String(take!(err)), success(proc)
    end
    ok || println(out, err)
    @test ok

    sections = Dict{String,String}()
    for chunk in split(out, "@probe ")[2:end]
        parts = split(chunk, '\n'; limit=2)
        sections[strip(parts[1])] = length(parts) == 2 ? parts[2] : ""
    end
    used_after_dispose(name) = occursin("is being used after it was disposed of", get(sections, name, ""))

    @test haskey(sections, "enabled true")
    # a plain wrapper is reported, which is what makes the three below able to fail
    @test used_after_dispose("control")
    @test !used_after_dispose("GetModule")
    @test !used_after_dispose("getModule")
    @test haskey(sections, "StartModule reused true")
    @test !used_after_dispose("StartModule")
    @test occursin("An instance of LLVM.Module was not properly disposed of", get(sections, "leak", ""))
end
