# Hosting and cost

Hosting is explored per project. No provider is the default. The budget is very limited, so cost is decided case by case.

## Rules

- **Any paid resource is approved at the plan gate** and recorded as a decision record stating the expected monthly cost.
- **Every project is removable in one step.** All cloud resources are defined in Terraform, so one destroy command removes everything.
- **Every resource is tagged with the project name,** so the bill shows cost per project.
- **Every project has a billing alert,** set on day one. The alert triggers a review.
- **A data export runs before any teardown.**
- Agents never create paid resources and never run Terraform against a real account. They write the configuration and the command. A human runs it.

## Review when the alert fires

1. Is the project still worth its cost?
2. Can it move to a cheaper option?
3. If not, retire it: export the data, tear down, archive the repo.

## Agent spend

Token use is a cost too. The retry limit in `workflow/guardrails.md` caps the main source of waste.
