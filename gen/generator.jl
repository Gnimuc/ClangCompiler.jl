using Clang: Clang
using Clang.Generators

# libclang 22 stopped reporting `CXType_Elaborated`: `struct S` written with its keyword now has
# the kind of the type itself. Clang.jl 0.19 keys on the old kind to tell a typedef of a tag type
# from any other, and without it reads every opaque handle here as a typedef of an unknown name.
# In C a record or enum type that is reached directly, rather than through a typedef, can only
# have been written with its tag, so its kind answers the same question. Drop these two once
# Clang.jl does.
let tag_kinds = (Clang.CXType_Record, Clang.CXType_Enum)
    Clang.is_elaborated(ty::Clang.CXType) = Clang.kind(ty) == Clang.CXType_Elaborated || Clang.kind(ty) in tag_kinds
    Clang.getNamedType(ty::Clang.CXType) = Clang.kind(ty) in tag_kinds ? ty : Clang.clang_Type_getNamedType(ty)
end

@add_def time_t
@add_def LLVMModuleRef
@add_def LLVMOpaqueModule
@add_def LLVMOpaqueContext
@add_def LLVMContextRef
@add_def LLVMMemoryBufferRef
@add_def LLVMGenericValueRef
@add_def LLVMTypeRef
@add_def LLVMOpaqueValue
@add_def LLVMValueRef

options = load_options(joinpath(@__DIR__, "option.toml"))

using Pkg: Pkg
import BinaryBuilderBase: PkgSpec, Prefix, temp_prefix, setup_dependencies, cleanup_dependencies, destdir

const libdir = joinpath(@__DIR__, "..", "lib")

cd(@__DIR__) do
    for (llvm_version, julia_version) in ((v"23.1.4", v"1.14"),)
        @info "Generating..." llvm_version julia_version
        # Pinned: an unversioned spec installs the newest LLVM_full_jll there is, and
        # `llvm_version` would then name the output directory and nothing else. The version
        # goes in as a string, which Pkg reads as a spec; handed a `VersionNumber`, Pkg's
        # `add` under a foreign `julia_version` fails to find the package's source path.
        dependencies = PkgSpec[PkgSpec(; name="LLVM_full_jll", version=string(llvm_version))]
        temp_prefix() do prefix
            # let prefix = Prefix(mktempdir())
            platform = Pkg.BinaryPlatforms.HostPlatform()
            platform["llvm_version"] = string(llvm_version.major)
            platform["julia_version"] = string(julia_version)
            artifact_paths = setup_dependencies(prefix, dependencies, platform; verbose=true)

            let options = deepcopy(options)
                output_file_path = joinpath(libdir, string(llvm_version.major), options["general"]["output_file_path"])
                isdir(dirname(output_file_path)) || mkpath(dirname(output_file_path))
                options["general"]["output_file_path"] = output_file_path

                llvm_include_dir = joinpath(destdir(prefix, platform), "include")
                include_dir = joinpath(@__DIR__, "..", "deps", "ClangExtra", "include")

                # each vendored node .inc defines hundreds of transient per-class
                # X-macros (WHILESTMT/EXPR…; FUNCTION/NAMESPACE…; NON_CANONICAL_TYPE…;
                # INHERITABLE_ATTR…); ignore them all, self-syncing with whatever
                # the pinned .inc files define
                for inc in ("StmtNodes.inc", "DeclNodes.inc", "TypeNodes.inc", "AttrList.inc")
                    inc_path = joinpath(include_dir, "clang-ex", "AST", inc)
                    for line in eachline(inc_path)
                        m = match(r"^#\s*define ([A-Z][A-Z0-9_]*)\(", line)
                        m === nothing && continue
                        push!(options["general"]["output_ignorelist"], m.captures[1])
                    end
                end
                args = get_default_args()
                push!(args, "-isystem$llvm_include_dir")
                push!(args, "-I$include_dir")

                headers = detect_headers(include_dir, args, options, x -> endswith(x, "CMakeLists.txt"))

                ctx = create_context(headers, args, options)

                build!(ctx)

                # Clang.jl emits each opaque handle's phantom as a bare `mutable struct
                # CXFooImpl end`, and gives no hook for a supertype. Attach one here: it is
                # what lets a single method in src/clang/handles.jl speak about any two
                # handles of this package at once, and so refuse a conversion between them.
                out = output_file_path
                src = read(out, String)
                src, n = let pat = r"^mutable struct (CX\w+Impl) end"m
                    replace(src, pat => s"mutable struct \1 <: AbstractCXImpl end"),
                    length(collect(eachmatch(pat, src)))
                end
                @assert n > 900 "phantom post-pass matched $n structs; Clang.jl's shape changed"
                write(out, src)
                @info "attached AbstractCXImpl to the generated phantoms" count = n
            end

            cleanup_dependencies(prefix, artifact_paths, platform)
        end
    end
end

include(joinpath(@__DIR__, "stmt_nodes.jl"))
include(joinpath(@__DIR__, "decl_nodes.jl"))
include(joinpath(@__DIR__, "type_nodes.jl"))
include(joinpath(@__DIR__, "attr_nodes.jl"))
include(joinpath(@__DIR__, "handle_converts.jl"))
