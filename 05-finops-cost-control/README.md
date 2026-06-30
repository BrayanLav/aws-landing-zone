# Etapa 3: FinOps & Cost Control

## Qué vamos a hacer

Configurar alertas de costos desde la consola para que te lleguen emails
automáticos ANTES de que la factura se dispare. También vamos a crear
una Tag Policy para obligar a etiquetar recursos.

Al terminar, recibirás emails cuando gastes el 50%, 80% y 100% de tu presupuesto.

**Todo se hace desde la consola web.** No necesitas terminal.

---

## Antes de empezar

- ✅ Etapa 1 completada (Organization + cuentas creadas)
- ✅ (Recomendado) Etapa 2 completada (SCPs)
- ✅ Tener el **Account ID** de la cuenta development (12 dígitos)

---

## Paso 1: Habilitar acceso al Billing para IAM users

Por defecto, solo el root user puede ver el billing. Vamos a habilitarlo
para usuarios IAM (incluyendo el rol de OrganizationAccountAccessRole):

1. Ir a: https://console.aws.amazon.com/billing/home#/account
2. Buscar la sección **"IAM user and role access to Billing information"**
3. Click en **"Edit"**
4. Marcar la casilla **"Activate IAM Access"**
5. Click **"Update"**

> Sin esto, los budgets que crees no van a poder consultarse desde roles IAM
> y el acceso al billing dará error.

---

## Paso 2: Crear el Budget Global (toda la Organization)

1. Ir a: https://console.aws.amazon.com/billing/home#/budgets
   (o buscar "Budgets" en la barra de búsqueda)
2. Click en **"Create a budget"**
3. Seleccionar **"Customize (advanced)"**
4. Budget type: **"Cost budget"**
5. Click **"Next"**

**Configurar el budget:**
- **Budget name:** `monthly-total-organization`
- **Period:** Monthly
- **Budget renewal type:** Recurring budget
- **Budgeting method:** Fixed
- **Enter your budgeted amount:** `50` (o lo que quieras como máximo mensual)

6. Click **"Next"**

**Configurar alertas (agregar 3):**

**Alerta 1: al 50%**
- Click **"Add an alert threshold"**
- Threshold: `50` %
- Trigger: **Actual** (gasto real, no proyectado)
- Email recipients: `tucorreo@gmail.com`

**Alerta 2: al 80%**
- Click **"Add an alert threshold"**
- Threshold: `80` %
- Trigger: **Actual**
- Email recipients: `tucorreo@gmail.com`

**Alerta 3: al 100%**
- Click **"Add an alert threshold"**
- Threshold: `100` %
- Trigger: **Actual**
- Email recipients: `tucorreo@gmail.com`

7. Click **"Next"**
8. Revisar y click **"Create budget"**

> **¿Por qué 3 alertas?**
> - 50% = "llevas la mitad, revisa qué está consumiendo"
> - 80% = "cuidado, estás cerca del límite"
> - 100% = "te pasaste, destruye lo que no necesites YA"
>
> AWS NO apaga tus recursos cuando llegas al 100%. Solo te avisa.
> Tú decides si destruir algo o aceptar el gasto.

---

## Paso 3: Crear Budget específico para Development

Repite el proceso pero filtrado por la cuenta development:

1. Ir a Budgets → **"Create a budget"**
2. **"Customize (advanced)"** → **"Cost budget"** → Next

**Configurar:**
- **Budget name:** `development-account-monthly`
- **Period:** Monthly
- **Budgeting method:** Fixed
- **Amount:** `30` (USD)

**Agregar filtro por cuenta:**
- Expande la sección **"Budget scope"** o **"Filters"**
- Filter type: **"Linked Account"**
- Selecciona la cuenta **"development"** (o pega su Account ID)

**Alertas:**
- Alerta 1: 80% - Actual - tu email
- Alerta 2: 100% - **Forecasted** (proyectado, te avisa ANTES de pasarte)

3. Click **"Create budget"**

> **¿Qué es "Forecasted"?**
> AWS mira cuánto llevas gastado y calcula: "a este ritmo, ¿llegarás al límite?"
> Si proyecta que sí, te avisa ANTES de que pase. Muy útil para el budget
> de development donde los costos pueden subir rápido con labs.

---

## Paso 4: Crear una Tag Policy

Las Tag Policies obligan a que los recursos tengan ciertas etiquetas.
Esto es importante para saber después "¿qué proyecto generó este costo?"

1. Ir a AWS Organizations (buscar en la barra)
2. Panel izquierdo → **"Policies"** → **"Tag policies"**
3. Click en **"Create policy"**

**Configurar:**
- **Policy name:** `require-cost-tags`
- **Description:** `Obliga tags Project, Owner y Environment en recursos`

4. En el editor, pegar esta política:

```json
{
  "tags": {
    "Project": {
      "tag_key": {
        "@@assign": "Project"
      },
      "enforced_for": {
        "@@assign": [
          "ec2:instance",
          "ec2:volume",
          "s3:bucket",
          "rds:db",
          "lambda:function"
        ]
      }
    },
    "Owner": {
      "tag_key": {
        "@@assign": "Owner"
      },
      "enforced_for": {
        "@@assign": [
          "ec2:instance",
          "ec2:volume",
          "rds:db"
        ]
      }
    },
    "Environment": {
      "tag_key": {
        "@@assign": "Environment"
      },
      "tag_value": {
        "@@assign": [
          "development",
          "staging",
          "production"
        ]
      },
      "enforced_for": {
        "@@assign": [
          "ec2:instance",
          "rds:db"
        ]
      }
    }
  }
}
```

5. Click **"Create policy"**

**Adjuntar a la OU Workloads:**
1. Click en la policy recién creada
2. Pestaña **"Targets"** → **"Attach"**
3. Seleccionar **"Workloads"**
4. Click **"Attach policy"**

> **¿Qué hace esta Tag Policy?**
> - Obliga que EC2, S3, RDS y Lambda tengan un tag `Project`
> - Obliga que EC2 y RDS tengan un tag `Owner`
> - `Environment` solo puede ser: development, staging o production
>
> **⚠️ IMPORTANTE:** La Tag Policy no BLOQUEA crear recursos sin tags.
> Solo reporta non-compliance. Para bloquear necesitarías un SCP adicional.

---

## Paso 5: Activar Cost Allocation Tags

Para que los tags aparezcan en Cost Explorer y puedas filtrar costos por proyecto:

1. Ir a: https://console.aws.amazon.com/billing/home#/tags
2. Pestaña **"User-defined cost allocation tags"**
3. Si ves tags listados: seleccionar `Project`, `Owner`, `Environment` → **"Activate"**
4. Si no ves ningún tag: es porque no has creado recursos con esos tags todavía
   (se activan después cuando crees tu primer recurso con esos tags)

> Los tags tardan ~24 horas en aparecer en Cost Explorer después de activarlos.

---

## Paso 6: Verificar todo

**Verificar budgets:**
1. Ir a: https://console.aws.amazon.com/billing/home#/budgets
2. Debes ver 2 budgets:
   - `monthly-total-organization` ($50)
   - `development-account-monthly` ($30)
3. Click en cada uno para ver las alertas configuradas

**Verificar tag policy:**
1. Ir a Organizations → Policies → Tag policies
2. Click en `require-cost-tags`
3. En "Targets" debe aparecer "Workloads"

---

## ✅ Etapa 3 completada

Ahora tienes:
- ✅ Budget global con alertas al 50%, 80% y 100% ($50/mes)
- ✅ Budget específico para development ($30/mes con alerta de forecast)
- ✅ Tag Policy que obliga `Project`, `Owner`, `Environment`
- ✅ Cost Allocation Tags listos para activar

Combinado con los SCPs de la etapa 2:
- ✅ Nadie puede crear instancias caras
- ✅ Nadie puede usar regiones no autorizadas
- ✅ Te llega un email si el gasto sube

**🎉 ¡Tu landing zone está lista!**

Ahora puedes hacer tus labs (EKS, CDK, Serverless) en la cuenta `development`
con la tranquilidad de que si algo se sale de control, te llega un email
y los SCPs bloquean lo más peligroso.

---

## Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| No puedo crear budget | Sin permisos de billing | Activar IAM Access en billing (paso 1) |
| No veo la cuenta development en el filtro | La cuenta es muy nueva | Esperar 24h (billing necesita datos) |
| Tag Policy no aparece | No habilitaste Tag Policies | Organizations → Policies → Tag policies → Enable |
| Tags no aparecen en Cost Explorer | Aún no has creado recursos con esos tags | Crear cualquier recurso con tag `Project=test` y esperar 24h |
