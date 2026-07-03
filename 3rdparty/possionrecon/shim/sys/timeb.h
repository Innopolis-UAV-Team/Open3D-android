// Android NDK does not provide the legacy <sys/timeb.h> header.
// PoissonRecon includes it unconditionally but only uses it under
// #ifdef WIN32, so an empty shim is sufficient for non-Windows targets.
#ifndef OPEN3D_POISSON_SHIM_SYS_TIMEB_H
#define OPEN3D_POISSON_SHIM_SYS_TIMEB_H

#endif  // OPEN3D_POISSON_SHIM_SYS_TIMEB_H