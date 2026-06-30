# Etapa 2: SCPs & Guardrails

## Qué vamos a hacer

Crear Service Control Policies (SCPs) desde la consola que restringen qué pueden
hacer las cuentas hijas. Esto protege tu billetera y tu seguridad.

Al terminar, la cuenta `development` no podrá:
- Crear instancias EC2 caras (GPUs, metal, 2xlarge+)
- Usar regiones que no sean us-east-1
- Apagar servicios de seguridad (CloudTrail, GuardDuty)

**Todo se hace desde la consola web.** No necesitas terminal.

---

## Antes de empezar

- ✅ Etapa 1 completada (Organization + OUs + cuentas creadas)
- ✅ Tener anotado el **OU ID de Workloads** (formato: `ou-xxxx-xxxxxxxx`)
- ✅ Tener anotado el **OU ID de Security** (formato: `ou-xxxx-xxxxxxxx`)

> Si no los anotaste, ve a Organizations → AWS accounts → click en la OU →
> el ID está arriba de la página.

---

## Paso 1: Entender qué es un SCP

Un SCP es una política que se aplica a una OU y LIMITA lo que las cuentas
dentro de esa OU pueden hacer. **Un SCP gana siempre sobre IAM.**

```
Ejemplo:

  DENTRO de la cuenta development:
    El admin tiene permisos de hacer TODO en EC2
  
  SCP aplicado a la OU Workloads:
    "NO puedes crear instancias tipo p4d.24xlarge"

  RESULTADO:
    El admin de development NO puede crear p4d.24xlarge
    El SCP siempre gana, sin importar los permisos del usuario
```

**Analogía:** IAM = llaves que te dan. SCP = candados que pone el dueño del edificio.
Aunque tengas la llave, si hay candado, no entras.

---

## Paso 2: Ir a Service Control Policies

1. Abre la consola de AWS
2. Busca **"Organizations"** en la barra de búsqueda
3. En el panel izquierdo, click en **"Policies"**
4. Click en **"Service control policies"**
5. Debes ver que está "Enabled" (lo habilitaste en la etapa 1)

---

## Paso 3: Crear SCP "Deny Unused Regions"

Este SCP bloquea el uso de cualquier región que no sea us-east-1.
¿Por qué? Si no monitoreas eu-west-1, un atacante podría crear recursos ahí
y no te enterarías hasta que llegue la factura.

1. Click en **"Create policy"**
2. **Policy name:** `deny-unused-regions`
3. **Description:** `Solo permite usar us-east-1. Bloquea todas las demás regiones.`
4. En el editor de políticas, **borra todo** lo que hay y pega esto:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyAllOutsideUsEast1",
      "Effect": "Deny",
      "NotAction": [
        "iam:*",
        "organizations:*",
        "route53:*",
        "budgets:*",
        "support:*",
        "sts:*",
        "cloudfront:*",
        "billing:*"
      ],
      "Resource": "*",
      "Condition": {
        "StringNotEquals": {
          "aws:RequestedRegion": ["us-east-1"]
        }
      }
    }
  ]
}
```

5. Click **"Create policy"**

> **¿Por qué "NotAction" en vez de "Action"?**
> Hay servicios globales que no tienen región (IAM, Route53, Organizations).
> Si los bloqueamos, la cuenta se rompe. `NotAction` dice: "bloquea TODO
> excepto estos servicios globales".

---

## Paso 4: Crear SCP "Deny Expensive Instances"

1. Click en **"Create policy"**
2. **Policy name:** `deny-expensive-instances`
3. **Description:** `Bloquea instancias EC2 mayores a xlarge, GPUs y metal`
4. Pegar esta política:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyLargeAndGPUInstances",
      "Effect": "Deny",
      "Action": ["ec2:RunInstances"],
      "Resource": ["arn:aws:ec2:*:*:instance/*"],
      "Condition": {
        "ForAnyValue:StringLike": {
          "ec2:InstanceType": [
            "*.2xlarge",
            "*.4xlarge",
            "*.8xlarge",
            "*.9xlarge",
            "*.10xlarge",
            "*.12xlarge",
            "*.16xlarge",
            "*.18xlarge",
            "*.24xlarge",
            "*.metal",
            "p*.*",
            "g*.*",
            "inf*.*",
            "trn*.*"
          ]
        }
      }
    }
  ]
}
```

5. Click **"Create policy"**

> **¿Qué bloquea exactamente?**
> - `*.2xlarge` y superiores: instancias grandes (caras)
> - `p*.*` y `g*.*`: instancias GPU (pueden costar $30+/hora)
> - `*.metal`: bare metal (carísimo)
> - `inf*.*` y `trn*.*`: machine learning (también carísimo)
>
> Instancias permitidas: t3.micro, t3.small, t3.medium, t3.large, t3.xlarge, etc.

---

## Paso 5: Crear SCP "Protect Security Services"

1. Click en **"Create policy"**
2. **Policy name:** `protect-security-services`
3. **Description:** `Impide desactivar CloudTrail, GuardDuty y Config`
4. Pegar esta política:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ProtectCloudTrail",
      "Effect": "Deny",
      "Action": [
        "cloudtrail:DeleteTrail",
        "cloudtrail:StopLogging",
        "cloudtrail:UpdateTrail"
      ],
      "Resource": "*"
    },
    {
      "Sid": "ProtectGuardDuty",
      "Effect": "Deny",
      "Action": [
        "guardduty:DeleteDetector",
        "guardduty:DisassociateFromMasterAccount",
        "guardduty:UpdateDetector"
      ],
      "Resource": "*"
    },
    {
      "Sid": "DenyLeaveOrganization",
      "Effect": "Deny",
      "Action": ["organizations:LeaveOrganization"],
      "Resource": "*"
    }
  ]
}
```

5. Click **"Create policy"**

> **¿Por qué bloquear "LeaveOrganization"?**
> Si una cuenta se sale de la Organization, pierde TODOS los SCPs y controles.
> Un atacante con acceso a una cuenta podría sacarla y hacer lo que quiera.

---

## Paso 6: Adjuntar los SCPs a las OUs

Los SCPs no hacen nada hasta que los "adjuntas" a una OU. Vamos a hacerlo:

**Adjuntar "deny-unused-regions" a Workloads:**
1. Click en el SCP **"deny-unused-regions"** (en la lista de SCPs)
2. Click en la pestaña **"Targets"**
3. Click en **"Attach"**
4. Selecciona la OU **"Workloads"**
5. Click **"Attach policy"**

**Adjuntar "deny-expensive-instances" a Workloads:**
1. Click en el SCP **"deny-expensive-instances"**
2. Pestaña "Targets" → "Attach" → seleccionar **"Workloads"** → "Attach policy"

**Adjuntar "protect-security-services" a Workloads Y Security:**
1. Click en el SCP **"protect-security-services"**
2. Pestaña "Targets" → "Attach" → seleccionar **"Workloads"** → "Attach policy"
3. De nuevo: "Attach" → seleccionar **"Security"** → "Attach policy"

> **¿Por qué no adjuntar a Root?**
> Si adjuntas a Root, también afecta a la management account.
> Los SCPs NO aplican a la management account de todas formas (por diseño de AWS),
> pero es más limpio adjuntar solo a las OUs específicas.

---

## Paso 7: Verificar que funcionan (probar)

Vamos a probar desde la cuenta development:

1. **Switch Role** a la cuenta development:
   - Click en tu nombre (arriba a la derecha) → "Switch role"
   - Account: (Account ID de development)
   - Role: `OrganizationAccountAccessRole`
   - Click "Switch Role"

2. **Probar bloqueo de regiones:**
   - En la barra de arriba, cambia la región a **EU (Ireland)** (`eu-west-1`)
   - Ve a EC2 → Instances → "Launch instance"
   - Intenta lanzar cualquier instancia
   - **Resultado esperado:** Error de permisos ("You are not authorized")
   - ✅ ¡El SCP de regiones funciona!

3. **Probar bloqueo de instancias caras:**
   - Cambia la región de vuelta a **US East (N. Virginia)** (`us-east-1`)
   - Ve a EC2 → "Launch instance"
   - En Instance type, selecciona `p4d.24xlarge`
   - Click "Launch instance"
   - **Resultado esperado:** Error de permisos
   - ✅ ¡El SCP de instancias caras funciona!

4. **Volver a la management account:**
   - Click en tu nombre → "Back to [tu cuenta]"

---

## ✅ Etapa 2 completada

Ahora tienes:
- ✅ SCP que bloquea regiones no autorizadas
- ✅ SCP que bloquea instancias caras (GPUs, metal, 2xlarge+)
- ✅ SCP que protege servicios de seguridad
- ✅ SCP que impide salir de la Organization
- ✅ Todo aplicado a las OUs correctas

**Siguiente paso:** Ve a `../05-finops-cost-control/README.md` para crear alertas de costos.

---

## Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| "Service control policies not enabled" | No habilitaste SCPs en etapa 1 | Ir a Policies → Service control policies → Enable |
| No puedo adjuntar a una OU | El SCP tiene errores de sintaxis | Revisar el JSON (comas, llaves, comillas) |
| "Switch Role" falla | Nombre de rol incorrecto | Debe ser exactamente `OrganizationAccountAccessRole` |
| El SCP no bloquea nada | No está adjuntado a la OU correcta | Verificar en la pestaña "Targets" del SCP |
| Me bloqueé en la management account | Imposible: SCPs no aplican a management | Verifica que estás en la cuenta correcta |
