# Etapa 4: SCPs & Guardrails

## Qué vamos a hacer

Crear Service Control Policies (SCPs) que restringen qué pueden hacer las cuentas hijas.
Esto es la parte más poderosa de Organizations: ni siquiera un admin dentro de una cuenta
puede saltarse un SCP.

---

## Antes de empezar

**Prerequisito:** Etapa 1 completada (Organization + OUs creadas)

---

## Paso 1: Entender SCPs

**¿Qué es un SCP?**

Un SCP es una política que se aplica a una OU o cuenta y LIMITA qué acciones
se pueden hacer, sin importar qué permisos tenga el usuario.

```
IAM Policy (dentro de la cuenta):  "Puedes hacer TODO"
SCP (desde la Organization):       "NO puedes crear instancias > xlarge"

Resultado: El usuario NO puede crear instancias > xlarge
           (el SCP gana siempre)
```

**Analogía:** IAM es como darle llaves a alguien. SCP es como poner candados
en ciertas puertas. Aunque tengas la llave, si hay candado no entras.

---

## Paso 2: SCPs que vamos a crear

| SCP | Qué bloquea | Aplicado a |
|-----|-------------|-----------|
| `deny-unused-regions` | Usar cualquier región que no sea us-east-1 | OU Workloads |
| `deny-expensive-instances` | Crear EC2 > xlarge, GPUs, metal | OU Workloads |
| `protect-security-services` | Apagar CloudTrail, GuardDuty, Config | Todas las OUs |
| `deny-leave-organization` | Que una cuenta se salga de la org | Todas las OUs |

---

## Paso 3: Revisar los SCPs

Abre `terraform/scps.tf` y lee cada SCP. Ejemplo del más importante:

```hcl
# Bloquear instancias caras
resource "aws_organizations_policy" "deny_expensive_instances" {
  content = jsonencode({
    Statement = [{
      Effect    = "Deny"
      Action    = ["ec2:RunInstances"]
      Resource  = ["arn:aws:ec2:*:*:instance/*"]
      Condition = {
        "ForAnyValue:StringLike" = {
          "ec2:InstanceType" = [
            "*.2xlarge", "*.4xlarge", "*.8xlarge",  # Instancias grandes
            "p*.*", "g*.*",                          # GPUs ($$$)
            "*.metal",                               # Bare metal ($$$)
          ]
        }
      }
    }]
  })
}
```

> **🏆 Buena práctica: SCPs como "deny list" (bloquear lo peligroso).**
>
> Hay dos enfoques:
> - **Allow list:** "Solo puedes hacer X, Y, Z" (muy restrictivo, difícil de mantener)
> - **Deny list:** "Puedes hacer todo EXCEPTO A, B, C" (más flexible)
>
> Para labs personales, deny list es mejor. Bloqueas lo caro/peligroso
> y dejas libertad para experimentar con todo lo demás.

---

## Paso 4: Aplicar

```bash
cd terraform/

# Necesitas los IDs de las OUs (outputs de etapa 1)
# Editar terraform.tfvars con los IDs

terraform init
terraform plan
terraform apply
```

---

## Paso 5: Probar que funcionan

Desde la cuenta development, intenta crear una instancia cara:

```bash
# Asumir rol en la cuenta development
# (o usar SSO si ya configuraste etapa 3)

aws ec2 run-instances \
  --instance-type p4d.24xlarge \
  --image-id ami-12345 \
  --region us-east-1

# Debe fallar con: "You don't have permission" (el SCP lo bloqueó)
```

Intenta usar otra región:
```bash
aws ec2 describe-instances --region eu-west-1
# Debe fallar: "Access Denied" (SCP de regiones)
```

---

## ✅ Etapa 4 completada

Ahora tienes guardrails que protegen tu billetera y tu seguridad:
- ✅ Nadie puede gastar en regiones que no usas
- ✅ Nadie puede crear instancias carísimas por accidente
- ✅ Nadie puede apagar los servicios de seguridad
- ✅ Ninguna cuenta puede salirse de la organización
