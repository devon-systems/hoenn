package main

builtin_namespaces := {
	"default",
	"kube-system",
	"kube-public",
	"kube-node-lease",
	"flux-system",
}

disallowed_kustomization_transforms := {
	"postBuild",
	"patches",
	"images",
	"targetNamespace",
	"namePrefix",
	"nameSuffix",
	"components",
	"kubeConfig",
}

security_exception_prefix := "security.aly.codes/exception-"

security_rules := {
	"api-token",
	"service-links",
	"seccomp",
	"privilege-escalation",
	"net-raw",
	"host-network",
	"host-pid",
	"host-ipc",
	"host-port",
	"privileged",
	"host-path",
	"added-capabilities",
}

has_key(obj, key) if {
	_ := obj[key]
}

non_null_obj(obj, key) := val if {
	val := obj[key]
	is_object(val)
} else := {}

non_null_list(obj, key) := val if {
	val := obj[key]
	is_array(val)
} else := []

target_owner(path) := trim_suffix(parts[count(parts) - 1], ".yaml") if {
	parts := split(path, "/")
}

is_sops(doc) if {
	has_key(doc, "sops")
}

api_group(api_version) := split(api_version, "/")[0] if {
	contains(api_version, "/")
} else := ""

resource_name(doc) := sprintf("%s/%s/%s", [doc.kind, ns, doc.metadata.name]) if {
	ns := doc.metadata.namespace
	ns != ""
} else := sprintf("%s/%s", [doc.kind, doc.metadata.name])

resource_identity(doc) := [
	api_group(doc.apiVersion),
	doc.kind,
	object.get(doc.metadata, "namespace", ""),
	doc.metadata.name,
]

is_flux_kustomization(doc) if {
	startswith(object.get(doc, "apiVersion", ""), "kustomize.toolkit.fluxcd.io/")
	doc.kind == "Kustomization"
}

pod_template(doc) := doc if {
	doc.kind == "Pod"
}

pod_template(doc) := doc.spec.template if {
	doc.kind in {"Deployment", "StatefulSet", "DaemonSet", "Job", "ReplicaSet"}
}

pod_template(doc) := doc.spec.jobTemplate.spec.template if {
	doc.kind == "CronJob"
}

pod_containers(spec) := array.concat(
	non_null_list(spec, "containers"),
	non_null_list(spec, "initContainers"),
)

effective_seccomp(spec, container_sc) := non_null_obj(container_sc, "seccompProfile") if {
	has_key(container_sc, "seccompProfile")
} else := non_null_obj(non_null_obj(spec, "securityContext"), "seccompProfile")

has_security_deviation(spec, "api-token") if {
	object.get(spec, "automountServiceAccountToken", null) != false
}

has_security_deviation(spec, "service-links") if {
	object.get(spec, "enableServiceLinks", null) != false
}

has_security_deviation(spec, "host-network") if {
	object.get(spec, "hostNetwork", false) == true
}

has_security_deviation(spec, "host-pid") if {
	object.get(spec, "hostPID", false) == true
}

has_security_deviation(spec, "host-ipc") if {
	object.get(spec, "hostIPC", false) == true
}

has_security_deviation(spec, "host-path") if {
	some volume in non_null_list(spec, "volumes")
	has_key(volume, "hostPath")
}

has_security_deviation(spec, "seccomp") if {
	some container in pod_containers(spec)
	container_sc := non_null_obj(container, "securityContext")
	seccomp := effective_seccomp(spec, container_sc)
	object.get(seccomp, "type", "") != "RuntimeDefault"
}

has_security_deviation(spec, "privilege-escalation") if {
	some container in pod_containers(spec)
	container_sc := non_null_obj(container, "securityContext")
	object.get(container_sc, "allowPrivilegeEscalation", null) != false
}

has_security_deviation(spec, "net-raw") if {
	some container in pod_containers(spec)
	caps := non_null_obj(non_null_obj(container, "securityContext"), "capabilities")
	"NET_RAW" in non_null_list(caps, "add")
}

has_security_deviation(spec, "net-raw") if {
	some container in pod_containers(spec)
	caps := non_null_obj(non_null_obj(container, "securityContext"), "capabilities")
	drops := {cap | some cap in non_null_list(caps, "drop")}
	count(drops & {"NET_RAW", "ALL"}) == 0
}

has_security_deviation(spec, "added-capabilities") if {
	some container in pod_containers(spec)
	caps := non_null_obj(non_null_obj(container, "securityContext"), "capabilities")
	count(non_null_list(caps, "add")) > 0
}

has_security_deviation(spec, "privileged") if {
	some container in pod_containers(spec)
	container_sc := non_null_obj(container, "securityContext")
	object.get(container_sc, "privileged", false) == true
}

has_security_deviation(spec, "host-port") if {
	some container in pod_containers(spec)
	some port in non_null_list(container, "ports")
	host_port := object.get(port, "hostPort", 0)
	host_port != 0
	host_port != null
}

security_deviations(spec) := {rule |
	some rule in security_rules
	has_security_deviation(spec, rule)
}

security_exceptions(template) := {rule: reason |
	annotations := non_null_obj(non_null_obj(template, "metadata"), "annotations")
	some key, reason in annotations
	startswith(key, security_exception_prefix)
	rule := trim_prefix(key, security_exception_prefix)
}

valid_exception(rule, reason) if {
	rule in security_rules
	is_string(reason)
	trim_space(reason) != ""
}

valid_flux_source(metadata, source) if {
	object.get(metadata, "namespace", "") == "flux-system"
	object.get(source, "kind", "") == "GitRepository"
	object.get(source, "name", "") == "flux-system"
	object.get(source, "namespace", "flux-system") == "flux-system"
}

valid_local_chart_source(metadata, source) if {
	object.get(source, "name", "") == "flux-system"
	object.get(source, "namespace", object.get(metadata, "namespace", "")) == "flux-system"
}

valid_tailscale_resources(values) if {
	not has_key(values, "resources")
	resources := non_null_obj(non_null_obj(values, "operatorConfig"), "resources")
	count(resources) > 0
}

# Pod security defaults and setting-specific exception annotations.
deny contains msg if {
	some item in input
	owner := target_owner(item.path)
	owner != "flux-system"
	doc := item.contents
	not is_sops(doc)
	template := pod_template(doc)
	some rule, reason in security_exceptions(template)
	not valid_exception(rule, reason)
	msg := sprintf("%s: %s: invalid exception %s", [owner, resource_name(doc), rule])
}

deny contains msg if {
	some item in input
	owner := target_owner(item.path)
	owner != "flux-system"
	doc := item.contents
	not is_sops(doc)
	template := pod_template(doc)
	deviations := security_deviations(template.spec)
	exception_rules := {rule | some rule, _ in security_exceptions(template)}
	unused := exception_rules - deviations
	count(unused) > 0
	msg := sprintf("%s: %s: unused exceptions %s", [owner, resource_name(doc), concat(", ", sort(unused))])
}

deny contains msg if {
	some item in input
	owner := target_owner(item.path)
	owner != "flux-system"
	doc := item.contents
	not is_sops(doc)
	template := pod_template(doc)
	deviations := security_deviations(template.spec)
	exception_rules := {rule | some rule, _ in security_exceptions(template)}
	missing := deviations - exception_rules
	count(missing) > 0
	msg := sprintf("%s: %s: unexplained security exceptions %s", [owner, resource_name(doc), concat(", ", sort(missing))])
}

# Flux Kustomization constraints.
deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	is_flux_kustomization(doc)
	source := non_null_obj(doc.spec, "sourceRef")
	not valid_flux_source(doc.metadata, source)
	msg := sprintf("%s: only the local flux-system GitRepository is supported", [doc.metadata.name])
}

deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	is_flux_kustomization(doc)
	some field in disallowed_kustomization_transforms
	has_key(doc.spec, field)
	msg := sprintf("%s: Flux-level rendering transformation %s is not supported", [doc.metadata.name, field])
}

# HelmRelease constraints.
deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	doc.kind == "HelmRelease"
	source := non_null_obj(non_null_obj(non_null_obj(doc.spec, "chart"), "spec"), "sourceRef")
	object.get(source, "kind", "") == "GitRepository"
	not valid_local_chart_source(doc.metadata, source)
	msg := sprintf("%s: %s: local chart must use the flux-system GitRepository", [target_owner(item.path), resource_name(doc)])
}

deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	doc.kind == "HelmRelease"
	source := non_null_obj(non_null_obj(non_null_obj(doc.spec, "chart"), "spec"), "sourceRef")
	object.get(source, "kind", "") == "GitRepository"
	count(non_null_list(doc.spec, "valuesFrom")) > 0
	msg := sprintf("%s: %s: local Helm valuesFrom rendering is unsupported", [target_owner(item.path), resource_name(doc)])
}

deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	doc.kind == "HelmRelease"
	chart := non_null_obj(non_null_obj(doc.spec, "chart"), "spec")
	object.get(non_null_obj(chart, "sourceRef"), "kind", "") == "HelmRepository"
	object.get(chart, "chart", "") == "tailscale-operator"
	values := non_null_obj(doc.spec, "values")
	not valid_tailscale_resources(values)
	msg := sprintf("%s: set resources under values.operatorConfig.resources", [resource_name(doc)])
}

deny contains msg if {
	some item in input
	owner := target_owner(item.path)
	owner != "flux-system"
	doc := item.contents
	not is_sops(doc)
	template := pod_template(doc)
	some container in pod_containers(template.spec)
	image := object.get(container, "image", "")
	not regex.match(`@sha256:[0-9a-f]{64}$`, image)
	msg := sprintf("%s: %s container %s image %q must pin a sha256 digest", [owner, resource_name(doc), container.name, image])
}

deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	doc.kind == "HelmRelease"
	image := non_null_obj(non_null_obj(doc.spec, "values"), "image")
	has_key(image, "digest")
	tag := object.get(image, "tag", "")
	contains(tag, "@sha256:")
	msg := sprintf("%s: keep @sha256: digest out of values.image.tag when values.image.digest is set", [resource_name(doc)])
}

deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	doc.kind == "HelmRelease"
	image := non_null_obj(non_null_obj(doc.spec, "values"), "image")
	has_key(image, "digest")
	digest := object.get(image, "digest", "")
	not regex.match(`^sha256:[0-9a-f]{64}$`, digest)
	msg := sprintf("%s: values.image.digest %q must match sha256:<64 hex chars>", [resource_name(doc), digest])
}

# Ownership and Secret hygiene.
deny contains msg if {
	some item in input
	doc := item.contents
	not is_sops(doc)
	doc.kind == "Secret"
	msg := sprintf("%s: unencrypted %s", [target_owner(item.path), resource_name(doc)])
}

deny contains msg if {
	some item in input
	owner := target_owner(item.path)
	doc := item.contents
	not is_sops(doc)
	doc.kind == "Namespace"
	not doc.metadata.name in builtin_namespaces
	owner != "namespaces"
	msg := sprintf("%s: must belong to the namespaces target", [resource_name(doc)])
}

visible_indices[id] contains idx if {
	some idx, item in input
	doc := item.contents
	not is_sops(doc)
	id := resource_identity(doc)
}

deny contains msg if {
	some _, indices in visible_indices
	count(indices) > 1
	sorted_indices := sort(indices)
	owners := [target_owner(input[i].path) | some i in sorted_indices]
	msg := sprintf("%s: duplicate owners %s", [resource_name(input[sorted_indices[0]].contents), concat(", ", owners)])
}
