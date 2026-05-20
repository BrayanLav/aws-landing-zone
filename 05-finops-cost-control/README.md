# Etapa 5: FinOps & Cost Control

## Qué vamos a hacer

Configurar controles de costos a nivel de organización: budgets con alertas por email,
tag policies que obligan a etiquetar recursos, y SCPs que ya bloquearon instancias caras
en la etapa anterior.

Al terminar esta etapa vas a recibir emails automáticos si alguna cuenta se pasa
del presupuesto, y los recursos sin tags serán rechazados.

---

## Antes de empezar

**Prerequisitos:**
- ✅ Etapa 1 completada (Organization + cuentas creadas)
- ✅ Etapa 4 completada (SCPs que bloquean instancias caras)

---

## Paso 1: Entender FinOps

**FinOps** = Financial Operations. Es la práctica de gestionar costos cloud
como un equipo (ingeniería + finanzas + negocio).

Para tu caso personal, FinOps significa:
- Saber cuánto gastas por cuenta y por proyecto
- Recibir alertas ANTES de que la factura se dispare
- Obligar tags para poder filtrar costos en Cost Explorer
- Bloquear recursos caros que no necesitas (ya hecho con SCPs)

---

## Paso 2: Qué vamos a configurar

| Recurso | Qué hace |
|---------|----------|
| **Budget global** | Alerta si TODA la org gasta más de $50/mes |
| **Budget development** | Alerta si la cuenta dev gasta más de $30/mes |
| **Tag Policy** | Obliga tags `Project`, `Owner`, `Environment` en recursos |
| **Alertas al 50%, 80% y 100%** | Emails progresivos antes de pasarte |

---

## Paso 3: Configurar variables

Edita `terraform/terraform.tfvars`:

```hcl
alert_email                = "tucorreo@gmail.com"  # ← CAMBIAR
monthly_budget_total       = "50"                  # USD/mes para toda la org
monthly_budget_development = "30"                  # USD/mes solo para dev
development_account_id     = "123456789012"        # ← output de etapa 1
ou_workloads_id            = "ou-xxxx-xxxxxxxx"    # ← output de etapa 1
```

---

## Paso 4: Entender los Budgets

```hcl
resource "aws_budgets_budget" "monthly_total" {
  budget_type  = "COST"
  limit_amount = "50"        # $50 USD máximo
  time_unit    = "MONTHLY"   # Se resetea cada mes

  # Alerta al 50% ($25)
  notification {
    threshold      = 50
    threshold_type = "PERCENTAGE"
    notification_type = "ACTUAL"   # Gasto REAL (no proyectado)
  }

  # Alerta al 80% ($40)
  notification {
    threshold      = 80
    ...
  }

  # Alerta al 100% ($50) - ya te pasaste
  notification {
    threshold      = 100
    ...
  }
}
```

> **🏆 Buena práctica: Alertas progresivas (50%, 80%, 100%).**
>
> La alerta al 50% te da tiempo de reaccionar. Si esperas al 100%,
> ya gastaste todo. Con 50% puedes investigar qué está consumiendo
> y destruir lo que no necesitas.

> **🏆 Buena práctica: Budget por cuenta.**
>
> Un budget global no te dice QUIÉN está gastando. Con budgets por cuenta
> sabes inmediatamente si es development o security la que se disparó.

---

## Paso 5: Entender Tag Policies

```hcl
resource "aws_organizations_policy" "require_tags" {
  type = "TAG_POLICY"

  content = jsonencode({
    tags = {
      Project = {
        enforced_for = {
          "@@assign" = ["ec2:instance", "s3:bucket", "eks:cluster", ...]
        }
      }
      Environment = {
        tag_value = {
          "@@assign" = ["development", "staging", "production"]  # Solo estos valores
        }
      }
    }
  })
}
```

> **🏆 Buena práctica: Tags obligatorios para cost allocation.**
>
> Sin tags, Cost Explorer te muestra "$50 en EC2" pero no sabes si es
> del proyecto A o B. Con tags obligatorios (`Project`, `Owner`), puedes
> filtrar: "el proyecto X gastó $30 y el proyecto Y gastó $20".
>
> AWS Cost Explorer usa estos tags para generar reportes por proyecto/equipo.

> **¿Qué pasa si alguien crea un recurso sin tags?**
> La Tag Policy NO bloquea la creación (eso lo hacen SCPs). Lo que hace es
> reportar non-compliance. Para bloquear de verdad, necesitarías un SCP
> con condición `aws:TagKeys`.

---

## Paso 6: Aplicar

```bash
cd terraform/
terraform init
terraform plan
terraform apply
```

---

## Paso 7: Verificar

```bash
# Ver budgets creados
aws budgets describe-budgets --account-id $(aws sts get-caller-identity --query Account --output text)

# Ver tag policies
aws organizations list-policies --filter TAG_POLICY
```

También puedes verificar en la consola:
- Billing → Budgets → deberías ver tus 2 budgets
- Organizations → Policies → Tag policies

---

## Paso 8: Activar Cost Allocation Tags

Para que los tags aparezcan en Cost Explorer, hay que activarlos:

1. Ir a: Billing → Cost Allocation Tags
2. Buscar: `Project`, `Owner`, `Environment`
3. Seleccionar → Activate

> Los tags tardan ~24 horas en aparecer en Cost Explorer después de activarlos.

---

## ✅ Etapa 5 completada

Ahora tienes:
- ✅ Budget global con alertas al 50%, 80% y 100%
- ✅ Budget específico para la cuenta development
- ✅ Tag Policy que obliga `Project`, `Owner`, `Environment`
- ✅ Cost Allocation Tags activados

Combinado con los SCPs de la etapa 4:
- ✅ Nadie puede crear instancias caras en development
- ✅ Nadie puede usar regiones fuera de us-east-1
- ✅ Nadie puede apagar CloudTrail ni GuardDuty

**Tu landing zone está lista.** Ahora puedes hacer labs en la cuenta `development`
con la tranquilidad de que si algo se sale de control, te llega un email.
