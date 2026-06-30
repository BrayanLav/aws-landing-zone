# Etapa 1: Crear la Organization y Cuentas

## Qué vamos a hacer

Crear una AWS Organization desde la consola web. Al terminar vas a tener
tu cuenta organizada en carpetas (OUs) con 2 cuentas hijas: `security` y `development`.

**Todo se hace desde el navegador.** No necesitas terminal ni herramientas instaladas.

---

## Antes de empezar

### Emails que necesitas preparar

Cada cuenta AWS necesita un email **único**. Usa el truco de Gmail:

| Cuenta | Email sugerido | Explicación |
|--------|---------------|-------------|
| security | `tucorreo+awssecurity@gmail.com` | Para logs y monitoreo |
| development | `tucorreo+awsdev@gmail.com` | Para tus labs |

> **¿Cómo funciona el truco del `+`?**
> Si tu email es `brayan@gmail.com`, puedes usar `brayan+loquesea@gmail.com`
> y todos los emails llegan al MISMO buzón. Gmail ignora todo después del `+`.
> AWS lo ve como un email diferente (perfecto para crear cuentas).

### Verificar que tienes acceso de admin

1. Abre: https://console.aws.amazon.com/
2. Inicia sesión con tu cuenta
3. Arriba a la derecha verás tu nombre de usuario
4. Si puedes ver el billing (Facturación), tienes suficientes permisos

---

## Paso 1: Abrir AWS Organizations

1. En la consola de AWS, en la **barra de búsqueda** de arriba, escribe: `Organizations`
2. Click en **AWS Organizations** (el primer resultado)
3. Verás una de estas dos cosas:
   - **"Create an organization"** → tu cuenta no tiene Organization (lo normal). Continúa al paso 2.
   - Una pantalla con tu cuenta listada → ya tienes Organization creada. Salta al paso 3.

---

## Paso 2: Crear la Organization

1. Click en el botón **"Create an organization"**
2. AWS te pregunta qué features quieres:
   - Selecciona **"Create an organization with all features enabled"**
   - (La otra opción es "consolidated billing only" que es limitada)
3. Click en **"Create organization"**

**¿Qué acabas de hacer?**
- Tu cuenta actual se convirtió en la **management account** (la que controla todo)
- Se creó una Organization vacía con tu cuenta dentro
- Ahora puedes crear cuentas hijas y aplicar políticas

> ⚠️ **Punto de no retorno:** Tu cuenta ahora es la management account.
> Esto no se deshace fácilmente. Para labs personales está perfecto.

---

## Paso 3: Habilitar los tipos de políticas

Necesitamos habilitar SCPs (Service Control Policies) y Tag Policies.

1. En el panel izquierdo, click en **"Policies"**
2. Verás una lista de tipos de políticas. Habilita estos dos:

**Para SCPs:**
1. Click en **"Service control policies"**
2. Click en el botón **"Enable service control policies"**
3. Confirmar

**Para Tag Policies:**
1. Volver a "Policies" (panel izquierdo)
2. Click en **"Tag policies"**
3. Click en el botón **"Enable tag policies"**
4. Confirmar

> **¿Qué son SCPs?** Políticas que LIMITAN qué pueden hacer las cuentas hijas.
> Las creamos en la etapa 2.
>
> **¿Qué son Tag Policies?** Obligan a poner etiquetas en los recursos.
> Las creamos en la etapa 3.

---

## Paso 4: Crear las Organizational Units (OUs)

Las OUs son "carpetas" para organizar tus cuentas. Vamos a crear 3:

1. En el panel izquierdo, click en **"AWS accounts"**
2. Verás tu cuenta listada bajo "Root"
3. Selecciona **"Root"** (el checkbox al lado)
4. Click en **"Actions"** → **"Organizational unit"** → **"Create new"**

**Crear OU "Security":**
1. Name: `Security`
2. Click **"Create organizational unit"**

**Crear OU "Workloads":**
1. De nuevo: seleccionar "Root" → Actions → Organizational unit → Create new
2. Name: `Workloads`
3. Click **"Create organizational unit"**

**Crear OU "Suspended":**
1. De nuevo: seleccionar "Root" → Actions → Organizational unit → Create new
2. Name: `Suspended`
3. Click **"Create organizational unit"**

**Verificar:** Ahora bajo "Root" debes ver tus 3 OUs listadas:
```
Root
├── Security
├── Workloads
└── Suspended
```

> **¿Para qué "Suspended"?** Cuando quieras cerrar una cuenta en el futuro,
> la mueves ahí. Le pones un SCP que bloquea TODO y esperas 90 días a que
> AWS la cierre. Es una buena práctica tener esta OU lista.

---

## Paso 5: Crear la cuenta "security"

1. En el panel izquierdo, click en **"AWS accounts"**
2. Click en el botón **"Add an AWS account"**
3. Selecciona **"Create an AWS account"** (no "Invite")
4. Llena el formulario:
   - **AWS account name:** `security`
   - **Email address:** `tucorreo+awssecurity@gmail.com` (tu email real con el +)
   - **IAM role name:** dejar el default `OrganizationAccountAccessRole`
5. Click **"Create AWS account"**

⏱️ **Espera ~1-2 minutos.** La cuenta se crea en background.

6. Refresca la página (F5). El status debe cambiar de "IN PROGRESS" a **"ACTIVE"**.

> **¿Qué es el IAM role name?**
> AWS crea un rol en la cuenta nueva que permite a la management account
> acceder como admin. Es como una "puerta trasera" de emergencia.
> El nombre default (`OrganizationAccountAccessRole`) está bien.

---

## Paso 6: Crear la cuenta "development"

Repite el proceso:

1. Click en **"Add an AWS account"**
2. Selecciona **"Create an AWS account"**
3. Formulario:
   - **AWS account name:** `development`
   - **Email address:** `tucorreo+awsdev@gmail.com` (otro email con +)
   - **IAM role name:** dejar el default
4. Click **"Create AWS account"**
5. Esperar ~1-2 minutos y refrescar hasta ver "ACTIVE"

---

## Paso 7: Mover las cuentas a sus OUs

Ahora las 2 cuentas están en "Root" (sueltas). Hay que moverlas a sus OUs:

**Mover "security" a la OU Security:**
1. En la lista de cuentas, selecciona el checkbox de **"security"**
2. Click en **"Actions"** → **"Move"**
3. Selecciona la OU destino: **"Security"**
4. Click **"Move AWS account"**

**Mover "development" a la OU Workloads:**
1. Selecciona el checkbox de **"development"**
2. Click en **"Actions"** → **"Move"**
3. Selecciona la OU destino: **"Workloads"**
4. Click **"Move AWS account"**

**Verificar:** La estructura debe verse así:
```
Root
├── Security
│   └── security (cuenta)
├── Workloads
│   └── development (cuenta)
└── Suspended
    └── (vacía)
```

> Para ver esta estructura en la consola:
> Click en "Root", luego click en cada OU para ver qué cuentas tiene dentro.

---

## Paso 8: Verificar desde la terminal (opcional)

Si quieres verificar con AWS CLI que todo se creó bien:

```bash
# Listar cuentas
aws organizations list-accounts --query 'Accounts[].{Name:Name,Id:Id,Status:Status}' --output table

# Debe mostrar:
# |  development  |  123456789012  |  ACTIVE  |
# |  security     |  987654321098  |  ACTIVE  |
# |  tu-cuenta    |  111222333444  |  ACTIVE  |
```

---

## Paso 9: Anotar los Account IDs (los necesitas después)

En la consola, en la página de "AWS accounts", cada cuenta tiene un **Account ID**
(número de 12 dígitos). Anótalos:

| Cuenta | Account ID | OU |
|--------|-----------|-----|
| management (tu cuenta) | ____________ | Root |
| security | ____________ | Security |
| development | ____________ | Workloads |

> Los Account IDs de las cuentas hijas los necesitas en las etapas 2 y 3
> para crear budgets específicos por cuenta.

También anota los **OU IDs** (los necesitas para adjuntar SCPs):
1. Click en cada OU (Security, Workloads)
2. En la página de la OU, arriba verás el **OU ID** (formato: `ou-xxxx-xxxxxxxx`)

| OU | OU ID |
|----|-------|
| Security | ____________ |
| Workloads | ____________ |

---

## ✅ Etapa 1 completada

Ahora tienes:
- ✅ AWS Organization creada con todas las features
- ✅ SCPs y Tag Policies habilitadas
- ✅ 3 OUs: Security, Workloads, Suspended
- ✅ Cuenta `security` dentro de la OU Security
- ✅ Cuenta `development` dentro de la OU Workloads

**Siguiente paso:** Ve a `../04-scps-guardrails/README.md` para crear los guardrails.

---

## ¿Cómo accedo a las cuentas hijas?

Por ahora, la forma más fácil es desde la consola:

1. Arriba a la derecha, click en tu nombre de usuario
2. Click en **"Switch role"**
3. Llenar:
   - **Account:** el Account ID de la cuenta (ej: 123456789012)
   - **Role:** `OrganizationAccountAccessRole`
   - **Display Name:** `development` (o el nombre que quieras)
   - **Color:** elige uno (para identificar visualmente en qué cuenta estás)
4. Click **"Switch Role"**

Ahora estás "dentro" de la cuenta development. La barra de arriba cambia de color
para que sepas que estás en otra cuenta.

Para volver: click en tu nombre → **"Back to [tu cuenta]"**

---

## Errores comunes

| Error | Causa | Solución |
|-------|-------|----------|
| "You already have an organization" | Ya creaste Organization antes | Usar la existente (paso 3 en adelante) |
| Email ya usado | Ese email tiene otra cuenta AWS | Usar otro alias (+otro-nombre) |
| Cuenta queda en "IN PROGRESS" mucho tiempo | AWS está procesando | Esperar 5 min y refrescar. Si no cambia en 10 min, contactar soporte |
| No puedo habilitar SCPs | No tengo "all features" | Recrear la org con all features (o actualizar) |
| "Switch Role" no funciona | Nombre del rol incorrecto | Debe ser exactamente `OrganizationAccountAccessRole` |
