# Terrarium charts

`dashboard/`, `read-observer/`, and `terrarium/` are copied from
[`alyraffauf/terrarium`](https://github.com/alyraffauf/terrarium). The upstream
MIT license is in `LICENSE.terrarium`.

Hoenn's Kubernetes validator renders local charts from the `flux-system`
GitRepository. Keep these copies aligned with the image tags in
`k8s/*/release.yaml` when upgrading. Workload settings belong in the
HelmRelease values.

`terrarium/` comes from commit `5217648de1b545d1505a7e753621f9d01a1e15bb`. Its
image is pinned in `k8s/terrarium-daemon/release.yaml`.
