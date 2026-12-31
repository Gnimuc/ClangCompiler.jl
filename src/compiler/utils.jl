"""
    const SOURCE_LANGUAGES

The `language` values [`create_parser`](@ref) and [`create_irgenerator`](@ref) accept, and the
`-x` spelling each selects.
"""
const SOURCE_LANGUAGES = (c="c", cxx="c++", objc="objective-c", objcxx="objective-c++")

"""
    is_cxx_language(language::Symbol) -> Bool
Whether `language` selects the C++ build environment — which shard's system includes are on
the search path — rather than the C one.
"""
is_cxx_language(language::Symbol) = language in (:cxx, :objcxx)

"""
    check_language(language::Symbol) -> Symbol
Return `language` if it is one of [`SOURCE_LANGUAGES`](@ref), and throw `ArgumentError`
otherwise.
"""
function check_language(language::Symbol)
    haskey(SOURCE_LANGUAGES, language) ||
        throw(ArgumentError("language must be one of $(keys(SOURCE_LANGUAGES)), got :$language"))
    return language
end

"""
    create_invocation(name::String, args::Vector{String}; show_colors::Bool=false, consumer=nothing) -> CompilerInvocation
Parse the driver command line `args` for the input called `name`, and throw `ArgumentError` when
clang rejects it. `name` is never opened.

An instance is bound to its invocation from the start, so the command line is parsed before
there is an instance, against an engine that lives only for this call. That is what clang's own
`cc1_main` does too, and the order matters: an engine built from the finished invocation honours
every `-W`/`-Werror` in `args`, where one built any earlier would ignore them.

`consumer` receives the driver's complaints when given, borrowed; otherwise they go to stderr.
The result is the caller's until a [`CompilerInstance`](@ref) adopts it.
"""
function create_invocation(name::String, args::Vector{String}; show_colors::Bool=false,
                           consumer::Union{Nothing,AbstractDiagnosticConsumer}=nothing)
    mark = _diagnostic_mark(consumer)
    opts = DiagnosticOptions()
    setShowColors(opts, show_colors)
    diag = consumer === nothing ? DiagnosticsEngine(opts) : DiagnosticsEngine(opts, consumer, false)
    try
        # A driver-only flag -- `-###`, `--version`, `-help` -- makes clang print and build no
        # compilation job at all, and `createFromCommandLine` has nothing to hand back. That is
        # a rejected argument list like any other from a caller's point of view, so it is
        # reported as one rather than as the assertion the wrapper raises.
        invocation = try
            createFromCommandLine(name, args, diag)
        catch e
            e isa AssertionError || rethrow()
            throw(ArgumentError("clang built no compilation job from these arguments — a \
                                 driver-only flag such as `-###`, `--version` or `-help` makes \
                                 it print instead of compile"))
        end
        # The engine goes away with this call, so this is the only moment a rejected argument
        # is observable at all. Unchecked it disappears and the caller gets a driver built from
        # a partially-parsed invocation.
        nerr = getNumErrors(diag)
        if nerr > 0
            dispose(invocation)
            throw(ArgumentError("clang rejected the compiler arguments ($nerr error(s))" *
                                _diagnostic_detail(consumer, mark)))
        end
        return invocation
    finally
        # The engine borrows the options, so it goes first.
        dispose(diag)
        dispose(opts)
    end
end
