# Enterprise Endpoint Management & Zero-Touch Provisioning Lab (Intune & Entra ID)

An end-to-end cloud-native Windows 11 endpoint management, security hardening, and Zero-Touch provisioning lab built with **Microsoft Entra ID**, **Microsoft Intune MDM**, **Windows Autopilot**, and **Oracle VirtualBox**.

---

## Architecture & Lab Objectives

Rather than relying on legacy on-premises Active Directory domain joins or static "golden image" deployments, this lab simulates a modern **Zero-Trust cloud workplace**:

* **Pillar 1 — Hypervisor & Virtual Endpoint:** Built a Windows 11 Pro VM in Oracle VirtualBox configured with **EFI**, **vTPM 2.0**, and **Secure Boot** to meet modern hardware security requirements.
* **Pillar 2 — Identity, Auto-Enrollment & Custom Controls:** Configured a Microsoft 365 Business Premium tenant (`AshtonHomeLab`), enabled automatic MDM enrollment (**Mobility / MDM and WIP**), enforced least-privilege RBAC (separating Global Admin duties from licensed standard users), and built a **Dynamic Device Group** to automate policy targeting. Deployed **Settings Catalog** restrictions and **Proactive PowerShell Remediations** to block removable USB storage and browser InPrivate mode.
* **Pillar 3 — Zero-Touch Provisioning (Windows Autopilot) & Zero-Trust:** Extracted the endpoint's 4K hardware hash, imported it into Intune, and configured a **User-Driven Entra-Joined Autopilot Profile** enforcing **Standard User** local permissions. Paired **Intune Compliance Policies** (Firewall, Defender, BitLocker silent encryption + key escrow) with **Entra ID Conditional Access** to automatically block non-compliant endpoints from accessing Microsoft 365.
* **Pillar 4 — Remote Diagnostics & Lifecycle Management:** Validated endpoint health via Intune's remote **Collect Diagnostics** log bundle (`MDMDiagReport.html`, `dsregcmd /status`, `IntuneManagementExtension.log`, and BitLocker key escrow) and executed a remote **Wipe** to cycle the endpoint back to OOBE.

---

## Repository Structure

```text
├── README.md
├── scripts/
│   ├── Detect-USBBlock.ps1        # Intune Proactive Remediation detection script
│   └── Remediate-USBBlock.ps1     # Intune Proactive Remediation healing script
└── images/
    ├── 01-autopilot-oobe.png      # Branded Zero-Touch OOBE sign-in screen
    ├── 02-conditional-access.png  # M365 access blocked when Firewall disabled
    ├── 03-intune-compliance.png   # Compliant device & BitLocker key escrow
    └── 04-mdm-diagnostics.png     # MDMDiagReport.html & dsregcmd verification
```

---

## Scripts & Configuration Snippets

### 1. Entra ID Dynamic Device Group Rule
Automatically sweeps all Windows devices into the target corporate management group (`Lab - Corporate Windows 11 Devices`):
```text
(device.deviceOSType -eq "Windows")
```

### 2. Intune Proactive Remediation: Block Removable USB Storage (`USBSTOR`)
Deployed in 64-bit PowerShell under the `SYSTEM` context to prevent unauthorized data exfiltration via USB drives and auto-heal Registry drift.

**`scripts/Detect-USBBlock.ps1`**
```powershell
\$Path = "HKLM:\SYSTEM\CurrentControlSet\Services\USBSTOR"
Value = (Get-ItemProperty -Path Path -Name "Start" -ErrorAction SilentlyContinue).Start
if (\$Value -eq 4) {
    Write-Output "Compliant: USB Storage is disabled."
    Exit 0
} else {
    Write-Output "Non-Compliant: USB Storage is enabled."
    Exit 1
}
```

**`scripts/Remediate-USBBlock.ps1`**
```powershell
\$Path = "HKLM:\SYSTEM\CurrentControlSet\Services\USBSTOR"
Set-ItemProperty -Path \$Path -Name "Start" -Value 4 -Type DWord
Write-Output "Remediated: USB Storage set to Disabled (4)."
Exit 0
```

### 3. Windows Autopilot Hardware Hash Export
Executed during OOBE/Setup to capture the VM's hardware identity for Intune import:
```powershell
New-Item -Type Directory -Path "C:\HWID" -Force
Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned -Force
Install-Script -Name Get-WindowsAutopilotInfo -Force
Get-WindowsAutopilotInfo -OutputFile "C:\HWID\AutopilotHWID.csv"
```

---

## Troubleshooting & Root Cause Analysis

| Issue Encountered | Root Cause | Resolution |
| :--- | :--- | :--- |
| **VirtualBox Hypervisor Conflict** | Windows' native Hyper-V / Virtual Machine Platform claimed exclusive VT-x/AMD-V control. | Disabled Hyper-V and Windows Hypervisor Platform in Windows Features and rebooted. |
| **Unattended Setup Installed Windows 11 Home** | VirtualBox unattended install defaulted to Home edition, which lacks Entra ID join support. | Disconnected virtual NIC and ran `changepk.exe` offline with Microsoft's generic Pro upgrade key. |
| **Entra Join Skipped Intune Enrollment (`MdmUrl` Blank)** | Device joined Entra ID before Mobility MDM scope (`All`) and M365 license were assigned. | Assigned license, enabled Mobility MDM scope, deleted stale device record, and re-enrolled via Autopilot. |
| **Registry Policy Missing Under Legacy GPO Path** | Modern Intune Settings Catalog policies write to Windows' MDM `PolicyManager` hive rather than legacy `SOFTWARE\Policies`. | Verified winning MDM provider GUID and active values under `HKLM\SOFTWARE\Microsoft\PolicyManager\providers\`. |
| **PowerShell Remediation Delayed After MDM Sync** | Standard MDM Sync triggers CSP policies, whereas scripts execute via the separate Intune Management Extension (IME) agent. | Restarted the `Microsoft Intune Management Extension` service in `services.msc` to force immediate execution. |

---

## Proof of Execution (Screenshots)

### 1. Zero-Touch Windows Autopilot OOBE
![Autopilot OOBE](images/01-autopilot-oobe.png)

### 2. Zero-Trust Conditional Access Enforcement (Non-Compliant Block)
![Conditional Access Block](images/02-conditional-access.png)

### 3. Intune Device Compliance & Silent BitLocker Escrow
![Intune Compliance](images/03-intune-compliance.png)

### 4. Remote Diagnostics (`MDMDiagReport.html` & `dsregcmd /status`)
![MDM Diagnostics](images/04-mdm-diagnostics.png)
