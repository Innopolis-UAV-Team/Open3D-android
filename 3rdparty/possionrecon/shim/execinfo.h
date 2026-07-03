// Android NDK does not provide <execinfo.h> (backtrace / backtrace_symbols).
// PoissonRecon's StackTracer::Trace() calls these on non-Windows platforms.
// Provide no-op stubs so the code compiles; Trace() will silently do nothing
// because backtrace returns 0 and backtrace_symbols returns NULL.
#ifndef OPEN3D_POISSON_SHIM_EXECINFO_H
#define OPEN3D_POISSON_SHIM_EXECINFO_H

#ifdef __cplusplus
extern "C" {
#endif

static inline int backtrace(void **buffer, int size) {
    (void)buffer;
    (void)size;
    return 0;
}

static inline char **backtrace_symbols(void *const *buffer, int size) {
    (void)buffer;
    (void)size;
    return 0;
}

#ifdef __cplusplus
}
#endif

#endif  // OPEN3D_POISSON_SHIM_EXECINFO_H