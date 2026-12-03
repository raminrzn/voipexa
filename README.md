# voipexa

The [voi](https://chjackson.github.io/voi/) package (value of information,
Jackson et al.) as a UBC ModelsCloud service. Users call it through the
[voiremote](https://github.com/raminrzn/voiremote) client, so methods that
need INLA or JAGS can run without installing them locally.

## What it runs

`evpi`, `evppi`, `evppivar`, `evsi`, `evsivar`, `enbs`, `enbs_opt` and
`pop_voi`, with voi's own arguments.

Only data is accepted. voi's functions that take R functions from the user
are not offered:

- `evppi_mc`;
- `evsi` and `evsivar` with a custom `datagen_fn`, `likelihood`,
  `analysis_fn`, `model_fn` or `par_fn`.

Running user code on ModelsCloud has not been agreed.

## Protocol

Input: `fn` (the voi function), `args_json` (the arguments, encoded by
`.vr_encode()` and written as JSON text) and an optional `seed`.

- **Arguments:** numbers travel as their raw bytes in base64, with all
  attributes, so matrices and data frames arrive bit for bit.
- **Output:** `ok` and `error`, the result as JSON when it is a data frame,
  and `rds`, the complete R object serialized and base64-encoded.
- **Diagnostics:** `warnings`, `messages`, `seconds` and `versions`.

`fn = "info"` reports the voi version and whether INLA, splancs and rjags are
installed.

## Status

Published on ModelsCloud as `/resplab/voipexa` (2026-11-07). Every function
and method that needs neither INLA nor JAGS was checked live against voi run
locally (see the voiremote README).

**INLA** (`method = "inla"`, from 2026-11-27): the service uses INLA
**23.04.24**, installed at build time through the `Remotes:` field. Later INLA
releases need fmesher, which needs sf, which needs the GDAL, GEOS and PROJ
system libraries that the server lacks. 23.04.24 needs only sp, foreach and
Matrix, and has every INLA function voi calls (`inla.mesh.2d`,
`inla.nonconvex.hull`, `inla.spde2.matern`, `inla.spde.make.A`, `inla.stack`,
`inla`). On voi's chemotherapy example, EVPPI for the two side-effect
parameters is 334.03 by INLA against 333.45 by GAM. If the server ever gets
those libraries, the pin can be dropped. The build installs INLA's programs as
root with mode `rwxr--r--`, and jobs run as `www-data`, so the service copies
them once per container to `/tmp/voipexa_inla_bin`, makes them executable and
points INLA at the copy (`R/inla.R`). INLA runs with one thread
(`num.threads = "1:1"`): jobs share a limit of 500 processes and threads
across all services on the server. If an INLA request fails, the error ends
with a short diagnostic: whether the server could start a test command, the
process limit, and the thread setting.

Not yet available, pending installation on the server:

- `evsi(method = "mm")`, which needs JAGS and rjags.

Requests are limited to about 1 MB. Synchronous calls stop at 60 seconds;
asynchronous calls return their result through the callback URL.

## Licence

GPL-3, as voi.
