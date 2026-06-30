# AWS Landing Zone (Lab Manual desde la Consola)

Laboratorio paso a paso para crear una infraestructura multi-cuenta en AWS.
**Todo se hace desde la consola web de AWS** — no hay Terraform ni scripts.
El objetivo es que entiendas cada cosa que estás creando y por qué.

A diferencia de los otros labs (EKS, CDK), esta infraestructura la dejas corriendo
porque es la base de tu cuenta AWS y es gratis.

## ¿Qué vas a construir?

```
┌─────────────────────────────────────────────────────────────────────┐
│                      AWS ORGANIZATION                                 │
│                                                                     │
│  Management Account (tu cuenta actual)                              │
│  ├── Billing consolidado                                            │
│  ├── Organizations policies (SCPs)                                  │
│  └── Cost Explorer (todas las cuentas)                              │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  OU: Security                                                  │  │
│  │  └── Cuenta: security                                         │  │
│  │      └── Para centralizar logs y monitoreo de seguridad       │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  OU: Workloads                                                 │  │
│  │  └── Cuenta: development                                      │  │
│  │      ├── Donde haces tus labs (EKS, Lambda, etc.)             │  │
│  │      ├── Budget: $30/mes máximo                               │  │
│  │      └── SCP: no puede crear instancias caras                 │  │
│  └───────────────────────────────────────────────────────────────┘  │
│                                                                     │
│  ┌───────────────────────────────────────────────────────────────┐  │
│  │  OU: Suspended (para cuentas que quieras cerrar después)       │  │
│  └───────────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────────────┘
```

## 💰 Costos

| Recurso | Costo |
|---------|-------|
| AWS Organizations | **$0** (gratis) |
| OUs y SCPs | **$0** (gratis) |
| Budgets y alertas | **$0** (gratis) |
| Tag Policies | **$0** (gratis) |
| **Total** | **$0 siempre** |

> Todo lo que hacemos en este lab es 100% gratis para siempre.

## Etapas

| # | Etapa | Qué haces | Tiempo |
|---|-------|-----------|--------|
| 1 | [Organization + Cuentas](./01-organization/) | Crear Organization, OUs y cuentas hijas | ~15 min |
| 2 | [SCPs & Guardrails](./04-scps-guardrails/) | Crear políticas que restringen acciones peligrosas | ~10 min |
| 3 | [FinOps & Cost Control](./05-finops-cost-control/) | Crear budgets y alertas de costos | ~10 min |

## Prerequisitos

- Una cuenta AWS existente (será tu management account)
- Acceso a la consola web de AWS con permisos de administrador
- 2 emails para las cuentas hijas (pueden ser aliases de Gmail con el truco del `+`)

## ⚠️ IMPORTANTE

- **Esto NO es un lab que destruyes al final.** Es infraestructura permanente.
- Crear una Organization es fácil. Cerrar cuentas hijas toma 90 días.
- No cuesta dinero mantenerlo, así que déjalo corriendo.
- Si tu cuenta AWS es de una empresa, consulta antes de hacer esto.

## Cómo seguir este lab

1. Abre el README de la etapa 1
2. Ten la consola de AWS abierta en otra pestaña del navegador
3. Sigue cada paso exactamente como dice (con capturas mentales de lo que ves)
4. Si algo no coincide con lo que describes, para y revisa antes de continuar
