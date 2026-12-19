package main

workflow_platforms := {
	".github/workflows/build-nixos.yml": "nixos",
	".github/workflows/build-darwin.yml": "darwin",
	".github/workflows/build-system-manager.yml": "system-manager",
}

workflow_path(path) := trim_prefix(path, "./")

deny contains msg if {
	some path, platform in workflow_platforms
	not any_workflow_at(path)
	msg := sprintf("%s: missing workflow for %s hosts", [path, platform])
}

any_workflow_at(path) if {
	some item in input
	workflow_path(item.path) == path
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	platform := workflow_platforms[path]
	expected := {host | some host in data.ci[platform]}
	plan_outputs := {name | some name, _ in object.get(object.get(item.contents.jobs, "plan", {}), "outputs", {})}
	plan_outputs != expected
	msg := sprintf("%s: plan outputs missing %v, extra %v", [path, expected - plan_outputs, plan_outputs - expected])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	platform := workflow_platforms[path]
	expected_jobs := {sprintf("build-%s", [host]) | some host in data.ci[platform]}
	actual_jobs := {name |
		some name, _ in item.contents.jobs
		startswith(name, "build-")
	}
	actual_jobs != expected_jobs
	msg := sprintf("%s: build jobs missing %v, extra %v", [path, expected_jobs - actual_jobs, actual_jobs - expected_jobs])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	some job_name, job in object.get(item.contents, "jobs", {})
	some step in object.get(job, "steps", [])
	uses := object.get(step, "uses", "")
	startswith(uses, "cachix/cachix-action@")
	object.get(step, "continue-on-error", false) != true
	msg := sprintf("%s: job %s cachix-action step must set continue-on-error: true", [path, job_name])
}

deny contains msg if {
	some item in input
	path := workflow_path(item.path)
	some job_name, job in object.get(item.contents, "jobs", {})
	some step in object.get(job, "steps", [])
	uses := object.get(step, "uses", "")
	uses != ""
	not startswith(uses, "./")
	not regex.match(`^[^@]+@[0-9a-f]{40}$`, uses)
	msg := sprintf("%s: job %s action %s must pin a 40-char commit SHA", [path, job_name, uses])
}
