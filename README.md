<!-- markdownlint-disable MD033 MD041 -->

<div>

# 🏗️ Linux VM with Cosmos DB — Logistics Demo

**A demo scenario deploying an Ubuntu Linux VM running a .NET 10 logistics web
application connected to Azure Cosmos DB (NoSQL API) with system-assigned
managed identity, VNet + NSG isolation, and Azure Monitor Agent + DCR
telemetry to Log Analytics.**

💪 This template scenario is part of the larger [Microsoft Trainer Demo Deploy Catalog](https://aka.ms/trainer-demo-deploy).

</div>

---

## ⬇️ Installation

[Azure Developer CLI - AZD](https://learn.microsoft.com/en-us/azure/developer/azure-developer-cli/install-azd)
When installing AZD, the following tools will be installed on your machine as well, if not already installed:

- [GitHub CLI](https://cli.github.com/)
- [Bicep CLI](https://learn.microsoft.com/en-us/azure/azure-resource-manager/bicep/install)

You need Owner or Contributor + User Access Administrator on an Azure
subscription to deploy the scenario. User Access Administrator is required
because the deployer principal receives a Cosmos DB SQL role assignment.

## 🚀 Deploying the scenario in 4 steps

1. Create a new folder on your machine.

   ```shell
   mkdir linux-vm-cosmosdb
   ```

2. Navigate to the new folder.

   ```shell
   cd linux-vm-cosmosdb
   ```

3. Initialize the deployment from this template.

   ```shell
   azd init -t <your-repo-link>/linux-vm-cosmosdb
   ```

4. Provide the required SSH public key and run `azd up`.

   ```shell
   azd env set AZURE_VM_SSH_PUBLIC_KEY "$(Get-Content ~/.ssh/id_rsa.pub)"
   azd env set AZURE_SSH_SOURCE_ADDRESS_PREFIX "<your-public-ip>/32"
   azd up
   ```

> ⏩ Note: after the demo, remove the deployment with `azd down --force --purge`
> from the same folder.

## What is the demo scenario about?

This scenario deploys a logistics industry demo on Azure featuring an Ubuntu
Linux VM hosting a .NET 10 web application for shipment tracking and fleet
management. The application connects to Azure Cosmos DB (NoSQL API) using
**managed identity** authentication — no connection strings, no keys, no SAS
tokens. The infrastructure includes VNet isolation, an NSG applied at the
subnet, a Standard static Public IP for the VM, Azure Monitor Agent + a
Data Collection Rule for VM Heartbeat and Syslog, and diagnostic settings on
Cosmos DB shipping `allLogs` + `AllMetrics` to a shared Log Analytics
workspace.

## 📋 Project Summary

| Property         | Value             |
| ---------------- | ----------------- |
| **Created**      | 2026-09-19        |
| **Last Updated** | 2026-09-20        |
| **Region**       | `centralus` (deployed) / `eastus2` (scenario default) |
| **Status**       | ✅ Complete — Deployed and validated end-to-end |
| **Current Step** | 6 of 6 — DemoGuide |

## 📊 Progress

| Step | Agent        | Status      | Artifact                                      |
| ---- | ------------ | ----------- | --------------------------------------------- |
| 1    | Requirements | ✅ Complete | `01-requirements.md`                          |
| 2    | Architect    | ✅ Complete | `02-architecture-assessment.md`               |
| 3    | Diagrammer   | ✅ Complete | `04-runtime-diagram.png`, `04-dependency-diagram.py` (retained) |
| 4    | Bicep        | ✅ Complete | `infra/main.bicep`, `infra/modules/*.bicep`, `04-implementation-plan.md` |
| 4b   | Development  | ✅ Complete | `src/LinuxVmCosmosdb.Web/`, `07-webapp-summary.md`, `scripts/vm-setup.sh` |
| 5    | Deploy       | ✅ Complete | `06-deployment-summary.md`                    |
| 6    | DemoGuide    | ✅ Complete | `demoguide/demoguide.md`, `demoguide/images/` |

## 🏛️ Architecture

The scenario is a two-tier IaaS + PaaS pattern:

- **Compute tier** — Ubuntu 24.04 LTS VM (`Standard_D2as_v7` in the current
  deployment) hosting the `LinuxVmCosmosdb.Web` .NET 10 Razor Pages app as
  a systemd unit `logistics-web.service` listening on TCP/8080.
- **Data tier** — Azure Cosmos DB NoSQL account in serverless mode with
  database `logistics` and containers `shipments`, `vehicles`, `routes`
  (all partitioned by `/id`). Local auth is disabled; TLS 1.2 minimum;
  public network access enabled for the scoped demo.
- **Identity** — VM system-assigned MI + deployer principal both receive
  Cosmos DB **Built-in Data Contributor** (`00000000-0000-0000-0000-000000000002`)
  scoped to the Cosmos account.
- **Observability** — `AzureMonitorLinuxAgent` extension + Data Collection
  Rule (`dcr-linux-vm-cosmosdb-<env>`) association routes VM Heartbeat,
  Syslog (warn+), and core perf counters to Log Analytics. Cosmos DB
  diagnostic settings ship `allLogs` and `AllMetrics` to the same
  workspace.

Runtime flow diagram: `04-runtime-diagram.png`.

## 🚦 Deployment Status

Live deployment used to author this scenario:

| Field | Value |
| --- | --- |
| Subscription | `efd64343-6ef4-4926-951f-d3229f38bd76` |
| `azd env` | `lvmcos-09191621` |
| Resource group | `rg-lvmcos-09191621` |
| Region | `centralus` |
| VM | `vm-linuxvm-lvmcos-09191621`, `Standard_D2as_v7`, public IP `172.168.69.181` |
| Cosmos DB | `cosmos-linuxvm-lvmcos-09191621-lrlrcq` (serverless, `disableLocalAuth=true`) |
| App URL | `http://172.168.69.181:8080` (`/`, `/Shipments`, `/Vehicles`, `/Routes`, `/healthz` all returning HTTP 200) |

Full evidence is in [06-deployment-summary.md](06-deployment-summary.md).

## ✅ Validation

Evidence captured on 2026-09-20:

- `az group show -n rg-lvmcos-09191621 --query provisioningState` → `Succeeded`.
- `az cosmosdb show` → `provisioningState=Succeeded`, `disableLocalAuth=true`,
  `minimalTlsVersion=Tls12`.
- `az cosmosdb sql container list -d logistics` →
  `shipments/vehicles/routes`, PK `/id` on each.
- `az vm show` → `Succeeded`, `SystemAssigned`, `Standard_D2as_v7`,
  `principalId=63ad2565-a852-4e71-83b2-a9da074ca9a6`.
- `AzureMonitorLinuxAgent` VM extension → `Succeeded`.
- DCR association `vm-linuxvm-lvmcos-09191621-ama-association` → present.
- Log Analytics `Heartbeat` query returned a fresh record from the VM
  (LastSeen within the current 5 minutes).
- HTTP checks on `/`, `/Shipments`, `/Vehicles`, `/Routes`, `/healthz` →
  all `200`.

Playwright screenshots of the live app (`demoguide/images/homepage.png`,
`shipments-list.png`, `shipment-details.png`, `vehicles-fleet.png`,
`routes-list.png`, `healthz-200.png`) are checked in and referenced from
the demo guide. Portal blade screenshots must be captured interactively via
`python demoguide/capture_screenshots.py` while signed in to the Azure
Portal.

## 🧹 Cleanup

From this scenario folder:

```powershell
azd down --force --purge
```

`--purge` removes the soft-deleted Cosmos DB account so the account name is
immediately available for re-use. Also delete the local `.azd` environment
folder if you want to rotate the environment name.

## 📚 Scenario Artifacts

| File | Purpose |
| --- | --- |
| [01-requirements.md](01-requirements.md) | Business + functional requirements |
| [02-architecture-assessment.md](02-architecture-assessment.md) | Architecture decisions, SKUs, trade-offs |
| [04-implementation-plan.md](04-implementation-plan.md) | Module structure and Bicep tasks |
| [04-runtime-diagram.png](04-runtime-diagram.png) | Runtime flow diagram |
| [06-deployment-summary.md](06-deployment-summary.md) | Live deployment evidence |
| [07-webapp-summary.md](07-webapp-summary.md) | .NET web app summary |
| [demoguide/demoguide.md](demoguide/demoguide.md) | Presenter demo runbook |
| [demoguide/images/](demoguide/images/) | Screenshots referenced by the demo guide |
| [demoguide/capture_screenshots.py](demoguide/capture_screenshots.py) | Refresh screenshots against any deployment |
| [scripts/vm-setup.sh](scripts/vm-setup.sh) | Reusable VM app-install + systemd setup |
| [infra/main.bicep](infra/main.bicep) | Bicep orchestration |
| [azure.yaml](azure.yaml) | azd template definition |
