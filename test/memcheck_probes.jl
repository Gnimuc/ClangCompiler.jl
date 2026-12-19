# Run by test/memcheck.jl, in a process whose LLVM.jl has the `memcheck` preference on. It is not
# a test file of its own: each probe prints its name on the stream memcheck reports on, and the
# parent reads what memcheck said between one name and the next.
using ClangCompiler
import ClangCompiler as CC
using ClangCompiler: LLVM, create_interpreter, get_instance, dispose

probe(name) = println(Core.stdout, "@probe ", name)

probe("enabled $(LLVM.memcheck_enabled)")
I = create_interpreter(String[])
cg = CC.getCodeGen(I.interp)

# A module that was adopted and then disposed of leaves memcheck a record keyed by its handle,
# and clang can allocate its next module at that address. The probes give a module clang still
# owns such a record, freeing nothing, and then reach the module through a wrapper. Each record
# is made on lines of its own: memcheck reports one problem per allocation and disposal site.

# A plain wrapper matches the record, so memcheck reports the use. Without this the probes
# below could pass because nothing is ever reported.
ref = CC.GetModule(cg).ref
probe("control")
stale = LLVM.adopt(LLVM.Module(ref))
LLVM.mark_dispose(_ -> nothing, stale)
LLVM.Module(ref).name

probe("GetModule")
stale = LLVM.adopt(LLVM.Module(ref))
LLVM.mark_dispose(_ -> nothing, stale)
CC.GetModule(cg).name

ptu = CC.parse(I, """extern "C" int memcheck_probe(void) { return 1; }""")
pref = CC.getModule(ptu).ref
probe("getModule")
stale = LLVM.adopt(LLVM.Module(pref))
LLVM.mark_dispose(_ -> nothing, stale)
CC.getModule(ptu).name

# StartModule returns a module it has just allocated, so the record has to come from a real
# disposal at an address the allocator then hands out again: the released module's.
probe("StartModule")
ctx = CC.GetModule(cg).context
reused = false
for i = 1:100
    released = CC.ReleaseModule(cg)
    addr = released.ref
    LLVM.dispose(released)
    started = CC.StartModule(cg, ctx, "memcheck_probe_$i")
    if started.ref == addr
        started.name
        global reused = true
        break
    end
end
probe("StartModule reused $reused")

# What the caller owns stays tracked: a released module nobody disposes of is reported at exit.
probe("leak")
lctx = LLVM.Context()
standalone = CC.CodeGenerator(get_instance(I), "memcheck_probe_kept", lctx)
kept = CC.ReleaseModule(standalone)
dispose(standalone)
dispose(I)
