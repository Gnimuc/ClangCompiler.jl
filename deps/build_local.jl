# build a local version of ClangExtra

using Pkg
Pkg.activate(@__DIR__)
Pkg.instantiate()

if haskey(ENV, "GITHUB_ACTIONS")
    println("::warning ::Using a locally-built ClangExtra; A bump of libclangex_jll will be required before releasing ClangCompiler.jl.")
end

using Pkg, Scratch, Preferences, Libdl, CMake_jll

ClangCompiler = Base.UUID("06fc9500-c033-43bc-8ca2-e20da63309d9")

# get scratch directories
scratch_dir = get_scratch!(ClangCompiler, "build")
isdir(scratch_dir) && rm(scratch_dir; recursive=true)
source_dir = joinpath(@__DIR__, "ClangExtra")

# get build directory
build_dir = if isempty(ARGS)
    mktempdir()
else
    ARGS[1]
end
mkpath(build_dir)

# download LLVM
Pkg.activate(; temp=true)
# `cglobal` takes no computed library name from Julia 1.14 on, hence the explicit lookup.
llvm_assertions = Libdl.dlsym(Libdl.dlopen(Base.libllvm_path()), :_ZN4llvm24DisableABIBreakingChecksE;
                              throw_error=false) === nothing
llvm_pkg_version = "$(Base.libllvm_version.major).$(Base.libllvm_version.minor)"
LLVM = if llvm_assertions
    Pkg.add(; name="LLVM_full_assert_jll", version=llvm_pkg_version)
    using LLVM_full_assert_jll
    LLVM_full_assert_jll
else
    Pkg.add(; name="LLVM_full_jll", version=llvm_pkg_version)
    using LLVM_full_jll
    LLVM_full_jll
end
LLVM_DIR = joinpath(LLVM.artifact_dir, "lib", "cmake", "llvm")
Clang_DIR = joinpath(LLVM.artifact_dir, "lib", "cmake", "clang")

# build and install
@info "Building" source_dir scratch_dir build_dir LLVM_DIR Clang_DIR
function build_clangex(cmake_path)
    config_opts = `-DLLVM_DIR=$(LLVM_DIR) -DClang_DIR=$(Clang_DIR) -DCMAKE_INSTALL_PREFIX=$(scratch_dir)`
    if Sys.iswindows()
        # An msys2 gcc is newer than the runtime julia.exe ships, and a dynamic
        # libclangex.dll binds julia's older libstdc++ and libgcc by name at load, which
        # is the direction that does not work. BinaryBuilder builds never set this: their
        # curated GCC is older than julia's runtime, the supported direction. winpthread
        # is julia's either way; the option's comment in CMakeLists.txt says why.
        config_opts = `$config_opts -DCLANGEX_STATIC_GCC_RUNTIME=ON`
    end
    if Sys.iswindows()
        # prevent picking up MSVC
        config_opts = `$config_opts -G "MSYS Makefiles"`
    end
    run(`$cmake_path $config_opts -B$(build_dir) -S$(source_dir)`)
    run(`$cmake_path --build $(build_dir) --target install --parallel $(Sys.CPU_THREADS)`)
end

# In an MSYS2 shell, use the environment's own cmake instead of CMake_jll's:
# JLLWrappers uses PATH as the library path on Windows and prepends the
# artifact DLL directories to it, so gcc subprocesses spawned by the
# JLL-wrapped cmake resolve mismatched runtime DLLs from those directories
# and fail without a diagnostic.
msys2_cmake = Sys.iswindows() && haskey(ENV, "MSYSTEM") ? Sys.which("cmake") : nothing
if msys2_cmake !== nothing
    build_clangex(msys2_cmake)
else
    cmake() do cmake_path
        build_clangex(cmake_path)
    end
end

# discover built libraries
built_libs = filter(readdir(joinpath(scratch_dir, "lib"))) do file
    endswith(file, ".$(Libdl.dlext)")
end
lib_path = joinpath(scratch_dir, "lib", only(built_libs))
isfile(lib_path) || error("Could not find library $lib_path in build directory")

# The loader reuses the runtime DLLs julia has already loaded from its own bin directory,
# ahead of anything msys2 has, so an import library can promise at link time a name that
# the DLL julia loaded does not have: winpthreads' `*64` time functions, say, which its
# headers have redirected every timed call to since mingw-w64 13 and which the copy built
# from mingw-w64 v11.0.1 lacks. That surfaces inside `using ClangCompiler`, under a loader
# that names nothing; this names it, and fails the build. A LocalPreferences.toml written
# by an earlier build names this same path, so a library that fails is removed rather than
# left there for it to load.
if Sys.iswindows()
    include("pe.jl")
    try
        check_imports(lib_path)
        # CLANGEX_STATIC_GCC_RUNTIME links libgcc and libstdc++ into the library itself; an
        # import of either DLL means it did not, and the loader would bind julia's older copies.
        imported = lowercase.(collect(keys(pe_imports(lib_path))))
        for dll in ("libstdc++-6.dll", "libgcc_s_seh-1.dll")
            dll in imported &&
                error("$(basename(lib_path)) imports $dll; CLANGEX_STATIC_GCC_RUNTIME did not take effect")
        end
    catch
        rm(lib_path; force=true)
        rethrow()
    end
end

# tell ClangCompiler.jl to load our library instead of the default artifact one
set_preferences!(joinpath(dirname(@__DIR__), "LocalPreferences.toml"), "ClangCompiler", "libclangex" => lib_path;
                 force=true)
