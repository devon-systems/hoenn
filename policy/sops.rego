package main

# Conftest --combine retains the relative path for SOPS rule selection.
rules := item.contents.creation_rules if {
	some item in input
	item.path == ".sops.yaml"
}

secret_files contains file if {
	some file in input
	not file.path in {".sops.yaml", "k8s/secrets/kustomization.yaml", "k8s/secrets/kustomization.yml"}
}

expected(path) := {r | some r in data.host_recipients} | {data.flux_recipient} if {
	startswith(path, "k8s/secrets/")
} else := {r | some r in data.host_recipients}

first_rule(path) := rules[min(indices)] if {
	indices := {i | some i, rule in rules; regex.match(object.get(rule, "path_regex", ""), path)}
	count(indices) > 0
}

deny contains msg if {
	some file in secret_files
	actual := {r |
		groups := first_rule(file.path).key_groups
		count(groups) == 1
		some r in groups[0].age
	}
	wanted := expected(file.path)
	actual != wanted
	msg := sprintf("%s: creation rule missing %v, extra %v", [file.path, wanted - actual, actual - wanted])
}

deny contains msg if {
	some file in secret_files
	actual := {key.recipient | some key in file.contents.sops.age}
	wanted := expected(file.path)
	actual != wanted
	msg := sprintf("%s: encrypted file missing %v, extra %v", [file.path, wanted - actual, actual - wanted])
}
