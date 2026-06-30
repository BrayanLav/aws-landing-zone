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

Antes de ejecutar nada, miremos qué archivos vas a usar. Navega a la carpeta:

```bash
# Desde la raíz del proyecto aws-landing-zone:
cd 01-organization/

# Ver qué hay:
ls terraform/
# Debes ver:
#   accounts.tf  main.tf  ous.tf  outputs.tf  terraform.tfvars  variables.tf  versions.tf
```

Cada archivo tiene una responsabilidad:

```
terraform/
├── versions.tf      → Qué versiones de Terraform y providers usar
├── main.tf          → Provider de AWS + la Organization en sí
├── ous.tf           → Organizational Units (Security, Workloads, Suspended)
├── accounts.tf      → Cuentas hijas (security, development)
├── variables.tf     → Variables (emails que tú configuras)
├── terraform.tfvars → ← ESTE ES EL QUE VAS A EDITAR (tus emails)
└── outputs.tf       → IDs que Terraform te muestra al terminar
```

> **No necesitas editar NINGÚN archivo .tf.** Solo `terraform.tfvars` (paso 3).
> Los .tf definen la infraestructura, el .tfvars define TUS valores específicos.

---

## Paso 3: Configurar tus emails

Necesitas poner TUS emails reales. Abre el archivo `terraform/terraform.tfvars`
con tu editor:

```bash
# Con nano (el más fácil para principiantes):
nano terraform/terraform.tfvars

# O con VS Code:
code terraform/terraform.tfvars

# O con vim:
vim terraform/terraform.tfvars
```

El archivo se ve así:

```hcl
aws_region = "us-east-1"

security_account_email    = "tucorreo+awssecurity@gmail.com"   # ← CAMBIAR
development_account_email = "tucorreo+awsdev@gmail.com"        # ← CAMBIAR
```

**Cambia los emails por los tuyos.** Ejemplo real:

```hcl
aws_region = "us-east-1"

security_account_email    = "juanperez+awssecurity@gmail.com"
development_account_email = "juanperez+awsdev@gmail.com"
```

**Guarda el archivo** (en nano: `Ctrl+O`, luego `Enter`, luego `Ctrl+X`).

> **¿Por qué el `+` en el email?**
> Gmail tiene una feature: si tu email es `juanperez@gmail.com`, puedes
> usar `juanperez+cualquiercosa@gmail.com` y el email llega al MISMO buzón.
> AWS necesita emails ÚNICOS por cuenta, pero tú no quieres crear 3 cuentas
> de email diferentes. Con el truco del `+` usas UN solo buzón para todo.
>
> **¿No usas Gmail?** Outlook también soporta el truco del `+`.
> Si tu proveedor no lo soporta, necesitas 2 emails reales diferentes.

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

Ahora vamos a ejecutar Terraform para crear todo. Desde tu terminal:

```bash
# Navegar a la carpeta de terraform (si no estás ya ahí)
cd terraform/

# Verificar que estás en el lugar correcto
ls
# Debes ver: accounts.tf  main.tf  ous.tf  outputs.tf  terraform.tfvars  variables.tf  versions.tf
```

**5.1: Inicializar Terraform (descarga los plugins necesarios)**

```bash
terraform init
```

Debes ver al final:
```
Terraform has been successfully initialized!
```

> Si ves un error de red: verifica tu conexión a internet.
> Si ves "Incompatible Terraform version": actualiza Terraform a >= 1.10.

**5.2: Ver qué va a crear (SIEMPRE revisar antes de aplicar)**

```bash
terraform plan
```

Lee el output. Debes ver algo como:
```
Plan: 6 to add, 0 to change, 0 to destroy.

  + aws_organizations_organization.org
  + aws_organizations_organizational_unit.security
  + aws_organizations_organizational_unit.workloads
  + aws_organizations_organizational_unit.suspended
  + aws_organizations_account.security
  + aws_organizations_account.development
```

Eso significa: va a crear 1 Organization, 3 OUs y 2 cuentas. Perfecto.

> **Si ves errores aquí:**
> - `Invalid value for "security_account_email"` → no editaste terraform.tfvars con tus emails
> - `No valid credential sources` → tus credenciales AWS expiraron (`aws configure` de nuevo)
> - `AlreadyInOrganizationException` → tu cuenta ya tiene una Organization creada

**5.3: Aplicar (crear los recursos en AWS)**

```bash
terraform apply
```

Terraform te muestra el plan otra vez y pregunta:
```
Do you want to perform these actions?
  Enter a value:
```

Escribe `yes` (las 3 letras, no solo "y") y presiona Enter.

⏱️ **Tiempo: 2-5 minutos** (crear cuentas de AWS tarda un poco)

Al terminar verás:
```
Apply complete! Resources: 6 added, 0 changed, 0 destroyed.

Outputs:

assume_role_development = "aws sts assume-role --role-arn arn:aws:iam::123456789012:role/OrganizationAccountAccessRole --role-session-name admin"
assume_role_security = "aws sts assume-role --role-arn arn:aws:iam::987654321098:role/OrganizationAccountAccessRole --role-session-name admin"
development_account_id = "123456789012"
organization_id = "o-abc123defg"
ou_security_id = "ou-abc1-98765432"
ou_workloads_id = "ou-abc1-23456789"
security_account_id = "987654321098"
```

**⚠️ GUARDA ESTOS OUTPUTS.** Los vas a necesitar en las etapas 4 y 5.
Puedes verlos de nuevo cuando quieras con: `terraform output`

---

## Paso 6: Verificar que todo se creó correctamente

Ejecuta estos comandos uno por uno para confirmar:

```bash
# 1. Verificar que la Organization existe
aws organizations describe-organization --query 'Organization.Id' --output text
# ✅ Debe mostrar: o-xxxxxxxxxx

# 2. Verificar que las cuentas hijas existen
aws organizations list-accounts --query 'Accounts[].{Name:Name, Id:Id, Status:Status}' --output table
# ✅ Debe mostrar 3 cuentas:
#   - Tu cuenta original (management)
#   - "security" con Status ACTIVE
#   - "development" con Status ACTIVE

# 3. Verificar que las OUs existen
ROOT_ID=$(aws organizations list-roots --query 'Roots[0].Id' --output text)
aws organizations list-organizational-units-for-parent --parent-id $ROOT_ID \
  --query 'OrganizationalUnits[].{Name:Name, Id:Id}' --output table
# ✅ Debe mostrar: Security, Workloads, Suspended
```

> **Si alguna cuenta tiene Status "IN_PROGRESS":** AWS todavía está creando la
> cuenta. Espera 2-3 minutos y vuelve a ejecutar el comando. Es normal.

---

## Paso 7: Entender cómo acceder a las cuentas hijas

Ahora tienes 3 cuentas AWS pero solo puedes loguearte directamente a la
management account (la original). Para acceder a las otras necesitas "asumir
un rol" — es como decir "quiero actuar como admin de la cuenta development".

**El concepto es así:**
```
Tú (logueado en management account)
  │
  ├── "Quiero acceder a development"
  │   → Asumes el rol OrganizationAccountAccessRole en esa cuenta
  │   → Ahora tus comandos se ejecutan COMO SI estuvieras en development
  │
  └── "Quiero volver a management"
      → Quitas las credenciales temporales
      → Vuelves a ser tu usuario original
```

**Cómo hacerlo (paso a paso):**

```bash
# 1. Obtener los Account IDs (Terraform te los dio en el paso 5)
terraform output development_account_id
# Ejemplo: "123456789012"

terraform output security_account_id
# Ejemplo: "987654321098"

# 2. Asumir el rol en la cuenta development
# (copia el Account ID del paso anterior)
aws sts assume-role \
  --role-arn arn:aws:iam::123456789012:role/OrganizationAccountAccessRole \
  --role-session-name admin-session
```

El comando devuelve credenciales temporales (AccessKeyId, SecretAccessKey, SessionToken).
Para usarlas:

```bash
# 3. Exportar las credenciales (reemplaza con los valores que te dio el comando)
export AWS_ACCESS_KEY_ID="ASIAxxxxxxxx"
export AWS_SECRET_ACCESS_KEY="xxxxxxxx"
export AWS_SESSION_TOKEN="xxxxxxxx"

# 4. Verificar que estás "dentro" de development
aws sts get-caller-identity
# Debe mostrar el Account 123456789012 (development, no management)

# 5. Cuando quieras volver a tu cuenta original:
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
aws sts get-caller-identity
# Ahora muestra tu management account de nuevo
```

> **Esto es temporal y engorroso.** En la etapa 3 (próximamente) se configura
> IAM Identity Center (SSO) para acceder con un solo click desde el navegador.

---

## ✅ Etapa 1 completada

Ahora tienes:
- ✅ AWS Organization creada
- ✅ 3 OUs: Security, Workloads, Suspended
- ✅ Cuenta `security` en la OU Security
- ✅ Cuenta `development` en la OU Workloads
- ✅ Servicios de AWS habilitados a nivel org (CloudTrail, GuardDuty, SSO, etc.)

**Siguiente paso:** Ve a `../04-scps-guardrails/README.md` para crear los guardrails
que protegen tu billetera.

---

## Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| `AlreadyInOrganizationException` | Tu cuenta ya tiene Organization | Importar con `terraform import` |
| `ConstraintViolationException` | Email ya usado en otra cuenta AWS | Usar otro email |
| `TooManyRequestsException` | Creaste muchas cuentas muy rápido | Esperar 1 hora y reintentar |
| `ACCOUNT_CREATION_FAILED` | Email inválido o ya existe | Verificar el email |
