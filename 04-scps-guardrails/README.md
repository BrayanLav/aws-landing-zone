# Etapa 4: SCPs & Guardrails

## Qué vamos a hacer

Crear Service Control Policies (SCPs) que restringen qué pueden hacer las cuentas hijas.
Esto es la parte más poderosa de Organizations: ni siquiera un admin dentro de una cuenta
puede saltarse un SCP.

Al terminar esta etapa, tu cuenta `development` no podrá:
- Crear instancias EC2 caras (GPUs, metal, 2xlarge+)
- Usar regiones que no sean us-east-1
- Apagar CloudTrail ni GuardDuty
- Salirse de la Organization

---

## Antes de empezar

**Prerequisito:** Etapa 1 completada (Organization + OUs creadas).

Abre tu terminal y verifica:

```bash
# 1. Verificar que la Organization existe
aws organizations describe-organization --query 'Organization.Id' --output text
# ✅ Debe mostrar algo como: o-abc123defg
# ❌ Si da error "AWSOrganizationsNotInUseException", la etapa 1 no está hecha

# 2. Verificar que tienes Terraform instalado
terraform --version
# ✅ Debe mostrar: Terraform v1.10.x o superior

# 3. Verificar que estás en la carpeta correcta del proyecto
# Si clonaste el repo, navega hasta él:
pwd
# Deberías estar en algún lugar como: /home/tu-usuario/aws-landing-zone
# (o donde sea que clonaste el repo)
```

---

## Paso 1: Entender qué es un SCP (concepto)

**¿Qué es un SCP?**

Un SCP (Service Control Policy) es una política que se aplica desde AWS Organizations
a una OU (carpeta de cuentas) y LIMITA qué acciones pueden hacer las cuentas dentro
de esa OU. Lo más importante: **un SCP gana siempre sobre IAM**.

```
Ejemplo:

  DENTRO de la cuenta development:
    IAM Policy del usuario admin: "Puedes hacer TODO en EC2"
  
  DESDE la Organization (SCP aplicado a OU Workloads):
    "NO puedes crear instancias tipo p4d.24xlarge"

  RESULTADO FINAL:
    El admin de development NO puede crear p4d.24xlarge
    → El SCP gana siempre, sin importar los permisos IAM
```

**Analogía para entenderlo mejor:**

Imagina un edificio de oficinas:
- **IAM** = las llaves que te dan para entrar a salas del edificio
- **SCP** = candados extra que pone el dueño del edificio en ciertas puertas

Aunque tengas la llave (IAM dice "puedes"), si la puerta tiene candado (SCP dice "no"),
no puedes entrar. El dueño del edificio (management account) controla los candados.

**¿Por qué necesitas SCPs?**

Sin SCPs, si alguien compromete la cuenta development (o tú cometes un error),
podría crear 10 instancias GPU a $30/hora y en un fin de semana te llega una
factura de $1,440. Con el SCP, eso es IMPOSIBLE sin importar qué permisos tenga.

---

## Paso 2: Los 4 SCPs que vamos a crear

| # | Nombre | Qué bloquea | Se aplica a | Por qué |
|---|--------|-------------|-------------|---------|
| 1 | `deny-unused-regions` | Usar cualquier región que no sea us-east-1 | OU Workloads | Evitar costos sorpresa en regiones que no monitoreas |
| 2 | `deny-expensive-instances` | EC2 > xlarge, GPUs, metal | OU Workloads | Proteger tu billetera |
| 3 | `protect-security-services` | Apagar CloudTrail, GuardDuty, Config | Todas las OUs | Nadie debe poder apagar el monitoreo de seguridad |
| 4 | `deny-leave-organization` | Que una cuenta se salga de la org | Todas las OUs | Una cuenta fuera de la org pierde todos los controles |

---

## Paso 3: Navegar a la carpeta correcta

Desde tu terminal, navega a la carpeta de esta etapa:

```bash
# Si estás en la raíz del proyecto aws-landing-zone:
cd 04-scps-guardrails/terraform/

# Verificar que estás en el lugar correcto
ls
# Debes ver estos archivos:
#   main.tf
#   scps.tf
#   variables.tf
#   terraform.tfvars
```

> **Si ves "No such file or directory":** Probablemente estás en la carpeta
> equivocada. Vuelve a la raíz del proyecto con `cd ~/aws-landing-zone`
> (o donde lo hayas clonado) y luego `cd 04-scps-guardrails/terraform/`.

---

## Paso 4: Obtener los IDs de las OUs (necesarios para los SCPs)

Los SCPs se "adjuntan" a una OU. Para eso necesitas el ID de cada OU.
Estos IDs los creó Terraform en la etapa 1.

**Opción A: Si el state de la etapa 1 está disponible (lo más fácil):**

```bash
# Ir temporalmente a la carpeta de la etapa 1
cd ../../01-organization/terraform/

# Pedir los outputs (valores que Terraform guardó al crear los recursos)
terraform output ou_workloads_id
# Ejemplo de resultado: "ou-abc1-23456789"

terraform output ou_security_id
# Ejemplo de resultado: "ou-abc1-98765432"

# COPIA ESTOS VALORES, los necesitas en el siguiente paso
# Volver a la carpeta de SCPs
cd ../../04-scps-guardrails/terraform/
```

**Opción B: Si no tienes el state (lo borraste o estás en otra PC):**

```bash
# Obtener el ID del root de la Organization
ROOT_ID=$(aws organizations list-roots --query 'Roots[0].Id' --output text)
echo "Root ID: $ROOT_ID"

# Listar las OUs bajo el root
aws organizations list-organizational-units-for-parent --parent-id $ROOT_ID
# Busca los que se llaman "Security" y "Workloads"
# Anota sus "Id" (formato: ou-xxxx-xxxxxxxx)
```

---

## Paso 5: Editar el archivo terraform.tfvars

Ahora necesitas poner los IDs de las OUs en el archivo de configuración.
Abre `terraform.tfvars` con tu editor favorito:

```bash
# Con nano (el más fácil para principiantes):
nano terraform.tfvars

# O con VS Code:
code terraform.tfvars

# O con vim:
vim terraform.tfvars
```

El archivo debe quedar así (reemplaza los valores con los tuyos):

```hcl
ou_workloads_id = "ou-abc1-23456789"  # ← PEGAR tu valor real del paso 4
ou_security_id  = "ou-abc1-98765432"  # ← PEGAR tu valor real del paso 4
```

**Guarda el archivo** (en nano: `Ctrl+O`, luego `Enter`, luego `Ctrl+X`).

> **¿Cómo sé que mis valores son correctos?**
> - Los IDs de OU siempre empiezan con `ou-`
> - Tienen el formato: `ou-xxxx-xxxxxxxx` (4 chars + guión + 8 chars)
> - Si pegas algo que no tiene este formato, Terraform va a fallar en el plan

---

## Paso 6: Inicializar Terraform

```bash
# Asegúrate de estar en: aws-landing-zone/04-scps-guardrails/terraform/
pwd
# Debe mostrar algo terminado en: 04-scps-guardrails/terraform

# Inicializar (descarga el provider de AWS)
terraform init
```

Debes ver al final:
```
Terraform has been successfully initialized!
```

Si ves un error:
- `Error: Failed to query available provider packages` → sin internet
- `Error: Incompatible Terraform version` → actualiza Terraform a >= 1.10

---

## Paso 7: Ver el plan (qué va a crear)

```bash
terraform plan
```

**Lee el output cuidadosamente.** Debes ver algo como:

```
Plan: 10 to add, 0 to change, 0 to destroy.

  + aws_organizations_policy.deny_unused_regions
  + aws_organizations_policy.deny_expensive_instances
  + aws_organizations_policy.protect_security_services
  + aws_organizations_policy.deny_leave_org
  + aws_organizations_policy_attachment.deny_regions_workloads
  + aws_organizations_policy_attachment.deny_expensive_workloads
  + aws_organizations_policy_attachment.protect_security_all
  + aws_organizations_policy_attachment.protect_security_sec
  + aws_organizations_policy_attachment.deny_leave_workloads
  + aws_organizations_policy_attachment.deny_leave_security
```

Son 4 políticas + 6 attachments (una política puede estar adjunta a varias OUs).

> **Si ves errores aquí:**
> - `Invalid value for variable` → los IDs de las OUs están mal en terraform.tfvars
> - `Error: No valid credential sources found` → tus credenciales AWS expiraron

---

## Paso 8: Aplicar (crear los SCPs en AWS)

```bash
terraform apply
```

Terraform te muestra el plan otra vez y pregunta:
```
Do you want to perform these actions?
  Enter a value: 
```

Escribe `yes` (las 3 letras completas, no solo "y") y presiona Enter.

⏱️ **Tiempo: ~30 segundos** (las políticas se crean instantáneamente)

Al terminar verás:
```
Apply complete! Resources: 10 added, 0 changed, 0 destroyed.
```

---

## Paso 9: Verificar que los SCPs existen

```bash
# Listar todas las políticas de tipo SCP en tu Organization
aws organizations list-policies --filter SERVICE_CONTROL_POLICY

# Debes ver tus 4 políticas: deny-unused-regions, deny-expensive-instances, etc.
```

También puedes verlo en la consola web de AWS:
1. Ir a: https://console.aws.amazon.com/organizations/
2. Click en "Policies" en el menú izquierdo
3. Click en "Service control policies"
4. Debes ver tus 4 políticas listadas

---

## Paso 10: Probar que los SCPs funcionan (opcional pero satisfactorio)

Para probar de verdad, necesitas ejecutar un comando DESDE la cuenta development.
Hay dos formas:

**Forma 1: Asumir el rol de la cuenta development (desde tu terminal actual)**

```bash
# Primero, obtener el Account ID de development
DEV_ACCOUNT_ID=$(aws organizations list-accounts \
  --query 'Accounts[?Name==`development`].Id' --output text)
echo "Development Account ID: $DEV_ACCOUNT_ID"

# Asumir el rol de admin en esa cuenta
CREDS=$(aws sts assume-role \
  --role-arn "arn:aws:iam::${DEV_ACCOUNT_ID}:role/OrganizationAccountAccessRole" \
  --role-session-name "test-scp" \
  --output json)

# Configurar las credenciales temporales
export AWS_ACCESS_KEY_ID=$(echo $CREDS | python3 -c "import sys,json; print(json.load(sys.stdin)['Credentials']['AccessKeyId'])")
export AWS_SECRET_ACCESS_KEY=$(echo $CREDS | python3 -c "import sys,json; print(json.load(sys.stdin)['Credentials']['SecretAccessKey'])")
export AWS_SESSION_TOKEN=$(echo $CREDS | python3 -c "import sys,json; print(json.load(sys.stdin)['Credentials']['SessionToken'])")

# Verificar que estás "dentro" de la cuenta development
aws sts get-caller-identity
# Debe mostrar el Account ID de development (no el de tu management account)
```

**Ahora prueba los SCPs:**

```bash
# TEST 1: Intentar usar otra región (debe FALLAR)
aws ec2 describe-instances --region eu-west-1
# ❌ Esperado: "An error occurred (UnauthorizedOperation)"
# ✅ ¡El SCP de regiones funciona!

# TEST 2: Intentar crear una instancia cara (debe FALLAR)
aws ec2 run-instances \
  --instance-type p4d.24xlarge \
  --image-id ami-0abcdef1234567890 \
  --region us-east-1 \
  --dry-run
# ❌ Esperado: "UnauthorizedOperation" (el --dry-run no crea nada real)
# ✅ ¡El SCP de instancias caras funciona!

# TEST 3: Intentar algo permitido (debe FUNCIONAR)
aws ec2 describe-instances --region us-east-1
# ✅ Esperado: funciona normal (lista vacía porque no hay instancias)
```

**Cuando termines de probar, limpia las credenciales temporales:**

```bash
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN

# Verificar que volviste a tu management account
aws sts get-caller-identity
# Debe mostrar tu Account ID original (management account)
```

**Forma 2: Usar la consola web (más visual)**

1. Ir a: https://console.aws.amazon.com/organizations/
2. Click en la cuenta "development"
3. Click en "Sign in as root" (o usar switch role)
4. Intentar ir a EC2 en la región eu-west-1
5. Debería darte error de permisos

---

## ✅ Etapa 4 completada

Ahora tienes guardrails que protegen tu billetera y tu seguridad:
- ✅ Nadie en `development` puede gastar en regiones que no usas
- ✅ Nadie en `development` puede crear instancias carísimas por accidente
- ✅ Nadie en NINGUNA cuenta puede apagar los servicios de seguridad
- ✅ Ninguna cuenta puede salirse de la organización

**Siguiente paso:** Ve a `../05-finops-cost-control/README.md`

---

## Desinstalar (si quieres quitar los SCPs)

```bash
cd 04-scps-guardrails/terraform/
terraform destroy
# Escribe "yes"
```

> Esto elimina los SCPs. Las cuentas vuelven a poder hacer todo sin restricción.

---

## Errores comunes

| Error | Qué significa | Solución |
|-------|--------------|----------|
| `Invalid value for "ou_workloads_id"` | El ID de la OU está mal formado | Verificar que empieza con `ou-` y tiene el formato correcto |
| `PolicyTypeNotEnabledException` | SCPs no están habilitados en la org | Verificar que la etapa 1 tiene `enabled_policy_types = ["SERVICE_CONTROL_POLICY"]` |
| `DuplicatePolicyException` | Ya existe una política con ese nombre | Importar con `terraform import` o borrar manualmente en la consola |
| `ConstraintViolationException` | Intentaste adjuntar un SCP a la management account | Los SCPs no se aplican a la management account (es por diseño de AWS) |
| Credenciales temporales expiran | El `assume-role` dura 1 hora por defecto | Volver a ejecutar el comando `aws sts assume-role` |
