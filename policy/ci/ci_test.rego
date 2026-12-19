package main

base_ci_data := {
	"nixos": ["mauville"],
	"darwin": ["verdanturf"],
	"system-manager": ["rustboro"],
}

valid_step(uses) := {"uses": uses}

cachix_step(continue_on_error) := {
	"uses": "cachix/cachix-action@982fc1dcbd6f7b2fc2fffb14df5755bd482f4a1d",
	"continue-on-error": continue_on_error,
}

base_workflows := [
	{
		"path": ".github/workflows/build-nixos.yml",
		"contents": {
			"jobs": {
				"plan": {"outputs": {"mauville": "true"}},
				"build-mauville": {"steps": [
					valid_step("actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"),
					cachix_step(true),
				]},
			},
		},
	},
	{
		"path": ".github/workflows/build-darwin.yml",
		"contents": {
			"jobs": {
				"plan": {"outputs": {"verdanturf": "true"}},
				"build-verdanturf": {"steps": [cachix_step(true)]},
			},
		},
	},
	{
		"path": ".github/workflows/build-system-manager.yml",
		"contents": {
			"jobs": {
				"plan": {"outputs": {"rustboro": "true"}},
				"build-rustboro": {"steps": [cachix_step(true)]},
			},
		},
	},
]

test_valid_workflows_pass if {
	count(deny) == 0 with input as base_workflows with data.ci as base_ci_data
}

test_missing_host_job_denied if {
	msgs := deny with input as base_workflows with data.ci as object.union(base_ci_data, {"nixos": ["mauville", "petalburg"]})
	count(msgs) == 2
}

test_cachix_without_continue_on_error_denied if {
	bad := [
		{
			"path": ".github/workflows/build-nixos.yml",
			"contents": {
				"jobs": {
					"plan": {"outputs": {"mauville": "true"}},
					"build-mauville": {"steps": [cachix_step(false)]},
				},
			},
		},
		base_workflows[1],
		base_workflows[2],
	]
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/build-nixos.yml: job build-mauville cachix-action step must set continue-on-error: true"}
}

test_unpinned_action_denied if {
	bad := [
		{
			"path": ".github/workflows/build-nixos.yml",
			"contents": {
				"jobs": {
					"plan": {"outputs": {"mauville": "true"}},
					"build-mauville": {"steps": [valid_step("actions/checkout@v4")]},
				},
			},
		},
		base_workflows[1],
		base_workflows[2],
	]
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/build-nixos.yml: job build-mauville action actions/checkout@v4 must pin a 40-char commit SHA"}
}
