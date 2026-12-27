using ClangCompiler
using Test

# `-ftime-report` has LLVM time every pass it runs, and nothing turns that off again: Julia's own
# JIT is timed from then on, and the table is printed when the process exits, tens of thousands of
# lines long after a suite like this one. So whatever generates code under the flag does it in a
# process of its own, which runs test/time_report_probes.jl.
@testset "-ftime-report | code generation is timed, in a process of its own" begin
    cmd = `$(Base.julia_cmd()) --startup-file=no --project=$(Base.active_project())
           $(joinpath(@__DIR__, "time_report_probes.jl"))`
    out, err = IOBuffer(), IOBuffer()
    elapsed = @elapsed proc = run(pipeline(ignorestatus(cmd); stdout=out, stderr=err))
    out, err, ok = String(take!(out)), String(take!(err)), success(proc)
    ok || println(out, err)
    @test ok
    # LLVM prints this only when its passes were timed, so the probes did run under the flag
    @test occursin("Pass execution timing report", err)
    # Clang prints a report of its own for each timed instance the probes dispose of. The wall
    # seconds it gives the frontend are the last figure before that row's name, and as the
    # instances took turns, all of them together fit in the time this process waited.
    frontend = [parse(Float64, m[1]) for m in eachmatch(r"([\d.]+) \( *[\d.]+%\) +(?:\d+ +)?Front end", err)]
    @test length(frontend) == 4
    @test 0 < sum(frontend) < elapsed
end
