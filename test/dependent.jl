using ClangCompiler
using Test
using libclangex_jll: libclangex_jll

# A package that depends on ClangCompiler loads it by UUID, out of the manifest, and the project
# it is loaded from need not mention ClangCompiler. This process has one that does, so the load
# runs in a process of its own: the same manifest, under a project that lists nothing.
@testset "loads from a project that does not list it" begin
    out, err, ok = mktempdir() do env
        write(joinpath(env, "Project.toml"), "")
        cp(Base.project_file_manifest_path(Base.active_project()), joinpath(env, "Manifest.toml"))
        code = """
               CC = Base.require(Base.PkgId(Base.UUID("$(Base.PkgId(ClangCompiler).uuid)"), "ClangCompiler"))
               print(try
                         CC.has_preference("ClangCompiler", "libclangex")
                     catch err
                         typeof(err)
                     end)
               """
        cmd = `$(Base.julia_cmd()) --startup-file=no --project=$env -e $code`
        out, err = IOBuffer(), IOBuffer()
        proc = run(pipeline(ignorestatus(addenv(cmd, "JULIA_LOAD_PATH" => "@")); stdout=out, stderr=err))
        String(take!(out)), String(take!(err)), success(proc)
    end
    # No preference reaches a package its project does not mention, so the child always uses the
    # JLL's library, and stops with a message of our own where the JLL has none for this LLVM.
    if libclangex_jll.is_available()
        ok || println(out, err)
        @test ok
        # a lookup by name fails there, so loading had to do without one
        @test out == "ArgumentError"
    else
        @test occursin("has no build for LLVM", err)
    end
end
