#!/usr/bin/env zsh
#compdef aap-demo aap-demo.sh
# Zsh completion for aap-demo

_aap_demo() {
  local -a commands options

  options=(
    '--infra=[Infrastructure type (minc, vm, lab)]:infra type:(minc vm lab)'
    '--kubeconfig=[Path to kubeconfig file]:kubeconfig file:_files'
    '--context=[kubectl context to use]:context:->contexts'
    '--ansible[Use Ansible playbook]'
    '--apply[Apply maintenance cleanup or uninstall]'
    '--full-demo[Compatibility alias for the complete AAP local demo environment]'
    '--satellite[Build only the local Satellite lab with create]'
    '--lightspeed[Add local-model Ansible Lightspeed with create]'
    '--lightwell[Add the Lightwell profile with create]'
    '--gitea[Start the retained local Gitea VM]'
    '--grafana[Start the retained local Grafana VM]'
    '--sno[Use Single Node OpenShift with create]'
    '--microshift[Use MicroShift with create]'
    '--show-secrets[Reveal credentials for interactive status]'
    '--json[Print machine-readable JSON for commands that support it]'
    '--no-open[Do not open a browser automatically]'
    '--redact[Redact sensitive values in supported output]'
    '--output=[Write output to a file]:output file:_files'
    '--backend=[Fleet backend]:backend:(qemu kube-native all)'
  )

  commands=(
    # All infrastructure types
    'deploy:Deploy AAP (operator + CR)'
    'deploy-all:Deploy AAP (alias for deploy)'
    'status:Show cluster and AAP status'
    'readiness:Summarize safe demo prerequisites and next actions'
    'system-info:Export redacted environment inventory'
    'dashboard:Start the local dashboard'
    'console:Show or open the OpenShift console'
    'ssh:Open an SSH session to the local cluster node'
    'storage:Show or safely increase local CRC storage settings'
    'start:Resume demo or restore the latest service-managed backup'
    'restart:Save state and restart the demo'
    'service:Manage shutdown backups and boot restore'
    'clean:Remove AAP deployment (keeps cluster)'
    'maintenance:Clean safe VM data or fully uninstall aap-demo'
    'credentials:Manage encrypted credentials and token keepalive'
    'watch:Watch AAP deployment status'
    'idle:Scale AAP down or up'
    'wire:Re-run safe addon integration wiring'
    'preflight:Run read-only environment checks'
    'diagnose:Inspect environment health'
    'check-integrations:Inspect enabled connections without launching jobs'
    'reports:Create or locally capture project reports'
    'support-bundle:Create a private redacted local support bundle'
    'steward:Track sanitized read-only findings'
    'cloud:Plan a private cloud environment'
    'environment:Review a declarative local environment blueprint'
    'patch-lab:Plan an opt-in patching lab'
    'must-gather:Collect AAP and cluster diagnostics'
    'gpu:Inspect or configure NVIDIA GPU passthrough'
    'redeploy:Clean and redeploy AAP'
    'trust-ca:Repair local ingress certificate trust'
    'redhat-status:Check Red Hat registry status'
    'rh-status:Check Red Hat registry status (alias)'
    'config:Configure aap-demo settings'
    'capabilities:List valid project feature contracts and dashboard readiness'
    'update:Pull latest code and reinstall'
    'v2:Run the Python v2 CLI'
    'version:Show version and build timestamp'
    'help:Show help'
    # MINC only
    'create:Create cluster; use --full-demo for the complete demo'
    'destroy:Delete entire MINC cluster (MINC)'
    'stop:Stop MINC cluster gracefully (MINC)'
    'repair:Repair MINC after podman crash (MINC)'
    'setup:Run setup only - storage, coredns (MINC)'
    'kubeconfig:Sync MINC kubeconfig (MINC)'
    'redeploy-all:Destroy cluster and redeploy fresh (MINC)'
    'keycloak:Configure local Keycloak OIDC consumers'
    'enable:Enable a supported add-on'
    'disable:Disable a supported add-on'
    'fleet:Manage Fleet nodes'
  )

  if (( CURRENT == 3 )) && [[ "${words[2]}" == "maintenance" ]]; then
    _values 'maintenance action' \
      'uninstall[Preview full environment removal]' \
      '--apply[Apply the selected maintenance action]'
    return
  fi
  if [[ "${words[2]}" == "service" ]]; then
    _values 'service action' install retention status backups backup disable --keep --force-stop --stop-timeout
    return
  fi

  case "$state" in
    contexts)
      local -a contexts
      contexts=(${(f)"$(kubectl config get-contexts -o name 2>/dev/null)"})
      _describe -t contexts 'kubectl context' contexts
      ;;
    *)
      _arguments -C $options \
        ':command:->command' && return 0

      case "$state" in
        command)
          _describe -t commands 'commands' commands
          ;;
      esac
      ;;
  esac
}

_aap_demo "$@"
