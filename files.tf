locals {
  files = merge(flatten([
    for branch_name, branch_config in var.repo_config.branches : {
      for file in branch_config.files : "${branch_name}_${file.file}" => merge(file, {
        branch = branch_name
      })
    }
  ])...)
}

resource "github_repository_file" "file" {
  for_each = { for key, file in local.files : key => file if file.update }

  repository          = github_repository.this.name
  branch              = each.value.branch
  file                = each.value.file
  content             = each.value.content
  commit_message      = "Managed by Terraform (github_repo: file ${each.value.file})"
  overwrite_on_create = true

  depends_on = [github_branch_protection.this]

  lifecycle {
    create_before_destroy = true
  }
}

# ignore_changes must be a fixed list, so files with `update = false` need a resource of their own
resource "github_repository_file" "created" {
  for_each = { for key, file in local.files : key => file if !file.update }

  repository          = github_repository.this.name
  branch              = each.value.branch
  file                = each.value.file
  content             = each.value.content
  commit_message      = "Created by Terraform (github_repo: file ${each.value.file})"
  overwrite_on_create = true

  depends_on = [github_branch_protection.this]

  lifecycle {
    create_before_destroy = true
    ignore_changes        = [content, commit_message] # The message differs for files that used to be updated
  }
}
