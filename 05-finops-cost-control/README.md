# Etapa 5: FinOps & Cost Control

## Qué vamos a hacer

Configurar controles de costos a nivel de organización: budgets con alertas por email,
tag policies que obligan a etiquetar recursos, y alertas progresivas que te avisan
ANTES de que la factura se dispare.

Al terminar esta etapa vas a recibir emails automáticos cuando tu gasto se acerque
al límite que definas. Nunca más te va a llegar una factura sorpresa.

---

## Antes de empezar

**Prerequisitos:**
- ✅ Etapa 1 completada (Organization + cuentas creadas)
- ✅ (Recomendado) Etapa 4 completada (SCPs que bloquean instancias caras)

**Verifica desde tu terminal:**

```bash
# 1. Que estás logueado como la management account
aws sts get-caller-identity --query 'Account' --output text
# Debe mostrar el Account ID de tu cuenta principal (management)

# 2. Que la Organization existe
aws organizations describe-organization --query 'Organization.Id' --output text
# Debe mostrar: o-xxxxxxxxxx

# 3. Que Terraform está instalado
terraform --version
# Debe mostrar: >= 1.10
```

---

## Paso 1: Entender qué es FinOps (concepto)

**FinOps** = Financial Operations. En empresas se refiere a un equipo dedicado
a gestionar costos cloud. Para ti, como persona individual, significa:

- **Saber cuánto gastas** → no depender de revisar la factura a fin de mes
- **Recibir alertas ANTES** → un email cuando llegas al 50% del budget, no cuando ya te pasaste
- **Saber QUIÉN gasta** → "la cuenta development gastó $25" vs "gastaste $25 en total sin saber dónde"
- **Obligar orden** → si todo recurso tiene un tag `Project`, puedes filtrar por proyecto en Cost Explorer

**¿Por qué necesitas esto si ya tienes SCPs?**

Los SCPs (etapa 4) bloquean acciones peligrosas (crear instancias caras).
Los Budgets te AVISAN cuando el gasto sube, aunque sea por cosas permitidas.
Ejemplo: puedes crear 100 instancias t3.micro (el SCP no las bloquea) y gastar $50/mes.
El budget te avisa antes de que eso pase.

---

## Paso 2: Navegar a la carpeta correcta

```bash
# Desde la raíz del proyecto aws-landing-zone:
cd 05-finops-cost-control/terraform/

# Verificar que estás en el lugar correcto
ls
# Debes ver: main.tf  variables.tf  terraform.tfvars
```

---

## Paso 3: Obtener los valores necesarios

Necesitas 2 datos de la etapa 1:
- El **Account ID** de la cuenta development
- El **ID de la OU Workloads**

```bash
# Ir temporalmente a la etapa 1 para obtener los outputs
cd ../../01-organization/terraform/

# Obtener el Account ID de development
terraform output development_account_id
# Ejemplo: "123456789012"  ← COPIA ESTE NÚMERO

# Obtener el ID de la OU Workloads
terraform output ou_workloads_id
# Ejemplo: "ou-abc1-23456789"  ← COPIA ESTE VALOR

# Volver a la carpeta de FinOps
cd ../../05-finops-cost-control/terraform/
```

> **Si no tienes el state de la etapa 1:**
> ```bash
> # Obtener el Account ID de development
> aws organizations list-accounts --query 'Accounts[?Name==`development`].Id' --output text
>
> # Obtener el OU ID de Workloads
> ROOT_ID=$(aws organizations list-roots --query 'Roots[0].Id' --output text)
> aws organizations list-organizational-units-for-parent --parent-id $ROOT_ID \
>   --query 'OrganizationalUnits[?Name==`Workloads`].Id' --output text
> ```

---

## Paso 4: Editar el archivo terraform.tfvars

Abre el archivo de configuración:

```bash
# Con nano:
nano terraform.tfvars

# O con VS Code:
code terraform.tfvars
```

Edítalo para que quede así (con TUS valores reales):

```hcl
alert_email                = "tucorreo@gmail.com"   # ← TU EMAIL REAL (aquí llegan las alertas)
monthly_budget_total       = "50"                   # USD/mes máximo para toda la organización
monthly_budget_development = "30"                   # USD/mes máximo para la cuenta development
development_account_id     = "123456789012"         # ← PEGAR el Account ID del paso 3
ou_workloads_id            = "ou-abc1-23456789"     # ← PEGAR el OU ID del paso 3
```

**Guarda el archivo.**

> **¿Qué email pongo?**
> Tu email personal. Ahí te van a llegar las alertas de costos.
> Puedes usar Gmail, Outlook, o cualquier email que revises a diario.
>
> **¿Cuánto pongo de budget?**
> - $50/mes total es razonable para labs personales
> - $30/mes para development evita sorpresas en esa cuenta específica
> - Si quieres ser más conservador, pon $20/$10
> - AWS NO te cobra por el budget en sí, es gratis configurar alertas

---

## Paso 5: Entender qué vamos a crear (antes de aplicar)

Vamos a crear 3 cosas:

**1. Budget Global (toda la organización):**
- Límite: $50/mes (o lo que pusiste)
- Alerta al 50% → "Llevas $25 gastados" (tiempo de revisar)
- Alerta al 80% → "Llevas $40 gastados" (algo está consumiendo mucho)
- Alerta al 100% → "Llegaste a $50" (destruye lo que no necesites YA)

**2. Budget para Development:**
- Límite: $30/mes (o lo que pusiste)
- Alerta al 80% → "La cuenta dev lleva $24"
- Alerta al 100% (proyectado) → "A este ritmo, development va a gastar más de $30"

**3. Tag Policy:**
- Obliga que los recursos tengan tags: `Project`, `Owner`, `Environment`
- `Environment` solo puede ser: development, staging, production, security
- Se aplica a: EC2, S3, RDS, Lambda, EKS

> **¿Qué pasa si creo un recurso sin tags?**
> La Tag Policy en modo "report" solo genera un reporte de non-compliance.
> NO bloquea la creación. Para bloquear de verdad necesitarías un SCP adicional
> (eso es más avanzado y no lo cubrimos aquí).

---

## Paso 6: Inicializar Terraform

```bash
# Asegúrate de estar en: aws-landing-zone/05-finops-cost-control/terraform/
terraform init
```

Debes ver:
```
Terraform has been successfully initialized!
```

---

## Paso 7: Ver el plan

```bash
terraform plan
```

Debes ver:
```
Plan: 4 to add, 0 to change, 0 to destroy.

  + aws_budgets_budget.monthly_total
  + aws_budgets_budget.development_account
  + aws_organizations_policy.require_tags
  + aws_organizations_policy_attachment.tags_workloads
```

Son: 2 budgets + 1 tag policy + 1 attachment = 4 recursos.

> **Si ves errores:**
> - `The email address is not valid` → revisa el formato del email en terraform.tfvars
> - `Invalid value for "development_account_id"` → debe ser un número de 12 dígitos
> - `Invalid value for "ou_workloads_id"` → debe empezar con `ou-`

---

## Paso 8: Aplicar

```bash
terraform apply
```

Lee el plan, y cuando pregunte:
```
Do you want to perform these actions?
  Enter a value:
```

Escribe `yes` y presiona Enter.

⏱️ **Tiempo: ~30 segundos**

Resultado esperado:
```
Apply complete! Resources: 4 added, 0 changed, 0 destroyed.
```

---

## Paso 9: Verificar que los budgets se crearon

```bash
# Obtener tu Account ID
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Listar budgets
aws budgets describe-budgets --account-id $ACCOUNT_ID --query 'Budgets[].BudgetName'
# Debe mostrar: ["monthly-total-organization", "development-account-budget"]
```

**Verificar en la consola web (más visual):**
1. Ir a: https://console.aws.amazon.com/billing/home#/budgets
2. Deberías ver tus 2 budgets listados
3. Click en uno para ver los umbrales de alerta (50%, 80%, 100%)

---

## Paso 10: Verificar la Tag Policy

```bash
aws organizations list-policies --filter TAG_POLICY --query 'Policies[].Name'
# Debe mostrar: ["require-cost-allocation-tags"]
```

**En la consola web:**
1. Ir a: https://console.aws.amazon.com/organizations/v2/home/policies/tag-policy
2. Deberías ver tu tag policy listada

---

## Paso 11: Activar Cost Allocation Tags en AWS

Este paso es MANUAL (no se puede hacer con Terraform). Los tags que definiste
en la Tag Policy necesitan ser "activados" para que aparezcan en Cost Explorer.

**Paso a paso en la consola:**

1. Ir a: https://console.aws.amazon.com/billing/home#/tags
   (o buscar "Cost Allocation Tags" en la barra de búsqueda de AWS)

2. En la pestaña "User-defined cost allocation tags":
   - Buscar: `Project`
   - Buscar: `Owner`
   - Buscar: `Environment`

3. Seleccionar los 3 tags (check box)

4. Click en "Activate"

> **⚠️ IMPORTANTE:** Los tags tardan ~24 horas en aparecer en Cost Explorer
> después de activarlos. No te preocupes si no los ves inmediatamente.

> **Si no aparecen los tags:** Es porque todavía no has creado ningún recurso
> con esos tags. Créa cualquier recurso con el tag `Project=test` y después
> de 24 horas aparecerá en la lista para activar.

---

## Paso 12: Probar que las alertas funcionan (opcional)

No necesitas gastar $25 para probar. Puedes verificar la configuración:

```bash
ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)

# Ver detalles del budget global
aws budgets describe-budget \
  --account-id $ACCOUNT_ID \
  --budget-name "monthly-total-organization"

# Ver las notificaciones configuradas
aws budgets describe-notifications-for-budget \
  --account-id $ACCOUNT_ID \
  --budget-name "monthly-total-organization"
# Debe mostrar 3 notificaciones: 50%, 80%, 100%
```

La próxima vez que tu gasto llegue al 50% del budget, recibirás un email
automático de AWS con el asunto: "AWS Budgets: monthly-total-organization has exceeded 50% of your budget".

---

## ✅ Etapa 5 completada

Ahora tienes:
- ✅ Budget global con alertas al 50%, 80% y 100% ($50/mes)
- ✅ Budget específico para la cuenta development ($30/mes)
- ✅ Tag Policy que obliga `Project`, `Owner`, `Environment`
- ✅ Cost Allocation Tags activados (visibles en Cost Explorer en 24h)

Combinado con los SCPs de la etapa 4:
- ✅ Nadie puede crear instancias caras en development
- ✅ Nadie puede usar regiones fuera de us-east-1
- ✅ Te llega un email si el gasto se acerca al límite

**Tu landing zone está lista.** Ahora puedes hacer labs en la cuenta `development`
con la tranquilidad de que si algo se sale de control, te llega un email Y los
SCPs bloquean lo más caro.

---

## Desinstalar

```bash
cd 05-finops-cost-control/terraform/
terraform destroy
# Escribe "yes"
```

> Esto elimina los budgets y la tag policy. Dejas de recibir alertas de costos.
> Los Cost Allocation Tags se desactivan manualmente desde la consola si quieres.

---

## Errores comunes

| Error | Qué significa | Solución |
|-------|--------------|----------|
| `InvalidParameterException: email` | El email no tiene formato válido | Verificar que tiene @ y dominio (ej: usuario@gmail.com) |
| `AccessDeniedException` en budgets | No tienes permisos de billing | La management account necesita activar "IAM user access to billing" |
| Tag Policy no aparece | No habilitaste TAG_POLICY en la org | Verificar etapa 1: `enabled_policy_types` incluye `"TAG_POLICY"` |
| Tags no aparecen en Cost Explorer | Los tags tardan 24h en activarse | Esperar y verificar al día siguiente |
| `DuplicateBudgetException` | Ya existe un budget con ese nombre | Borrar el existente en la consola o importar con `terraform import` |
