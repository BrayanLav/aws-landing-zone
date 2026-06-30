# AWS Landing Zone

Infraestructura base multi-cuenta para AWS con Organizations, seguridad, FinOps y gobernanza.
A diferencia de los labs, esto es infraestructura REAL que dejas corriendo (es gratis).

## Arquitectura

```
┌─────────────────────────────────────────────────────────────────────┐
│                      AWS ORGANIZATION                                 │
│                                                                     │
│  Management Account (tu cuenta actual)                              │
│  ├── Billing consolidado                                            │
│  ├── Organizations policies (SCPs)                                  │
│  ├── IAM Identity Center (SSO)                                      │
│  └── Cost Explorer (todas las cuentas)                              │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  OU: Security                                                  │  │
│  │  └── Cuenta: security                                         │  │
│  │      ├── CloudTrail (logs de TODA la org)                     │  │
│  │      ├── GuardDuty (detección de amenazas)                    │  │
│  │      ├── Security Hub (postura de seguridad)                  │  │
│  │      └── Config (compliance de recursos)                      │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  OU: Workloads                                                 │  │
│  │  └── Cuenta: development                                      │  │
│  │      ├── Donde haces tus labs (EKS, Lambda, etc.)             │  │
│  │      ├── Budget: $30/mes máximo                               │  │
│  │      └── SCP: no puede crear instancias > xlarge              │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  OU: Suspended (cuentas que quieras cerrar después)            │  │
│  └───────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## 💰 Costos

| Recurso | Costo |
|---------|-------|
| AWS Organizations | **$0** (gratis) |
| OUs y SCPs | **$0** (gratis) |
| IAM Identity Center (SSO) | **$0** (gratis) |
| CloudTrail (1 trail) | **$0** (free tier: 1 trail gratis) |
| GuardDuty | **$0** (30 días gratis, luego ~$4/mes si lo dejas) |
| Security Hub | **$0** (30 días gratis, luego ~$1/mes) |
| AWS Config | ~$1-3/mes (por reglas evaluadas) |
| S3 para logs | ~$0.50/mes |
| **Total mensual (después de trials)** | **~$5-8/mes** |

> 💡 La mayoría es gratis o tiene free tier. Lo más "caro" es Config (~$3/mes).
> Puedes desactivar GuardDuty y Config después del trial si no quieres pagar.

## Etapas

| # | Etapa | Qué creas | Costo |
|---|-------|-----------|-------|
| 1 | [Organization + Cuentas](./01-organization/) | Organization, OUs, cuentas hijas | $0 |
| 2 | Security Baseline (próximamente) | CloudTrail, GuardDuty, Security Hub | $0 (30 días) |
| 3 | IAM Identity Center (próximamente) | SSO para acceder a todas las cuentas | $0 |
| 4 | [SCPs & Guardrails](./04-scps-guardrails/) | Políticas que restringen acciones peligrosas | $0 |
| 5 | [FinOps & Cost Control](./05-finops-cost-control/) | Budgets, alertas, tags obligatorios | $0 |

> **Nota:** Las etapas 2 y 3 están en desarrollo. Por ahora puedes hacer las
> etapas 1, 4 y 5 sin problema (no dependen de las intermedias).

## ⚠️ IMPORTANTE: Esto NO es un lab que destruyes

A diferencia de `cloud-platform-engineering`, esta infraestructura la dejas corriendo.
Es la base de tu cuenta AWS. Destruirla significaría cerrar las cuentas hijas (toma 90 días).

## Prerequisitos

- Cuenta AWS existente (será tu management account)
- AWS CLI configurado con permisos de admin
- Terraform >= 1.10
- 2 emails para las cuentas hijas (pueden ser aliases de Gmail)

## Quick Start

```bash
# 1. Clonar el repositorio
git clone https://github.com/TU_USUARIO/aws-landing-zone.git
cd aws-landing-zone

# 2. Verificar que tienes las herramientas
aws --version        # Necesitas v2.x
terraform --version  # Necesitas >= 1.10

# 3. Verificar credenciales AWS
aws sts get-caller-identity
# Debe mostrar tu Account ID y ARN
# Si da error: ejecuta "aws configure" primero

# 4. Empezar por la etapa 1
cd 01-organization/
# Abre README.md y sigue el paso a paso (LÉELO TODO antes de ejecutar)
```

> **Orden obligatorio:** Etapa 1 → Etapa 4 → Etapa 5
> (Las etapas 2 y 3 están en desarrollo)
