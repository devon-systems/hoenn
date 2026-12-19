package main

base_data := {
	"host_recipients": ["age1host"],
	"flux_recipient": "age1flux",
	"active_hosts": ["mauville"],
	"key_files": ["aly_mauville.pub", "root_mauville.pub", "flux_k8s.pub"],
	"secret_files": ["secrets/app.yaml", "k8s/secrets/kustomization.yaml"],
}

base_input := [
	{
		"path": ".sops.yaml",
		"contents": {
			"creation_rules": [
				{
					"path_regex": "^secrets/.*\\.ya?ml$",
					"key_groups": [{"age": ["age1host"]}],
				},
				{
					"path_regex": "^k8s/secrets/.*\\.ya?ml$",
					"key_groups": [{"age": ["age1host", "age1flux"]}],
				},
			],
		},
	},
	{
		"path": "secrets/app.yaml",
		"contents": {"sops": {"age": [{"recipient": "age1host"}]}},
	},
]

test_valid_sops_setup_passes if {
	count(deny) == 0 with input as base_input with data.sops as base_data
}

test_retired_or_stray_key_file_denied if {
	bad_data := object.union(base_data, {
		"key_files": ["aly_mauville.pub", "aly_goldenrod.pub", "id_ed25519"],
	})
	msgs := deny with input as base_input with data.sops as bad_data
	"keys/aly_goldenrod.pub: unexpected or retired key file" in msgs
	"keys/id_ed25519: unexpected or retired key file" in msgs
}

test_non_yaml_secret_file_denied if {
	bad_data := object.union(base_data, {
		"secret_files": ["secrets/app.yaml", "secrets/token.txt"],
	})
	msgs := deny with input as base_input with data.sops as bad_data
	msgs == {"secrets/token.txt: non-YAML file in secrets directory is not checked by SOPS policy"}
}

test_missing_recipient_denied if {
	bad_input := [
		base_input[0],
		{
			"path": "k8s/secrets/app.sops.yaml",
			"contents": {"sops": {"age": [{"recipient": "age1host"}]}},
		},
	]
	msgs := deny with input as bad_input with data.sops as base_data
	count(msgs) == 1
}
