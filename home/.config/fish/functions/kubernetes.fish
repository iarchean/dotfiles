function kctx
  set choice (kubectl config get-contexts -o name | fzf --height 50% --reverse --prompt "Select k8s context: ")
  if test -n "$choice"
    kubectl config use-context $choice
  end
end

function kdesc
  set choice (kubectl get pods -o name | sed "s/^pod\///" | fzf --height 50% --reverse --prompt "Select a pod: " --preview "kubectl get pod/\{} -o yaml | bat --color=always --style=grid --language=yaml --paging=never" --preview-window=right:50%)
  if test -n "$choice"
    kubectl describe pod $choice
  end
end

function kdpod
  set choice (kubectl get pods -o name | sed "s/^pod\///" | fzf --height 50% --reverse --prompt "Select a pod: " --preview "kubectl get pod/\{} -o yaml | bat --color=always --style=grid --language=yaml --paging=never" --preview-window=right:50%)
  if test -n "$choice"
    kubectl delete pod $choice
  end
end

function kedit
  set choice (kubectl get all -o name | fzf --height 50% --reverse --prompt "Select a resource: " --preview "kubectl get \{} -o yaml" --preview-window=right:50%)
  if test -n "$choice"
    kubectl edit $choice
  end
end

function kexec
  set choice (kubectl get pods -o name | sed "s/^pod\///" | fzf --height 50% --reverse --prompt "Select a pod: " --preview "kubectl get pod/\{} -o yaml | bat --color=always --style=grid --language=yaml --paging=never" --preview-window=right:50%)
  if test -n "$choice"
    kubectl exec -it pod/$choice -- /bin/sh
  end
end

function kkill
  set choice (kubectl get pods -o name | fzf --prompt "Select a pod: ")
  if test -n "$choice"
    kubectl delete pod $choice
  end
end

function klogs
  set choice (kubectl get pods -o name | sed "s/^pod\///" | fzf --height 50% --reverse --prompt "Select a pod: " --preview "kubectl get pod/{} -o yaml | bat --color=always --style=grid --language=yaml --paging=never" --preview-window=right:50%)
  if test -n "$choice"
    kubectl logs -f $choice
  end
end

function kns
    set choice (kubectl get namespaces -o jsonpath="{.items[*].metadata.name}" | tr " " "\n" | fzf --height 50% --reverse --prompt "Select namespace: " --preview 'kubectl get svc,deploy,pods,ds -n {}' --preview-window=right:50%)
    if test -n "$choice"
        kubectl config set-context --current --namespace=$choice
    end
end


function kpf
  set choice (kubectl get pods -o name | sed "s/^pod\///" | fzf --prompt "Select a pod: ")
  if test -n "$choice"
    set remote_port (kubectl get pod $choice --template="{{range .spec.containers}}{{range .ports}}{{.containerPort}} {{end}}{{end}}" | tr " " "\n" | fzf --prompt "Select remote port: ")
    if test -n "$remote_port"
      read -p "Enter local port: " local_port
      kubectl port-forward pod/$choice $local_port:$remote_port
    end
  end
end

function krollout
  set choice (kubectl get deployments -o name | sed "s/^deployment.apps\///" | fzf --height 50% --reverse --prompt "Select a deployment: " --preview 'kubectl get deployment.apps/{} -o yaml | bat --color=always --style=grid --language=yaml --paging=never' --preview-window=right:50%)
  if test -n "$choice"
    kubectl rollout restart deployment/$choice
  end
end


function ksvcip
  set choice (kubectl get svc -o name | sed "s/^service\///" | fzf --height 50% --reverse --prompt "Select a service: " --preview "kubectl get service/\{} -o yaml | bat --color=always --style=grid --language=yaml --paging=never" --preview-window=right:50%)
  if test -n "$choice"
    kubectl get svc $choice -o jsonpath="{.status.loadBalancer.ingress[0].ip}"
  end
end

function k9sc
    set -l choice (kubectl config get-contexts -o name | fzf --height 50% --reverse --prompt "Select k8s context: ")
    set -l skin ~/.config/k9s/skins/OneDark.yaml
    if test -n "$choice"
        if string match -q "*prod*" $choice

            # change color to red for production mode
            # (tmp file + write-back: portable across GNU/BSD sed and safe for symlinks)
            set -l tmp (mktemp)
            sed -e 's/fgColor: \*green/fgColor: *red/g' \
                -e 's/focusColor: \*green/focusColor: *red/g' \
                -e 's/logoColor: \*green/logoColor: *red/g' $skin >$tmp
            cat $tmp >$skin
            command rm -f $tmp

            echo "🔴 IN PRODUCTION MODE"

            # start a background process to restore the skin file to green
            fish -c "sleep 3; set -l t (mktemp); sed -e 's/fgColor: \\*red/fgColor: *green/g' -e 's/focusColor: \\*red/focusColor: *green/g' -e 's/logoColor: \\*red/logoColor: *green/g' $skin >\$t; cat \$t >$skin; command rm -f \$t" &

            # run k9s directly in the foreground
            k9s --context $choice
        else
            k9s --context $choice
        end
    else
        echo "No context selected."
    end
end

function sc
    # `sc <context> [sofka args]` skips the picker when the first arg is an exact context name
    set -l contexts (kubectl config get-contexts -o name)
    set -l choice
    if set -q argv[1]; and contains -- $argv[1] $contexts
        set choice $argv[1]
        set -e argv[1]
    else
        set choice (printf '%s\n' $contexts | fzf --height 50% --reverse --prompt "Select k8s context: ")
    end
    if test -z "$choice"
        echo "No context selected."
        return 1
    end

    if string match -q "*prod*" $choice
        # sofka reads per-context overrides from clusters/<cluster>/<context>/config.toml
        # (names sanitized to [A-Za-z0-9._-]); a red badge marks prod in the header and :ctx picker.
        set -l cluster (kubectl config view -o jsonpath="{.contexts[?(@.name==\"$choice\")].context.cluster}")
        set -l dir ~/.config/sofka/clusters/(string replace -ra '[^A-Za-z0-9._-]' - -- $cluster)/(string replace -ra '[^A-Za-z0-9._-]' - -- $choice)
        if not test -e $dir/config.toml
            mkdir -p $dir
            printf '# generated by sc (fish): mark production contexts (guardrails: conf.d/10-prod-guardrails.toml)\n[context_badge]\nlabel = "PROD"\ncolor = "red"\n' >$dir/config.toml
        end
        echo "🔴 IN PRODUCTION MODE"
    end

    sofka --context $choice $argv
end
complete -c sc -f -n __fish_is_first_arg -a '(kubectl config get-contexts -o name)'
