# 本地对齐 CI(.github/workflows/terraform-gcp.yml "Get Project Info")的配额项目设置:
# 在 deploys/projects/<NN-slug>/<env> 下自动带上 USER_PROJECT_OVERRIDE + GOOGLE_BILLING_PROJECT,
# 否则用户 ADC 调 firebase 等 API 会因缺 quota project 报 403。
# 已显式设置这两个变量时不覆盖;其他目录原样透传。
function terraform --wraps terraform --description 'terraform with CI-equivalent billing project'
    set -l m (string match -r 'deploys/projects/\d*-?([^/]+)/([^/]+)' -- $PWD)
    if test (count $m) -eq 3; and not set -q GOOGLE_BILLING_PROJECT
        USER_PROJECT_OVERRIDE=true GOOGLE_BILLING_PROJECT="lkty-$m[2]-s-$m[3]" command terraform $argv
    else
        command terraform $argv
    end
end
