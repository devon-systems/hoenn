package main

deny contains msg if {
	some file in input
	release := file.contents
	release.kind == "HelmRelease"
	chart := release.spec.chart.spec
	ref := chart.sourceRef
	ref.kind == "HelmRepository"
	namespace := object.get(ref, "namespace", release.metadata.namespace)
	some source in input
	repo := source.contents
	repo.kind == ref.kind
	repo.metadata.name == ref.name
	repo.metadata.namespace == namespace
	object.get(repo.spec, "type", "default") != "oci"
	annotations := object.get(repo.metadata, "annotations", {})
	object.get(annotations, "reconcile.fluxcd.io/requestedAt", "") != chart.version
	msg := sprintf("%s/%s: %s must refresh when the chart version changes to %s", [namespace, ref.name, release.metadata.name, chart.version])
}
