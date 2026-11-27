# INLA's programs (inla.mkl.run, fmesher.run, ...) are installed with the
# package at build time, as root, with mode rwxr--r--. Jobs run as www-data,
# which may read them but not run them, so INLA fails ("Fail to get good
# enough initial values"; "... .manifold does not exist"). The fix: copy the
# program folder once to a fixed place under /tmp (which survives between calls
# in the same container), make it executable, and point INLA at the copy.
# Options set with inla.setOption() last only for the current request, so this
# runs on every request that uses INLA; after the first it only checks paths.

.vp_inla_dir <- "/tmp/voipexa_inla_bin"

.vp_uses_inla <- function(args) {
  "inla" %in% tolower(as.character(unlist(args$method)))
}

.vp_inla_ready <- function(dest = .vp_inla_dir) {
  if (!requireNamespace("INLA", quietly = TRUE)) return(invisible(FALSE))
  inla_call <- INLA::inla.getOption("inla.call")
  fmesher_call <- INLA::inla.getOption("fmesher.call")
  if (file.access(inla_call, 1) == 0 && file.access(fmesher_call, 1) == 0) {
    return(invisible(TRUE))
  }
  src <- dirname(inla_call)
  target <- file.path(dest, basename(src))
  if (!file.exists(file.path(target, basename(inla_call)))) {
    # Copy into a private folder first and rename it into place, so that two
    # first requests at once cannot leave a half-copied folder behind.
    tmp <- tempfile("inla_bin_", tmpdir = dirname(dest))
    dir.create(tmp, recursive = TRUE)
    if (!file.copy(src, tmp, recursive = TRUE)) {
      unlink(tmp, recursive = TRUE)
      stop("Could not copy INLA's programs to ", dirname(dest), ".", call. = FALSE)
    }
    Sys.chmod(list.files(tmp, recursive = TRUE, full.names = TRUE, include.dirs = TRUE),
              mode = "0755", use_umask = FALSE)
    if (!file.rename(tmp, dest)) unlink(tmp, recursive = TRUE)
  }
  INLA::inla.setOption(inla.call = file.path(target, basename(inla_call)),
                       fmesher.call = file.path(target, basename(fmesher_call)))
  invisible(TRUE)
}
