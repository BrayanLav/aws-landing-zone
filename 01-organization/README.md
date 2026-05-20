# Etapa 1: Organization + Cuentas

## Qué vamos a hacer

Crear una AWS Organization desde tu cuenta actual, definir Organizational Units (OUs)
y crear 2 cuentas hijas: `security` y `development`.

Al terminar esta etapa vas a tener una estructura multi-cuenta real en AWS.

---

## Antes de empezar

### ¿Qué es AWS Organizations?

AWS Organizations te permite gestionar múltiples cuentas AWS desde una sola cuenta
(la management account). Es como tener "sub-cuentas" dentro de tu cuenta principal.

**¿Por qué multi-cuenta en vez de todo en una sola?**

```
UNA SOLA CUENTA (lo que tienes ahora):
  - Si alguien compromete tu cuenta, tiene acceso a TODO
  - No puedes separar costos por ambiente (dev vs prod)
  - No puedes poner límites diferentes por ambiente
  - Si un lab se sale de control, afecta todo

MULTI-CUENTA (lo que vamos a crear):
  - Security aislada: si comprometen development, security está intacta
  - Costos separados: sabes exactamente cuánto gasta cada ambiente
  - Límites por cuenta: development no puede crear instancias caras
  - Blast radius limitado: un error en dev no tumba producción
```

### ¿Qué es una OU (Organizational Unit)?

Una OU es como una "carpeta" para organizar cuentas. Puedes aplicar políticas
(SCPs) a una OU y todas las cuentas dentro heredan esas restricciones.

```
Root
├── OU: Security        → Cuenta: security (logs, monitoreo)
├── OU: Workloads       → Cuenta: development (tus labs)
└── OU: Suspended       → (vacía, para cuentas que quieras cerrar)
```

### Emails que necesitas

Cada cuenta AWS necesita un email único. Usa el truco de Gmail:

| Cuenta | Email sugerido |
|--------|---------------|
| security | `tucorreo+awssecurity@gmail.com` |
| development | `tucorreo+awsdev@gmail.com` |

> Gmail ignora todo después del `+`. Los emails llegan a tu mismo buzón.

---

## Paso 1: Verificar tu cuenta actual

```bash
# Verificar que estás en tu cuenta personal (será la management account)
aws sts get-caller-identity

# Verificar que tienes permisos de admin
aws iam get-user
```

> **⚠️ PUNTO DE NO RETORNO:** Una vez crees la Organization, tu cuenta actual
> se convierte en la management account. Esto no se puede deshacer fácilmente.
> Si tu cuenta es personal y la usas para labs, está bien. Si es de una empresa,
> consulta primero.

---

## Paso 2: Revisar los archivos Terraform

```
terraform/
├── main.tf              # Provider + Organization
├── ous.tf               # Organizational Units
├── accounts.tf          # Cuentas hijas (security, development)
├── variables.tf         # Emails y configuración
├── outputs.tf           # IDs de cuentas y OUs
├── versions.tf          # Versiones pinneadas
└── terraform.tfvars     # ← EDITAR con tus emails reales
```

---

## Paso 3: Configurar tus emails

Edita `terraform/terraform.tfvars`:

```hcl
# CAMBIAR estos emails por los tuyos
security_account_email    = "tucorreo+awssecurity@gmail.com"
development_account_email = "tucorreo+awsdev@gmail.com"
```

---

## Paso 4: Entender qué crea cada archivo

### `main.tf` — La Organization

```hcl
resource "aws_organizations_organization" "org" {
  feature_set = "ALL"  # Habilitar todas las features (SCPs, etc.)

  # Servicios de AWS que pueden actuar a nivel de organización
  aws_service_access_principals = [
    "cloudtrail.amazonaws.com",      # Logs centralizados
    "config.amazonaws.com",          # Compliance
    "guardduty.amazonaws.com",       # Detección de amenazas
    "securityhub.amazonaws.com",     # Postura de seguridad
    "sso.amazonaws.com",             # SSO/Identity Center
    "cost-explorer.amazonaws.com",   # FinOps
  ]

  # Tipos de políticas habilitadas
  enabled_policy_types = [
    "SERVICE_CONTROL_POLICY",  # SCPs: restringir qué pueden hacer las cuentas
    "TAG_POLICY",              # Forzar tags en recursos
  ]
}
```

> **¿Qué es `feature_set = "ALL"`?**
> Organizations tiene 2 modos: "consolidated billing only" (solo facturación)
> y "ALL" (facturación + SCPs + políticas). Siempre usa "ALL".

> **¿Qué son los `aws_service_access_principals`?**
> Le dicen a Organizations qué servicios de AWS pueden operar a nivel de
> toda la organización. Por ejemplo, GuardDuty puede monitorear TODAS las
> cuentas desde la cuenta security.

### `ous.tf` — Las carpetas

```hcl
resource "aws_organizations_organizational_unit" "security" {
  name      = "Security"
  parent_id = aws_organizations_organization.org.roots[0].id
}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "Workloads"
  parent_id = aws_organizations_organization.org.roots[0].id
}

resource "aws_organizations_organizational_unit" "suspended" {
  name      = "Suspended"
  parent_id = aws_organizations_organization.org.roots[0].id
}
```

> **¿Para qué la OU "Suspended"?**
> Cuando quieras cerrar una cuenta, la mueves a esta OU que tiene un SCP
> que bloquea TODO. Así la cuenta no puede hacer nada mientras AWS la cierra
> (proceso de 90 días).

### `accounts.tf` — Las cuentas hijas

```hcl
resource "aws_organizations_account" "security" {
  name      = "security"
  email     = var.security_account_email
  parent_id = aws_organizations_organizational_unit.security.id

  # IMPORTANTE: si algún día quieres cerrar la cuenta con Terraform
  close_on_deletion = true

  # Tags
  tags = {
    Environment = "security"
    ManagedBy   = "terraform"
  }

  # Prevenir eliminación accidental
  lifecycle {
    prevent_destroy = true
  }
}
```

> **🏆 Buena práctica: `lifecycle { prevent_destroy = true }`**
>
> Cerrar una cuenta AWS es irreversible (90 días para recuperarla).
> Con `prevent_destroy`, Terraform se niega a eliminarla aunque hagas
> `terraform destroy`. Tendrías que quitar esa línea manualmente primero.

> **🏆 Buena práctica: `close_on_deletion = true`**
>
> Si algún día SÍ quieres cerrar la cuenta (quitando prevent_destroy),
> esto le dice a Terraform que la cierre en vez de solo "olvidarla".

---

## Paso 5: Inicializar y aplicar

```bash
cd terraform/

# Inicializar
terraform init

# Ver el plan
terraform plan
```

Deberías ver algo como:
```
Plan: 6 to add
  + aws_organizations_organization.org
  + aws_organizations_organizational_unit.security
  + aws_organizations_organizational_unit.workloads
  + aws_organizations_organizational_unit.suspended
  + aws_organizations_account.security
  + aws_organizations_account.development
```

```bash
# Aplicar (crear la Organization y cuentas)
terraform apply
```

⏱️ **Tiempo: 2-5 minutos** (crear cuentas tarda un poco)

---

## Paso 6: Verificar

```bash
# Ver la organización
aws organizations describe-organization

# Ver las cuentas
aws organizations list-accounts

# Ver las OUs
aws organizations list-organizational-units-for-parent \
  --parent-id $(aws organizations list-roots --query 'Roots[0].Id' --output text)
```

---

## Paso 7: Acceder a las cuentas hijas

Por ahora, la única forma de acceder a las cuentas hijas es con `AssumeRole`
desde la management account:

```bash
# Acceder a la cuenta security
aws sts assume-role \
  --role-arn arn:aws:iam::ACCOUNT_ID_SECURITY:role/OrganizationAccountAccessRole \
  --role-session-name admin-session

# Acceder a la cuenta development
aws sts assume-role \
  --role-arn arn:aws:iam::ACCOUNT_ID_DEV:role/OrganizationAccountAccessRole \
  --role-session-name admin-session
```

> En la etapa 3 configuraremos IAM Identity Center (SSO) para que puedas
> acceder a cualquier cuenta con un solo login (mucho más fácil).

---

## ✅ Etapa 1 completada

Ahora tienes:
- ✅ AWS Organization creada
- ✅ 3 OUs: Security, Workloads, Suspended
- ✅ Cuenta `security` en la OU Security
- ✅ Cuenta `development` en la OU Workloads
- ✅ Servicios de AWS habilitados a nivel org

**Siguiente paso:** Ve a `02-security-baseline/README.md`

---

## Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| `AlreadyInOrganizationException` | Tu cuenta ya tiene Organization | Importar con `terraform import` |
| `ConstraintViolationException` | Email ya usado en otra cuenta AWS | Usar otro email |
| `TooManyRequestsException` | Creaste muchas cuentas muy rápido | Esperar 1 hora y reintentar |
| `ACCOUNT_CREATION_FAILED` | Email inválido o ya existe | Verificar el email |
