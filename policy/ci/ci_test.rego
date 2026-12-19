package main

base_ci_data := {
	"nixos": ["mauville"],
	"darwin": ["verdanturf"],
	"system-manager": ["rustboro"],
}

valid_nix_config := "connect-timeout = 5\ndownload-buffer-size = 268435456\nfallback = true\n"

valid_step(uses) := {"uses": uses}

path_check_step := {"run": "git diff --name-only HEAD~1 HEAD"}

nix_install_step(cond) := {
	"if": cond,
	"uses": "DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa",
}

eval_cache_step := {
	"uses": "actions/cache@55cc8345863c7cc4c66a329aec7e433d2d1c52a9",
	"with": {"path": "~/.cache/nix/eval-cache-v*"},
}

cachix_step(continue_on_error) := {
	"uses": "cachix/cachix-action@982fc1dcbd6f7b2fc2fffb14df5755bd482f4a1d",
	"continue-on-error": continue_on_error,
}

base_plan_job := {
	"outputs": {
		"devshell": "true",
		"mauville": "true",
		"rustboro": "true",
		"verdanturf": "true",
	},
	"steps": [
		path_check_step,
		nix_install_step("steps.paths.outputs.eval == 'true'"),
		eval_cache_step,
		{"run": "python3 scripts/ci-plan.py all"},
	],
}

base_linux_job := {
	"runs-on": "ubuntu-latest",
	"needs": "plan",
	"if": "needs.plan.outputs.mauville == 'true'",
	"steps": [
		valid_step("actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1"),
		valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
		eval_cache_step,
		cachix_step(true),
		{"run": "nix build .#nixosConfigurations.mauville.config.system.build.toplevel .#systemConfigs.rustboro"},
	],
}

base_darwin_job := {
	"runs-on": "macos-latest",
	"needs": "plan",
	"if": "needs.plan.outputs.verdanturf == 'true'",
	"steps": [
		valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
		eval_cache_step,
		cachix_step(true),
		{"run": "nix build .#darwinConfigurations.verdanturf.config.system.build.toplevel"},
	],
}

base_workflows := [{
	"path": ".github/workflows/build-nix.yml",
	"contents": {
		"on": {"pull_request": null},
		"env": {"NIX_CONFIG": valid_nix_config},
		"jobs": {
			"plan": base_plan_job,
			"build-linux": base_linux_job,
			"build-darwin": base_darwin_job,
		},
	},
}]

test_valid_workflows_pass if {
	count(deny) == 0 with input as base_workflows with data.ci as base_ci_data
}

test_missing_host_target_denied if {
	msgs := deny with input as base_workflows with data.ci as object.union(base_ci_data, {"nixos": ["mauville", "petalburg"]})
	count(msgs) == 2
}

test_wrong_runner_for_darwin_denied if {
	bad := [{
		"path": ".github/workflows/build-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {
				"plan": base_plan_job,
				"build-linux": object.union(base_linux_job, {"steps": [
					valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
					eval_cache_step,
					cachix_step(true),
					{"run": "nix build .#nixosConfigurations.mauville.config.system.build.toplevel .#systemConfigs.rustboro .#darwinConfigurations.verdanturf.config.system.build.toplevel"},
				]}),
			},
		},
	}]
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/build-nix.yml: darwin build targets missing {\"verdanturf\"}, extra set()"}
}

test_cachix_without_continue_on_error_denied if {
	bad := [{
		"path": ".github/workflows/build-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {
				"plan": base_plan_job,
				"build-linux": object.union(base_linux_job, {"steps": [
					valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
					eval_cache_step,
					cachix_step(false),
					{"run": "nix build .#nixosConfigurations.mauville.config.system.build.toplevel .#systemConfigs.rustboro"},
				]}),
				"build-darwin": base_darwin_job,
			},
		},
	}]
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/build-nix.yml: job build-linux cachix-action step must set continue-on-error: true"}
}

test_unpinned_action_denied if {
	bad := [{
		"path": ".github/workflows/build-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {
				"plan": base_plan_job,
				"build-linux": object.union(base_linux_job, {"steps": [
					valid_step("actions/checkout@v4"),
					valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
					eval_cache_step,
					{"run": "nix build .#nixosConfigurations.mauville.config.system.build.toplevel .#systemConfigs.rustboro"},
				]}),
				"build-darwin": base_darwin_job,
			},
		},
	}]
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/build-nix.yml: job build-linux action actions/checkout@v4 must pin a 40-char commit SHA"}
}

test_pr_nix_without_path_gate_denied if {
	bad := array.concat(base_workflows, [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {"check-flake": {"steps": [
				valid_step("DeterminateSystems/nix-installer-action@3138316df39ed29be04236d7ffc686fa525866aa"),
				eval_cache_step,
			]}},
		},
	}])
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/check-nix.yml: job check-flake installs Nix on pull_request without a path gate"}
}

test_nix_job_without_eval_cache_denied if {
	bad := array.concat(base_workflows, [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {"check-flake": {"steps": [
				path_check_step,
				nix_install_step("steps.paths.outputs.run == 'true'"),
			]}},
		},
	}])
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {".github/workflows/check-nix.yml: job check-flake installs Nix and must cache ~/.cache/nix/eval-cache-v*"}
}

test_nix_workflow_without_nix_config_tuning_denied if {
	bad := array.concat(base_workflows, [{
		"path": ".github/workflows/check-nix.yml",
		"contents": {
			"on": {"pull_request": null},
			"env": {"NIX_CONFIG": "accept-flake-config = true\n"},
			"jobs": {"check-flake": {"steps": [
				path_check_step,
				nix_install_step("steps.paths.outputs.run == 'true'"),
				eval_cache_step,
			]}},
		},
	}])
	msgs := deny with input as bad with data.ci as base_ci_data
	msgs == {
		".github/workflows/check-nix.yml: workflow env.NIX_CONFIG must set connect-timeout",
		".github/workflows/check-nix.yml: workflow env.NIX_CONFIG must set download-buffer-size",
		".github/workflows/check-nix.yml: workflow env.NIX_CONFIG must set fallback",
	}
}

test_multiple_planner_workflows_denied if {
	bad := array.concat(base_workflows, [{
		"path": ".github/workflows/build-extra.yml",
		"contents": {
			"on": {"push": {}},
			"env": {"NIX_CONFIG": valid_nix_config},
			"jobs": {"plan": {"steps": [
				path_check_step,
				nix_install_step("steps.paths.outputs.eval == 'true'"),
				eval_cache_step,
				{"run": "python3 scripts/ci-plan.py nixos"},
			]}},
		},
	}])
	msgs := deny with input as bad with data.ci as base_ci_data
	count(msgs) == 1
}
