Run with `tmux`. Store the following in a tmuxp config:
- Kubernetest Manually
  + Pane top: console
  + Pane bottom: `watch -n 1 kubectl get pods`
  + When we get to upgrade, add a pane top right:  
    `watch -n 2 curl -sS http://<ip-address>`

- Screen 2: Port Forwards:
  1. Prometheus:
    + `kubectl port-forward -n monitoring prometheus-prometheus-operator-prometheus-0 9090`
    + `kubectl port-forward -n monitoring $(kubectl get pods -n monitoring --selector app=grafana -o name) 3000`
    + `kubectl port-forward -n monitoring alertmanager-prometheus-operator-alertmanager-0 9093`
  2. Istio:
    + `istioctl dashboard grafana`
    + `stioctl dashboard jaeger`
    + `itioctl dashbaord kiali`

To set the Azure CLI default output format:
```console
az configure
```


When we are done:  
```console
az group delete --name deathstar-jp --yes --no-wait
```

On Windows 10, to be able to use `Invoke-WebRequest` (or `iwr`) easily:  
```posh
$keyPath = 'Registry::HKEY_LOCAL_MACHINE\Software\Policies\Microsoft\Internet Explorer\Main'
if (!(Test-Path $keyPath)) { New-Item $keyPath -Force | Out-Null }
Set-ItemProperty -Path $keyPath -Name "DisableFirstRunCustomize" -Value 1
```

On Windows 10, there is a watch command too!  
```posh
Install-Module Watch -Scope CurrentUser
```
