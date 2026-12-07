# Match CI's quota project (.github/workflows/terraform-gcp.yml, "Get Project Info"): under
# deploys/projects/<NN-slug>/<env>, set USER_PROJECT_OVERRIDE + GOOGLE_BILLING_PROJECT, otherwise
# user ADC calls to firebase and similar APIs fail with 403 (no quota project).
# Variables already set are left alone; other directories pass straight through.
function terraform --wraps terraform --description 'terraform with CI-equivalent billing project'
    set -l m (string match -r 'deploys/projects/\d*-?([^/]+)/([^/]+)' -- $PWD)
    if test (count $m) -eq 3; and not set -q GOOGLE_BILLING_PROJECT
        USER_PROJECT_OVERRIDE=true GOOGLE_BILLING_PROJECT="lkty-$m[2]-s-$m[3]" command terraform $argv
    else
        command terraform $argv
    end
end
