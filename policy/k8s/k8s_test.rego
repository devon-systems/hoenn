package main

hardened_deployment := {
	"apiVersion": "apps/v1",
	"kind": "Deployment",
	"metadata": {"name": "app", "namespace": "app"},
	"spec": {
		"template": {
			"metadata": {"labels": {"app": "app"}},
			"spec": {
				"automountServiceAccountToken": false,
				"enableServiceLinks": false,
				"securityContext": {"seccompProfile": {"type": "RuntimeDefault"}},
				"containers": [{
					"name": "app",
					"image": "ghcr.io/example/app:v1.0.0@sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
					"securityContext": {
						"allowPrivilegeEscalation": false,
						"capabilities": {"drop": ["ALL"]},
					},
				}],
			},
		},
	},
}

test_hardened_deployment_passes if {
	count(deny) == 0 with input as [{"path": "app.yaml", "contents": hardened_deployment}]
}

test_flux_system_deployments_skip_pod_security if {
	unhardened := {
		"apiVersion": "apps/v1",
		"kind": "Deployment",
		"metadata": {"name": "source-controller", "namespace": "flux-system"},
		"spec": {"template": {"spec": {"containers": [{"name": "manager"}]}}},
	}
	count(deny) == 0 with input as [{"path": "flux-system.yaml", "contents": unhardened}]
}

test_missing_security_exception_denied if {
	doc := object.union(hardened_deployment, {
		"spec": {
			"template": {
				"metadata": {"labels": {"app": "app"}},
				"spec": object.union(hardened_deployment.spec.template.spec, {"hostNetwork": true}),
			},
		},
	})
	msgs := deny with input as [{"path": "app.yaml", "contents": doc}]
	msgs == {"app: Deployment/app/app: unexplained security exceptions host-network"}
}

test_explained_security_exception_passes if {
	doc := object.union(hardened_deployment, {
		"spec": {
			"template": {
				"metadata": {
					"labels": {"app": "app"},
					"annotations": {"security.aly.codes/exception-host-network": "Needs LAN mDNS discovery."},
				},
				"spec": object.union(hardened_deployment.spec.template.spec, {"hostNetwork": true}),
			},
		},
	})
	count(deny) == 0 with input as [{"path": "app.yaml", "contents": doc}]
}

test_unused_security_exception_denied if {
	doc := object.union(hardened_deployment, {
		"spec": {
			"template": {
				"metadata": {
					"labels": {"app": "app"},
					"annotations": {"security.aly.codes/exception-host-network": "Stale exception."},
				},
				"spec": hardened_deployment.spec.template.spec,
			},
		},
	})
	msgs := deny with input as [{"path": "app.yaml", "contents": doc}]
	msgs == {"app: Deployment/app/app: unused exceptions host-network"}
}

test_unknown_or_blank_security_exception_denied if {
	doc := object.union(hardened_deployment, {
		"spec": {
			"template": {
				"metadata": {
					"labels": {"app": "app"},
					"annotations": {
						"security.aly.codes/exception-host-network": "   ",
						"security.aly.codes/exception-bogus": "Not a rule",
					},
				},
				"spec": object.union(hardened_deployment.spec.template.spec, {"hostNetwork": true}),
			},
		},
	})
	msgs := deny with input as [{"path": "app.yaml", "contents": doc}]
	"app: Deployment/app/app: invalid exception host-network" in msgs
	"app: Deployment/app/app: invalid exception bogus" in msgs
}

test_unencrypted_secret_denied_and_sops_allowed if {
	plain := {
		"apiVersion": "v1",
		"kind": "Secret",
		"metadata": {"name": "creds", "namespace": "app"},
	}
	encrypted := object.union(plain, {"sops": {"version": "3.10.2"}})

	msgs := deny with input as [{"path": "secrets.yaml", "contents": plain}]
	msgs == {"secrets: unencrypted Secret/app/creds"}
	count(deny) == 0 with input as [{"path": "secrets.yaml", "contents": encrypted}]
}

test_namespace_must_live_in_namespaces_target if {
	ns := {
		"apiVersion": "v1",
		"kind": "Namespace",
		"metadata": {"name": "app"},
	}
	msgs := deny with input as [{"path": "app.yaml", "contents": ns}]
	msgs == {"Namespace/app: must belong to the namespaces target"}
	count(deny) == 0 with input as [{"path": "namespaces.yaml", "contents": ns}]
}

test_duplicate_visible_resource_denied if {
	svc := {
		"apiVersion": "v1",
		"kind": "Service",
		"metadata": {"name": "web", "namespace": "app"},
	}
	msgs := deny with input as [
		{"path": "alpha.yaml", "contents": svc},
		{"path": "beta.yaml", "contents": svc},
	]
	msgs == {"Service/app/web: duplicate owners alpha, beta"}
}

test_flux_kustomization_constraints if {
	bad_transform := {
		"apiVersion": "kustomize.toolkit.fluxcd.io/v1",
		"kind": "Kustomization",
		"metadata": {"name": "app", "namespace": "flux-system"},
		"spec": {
			"sourceRef": {"kind": "GitRepository", "name": "flux-system"},
			"postBuild": {"substitute": {}},
		},
	}
	bad_source := {
		"apiVersion": "kustomize.toolkit.fluxcd.io/v1",
		"kind": "Kustomization",
		"metadata": {"name": "other", "namespace": "flux-system"},
		"spec": {
			"sourceRef": {"kind": "GitRepository", "name": "external"},
		},
	}
	msgs := deny with input as [
		{"path": "flux-system.yaml", "contents": bad_transform},
		{"path": "flux-system.yaml", "contents": bad_source},
	]
	"app: Flux-level rendering transformation postBuild is not supported" in msgs
	"other: only the local flux-system GitRepository is supported" in msgs
}

test_helm_release_constraints if {
	local_values_from := {
		"apiVersion": "helm.toolkit.fluxcd.io/v2",
		"kind": "HelmRelease",
		"metadata": {"name": "local", "namespace": "flux-system"},
		"spec": {
			"chart": {"spec": {
				"chart": "./k8s/charts/dashboard",
				"sourceRef": {"kind": "GitRepository", "name": "flux-system"},
			}},
			"valuesFrom": [{"kind": "Secret", "name": "vals"}],
		},
	}
	bad_tailscale := {
		"apiVersion": "helm.toolkit.fluxcd.io/v2",
		"kind": "HelmRelease",
		"metadata": {"name": "tailscale-operator", "namespace": "flux-system"},
		"spec": {
			"chart": {"spec": {
				"chart": "tailscale-operator",
				"sourceRef": {"kind": "HelmRepository", "name": "tailscale"},
			}},
			"values": {"resources": {"limits": {"memory": "128Mi"}}},
		},
	}
	msgs := deny with input as [
		{"path": "app.yaml", "contents": local_values_from},
		{"path": "tailscale.yaml", "contents": bad_tailscale},
	]
	"app: HelmRelease/flux-system/local: local Helm valuesFrom rendering is unsupported" in msgs
	"HelmRelease/flux-system/tailscale-operator: set resources under values.operatorConfig.resources" in msgs
}

test_unpinned_container_image_denied if {
	doc := object.union(hardened_deployment, {
		"spec": {
			"template": {
				"metadata": {"labels": {"app": "app"}},
				"spec": object.union(hardened_deployment.spec.template.spec, {
					"containers": [{
						"name": "app",
						"image": "ghcr.io/example/app:latest",
						"securityContext": {
							"allowPrivilegeEscalation": false,
							"capabilities": {"drop": ["ALL"]},
						},
					}],
				}),
			},
		},
	})
	msgs := deny with input as [{"path": "app.yaml", "contents": doc}]
	msgs == {"app: Deployment/app/app container app image \"ghcr.io/example/app:latest\" must pin a sha256 digest"}
}

test_helm_image_tag_digest_split_enforced if {
	bad_alloy := {
		"apiVersion": "helm.toolkit.fluxcd.io/v2",
		"kind": "HelmRelease",
		"metadata": {"name": "alloy", "namespace": "flux-system"},
		"spec": {
			"chart": {"spec": {
				"chart": "alloy",
				"sourceRef": {"kind": "HelmRepository", "name": "grafana"},
			}},
			"values": {
				"image": {
					"tag": "v1.23.0@sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef",
					"digest": "not-a-digest",
				},
			},
		},
	}
	msgs := deny with input as [{"path": "alloy.yaml", "contents": bad_alloy}]
	"HelmRelease/flux-system/alloy: keep @sha256: digest out of values.image.tag when values.image.digest is set" in msgs
	"HelmRelease/flux-system/alloy: values.image.digest \"not-a-digest\" must match sha256:<64 hex chars>" in msgs
}
