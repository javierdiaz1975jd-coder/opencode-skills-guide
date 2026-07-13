---
name: pdf-to-web
description: "Use when the user wants to summarize a PDF and publish it as a website. Use ONLY when explicitly asked to process a PDF and deploy the summary online."
---

# PDF to Web

Automatiza el resumen de un PDF y lo publica como pagina web en Cloudflare Pages.

## Flujo de trabajo

1. Recibir la ruta del archivo PDF
2. Extraer el texto del PDF
3. Generar un resumen estructurado
4. Crear un sitio HTML con el resumen
5. Desplegar en Cloudflare Pages

## Paso 1: Extraer texto del PDF

Usar `pdftotext` (poppler-utils) o Python con `PyPDF2`:

```bash
# Opcion con pdftotext
pdftotext input.pdf output.txt

# Opcion con Python
python -c "
import sys
try:
    from PyPDF2 import PdfReader
    reader = PdfReader(sys.argv[1])
    for page in reader.pages:
        print(page.extract_text())
except ImportError:
    import subprocess
    subprocess.run(['pip', 'install', 'PyPDF2'], check=True)
    from PyPDF2 import PdfReader
    reader = PdfReader(sys.argv[1])
    for page in reader.pages:
        print(page.extract_text())
" input.pdf > output.txt
```

## Paso 2: Generar resumen

Crear un resumen que incluya:
- Titulo del documento
- Resumen ejecutivo (3-5 parrafos)
- Puntos clave (lista con viñetas)
- Conclusiones

Usar un lenguaje claro y conciso. Mantener la informacion esencial.

## Paso 3: Crear sitio HTML

Crear `site/index.html` con este formato:

```html
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Resumen: [Titulo del PDF]</title>
    <style>
        * { margin: 0; padding: 0; box-sizing: border-box; }
        body { font-family: 'Segoe UI', system-ui, sans-serif; line-height: 1.6; color: #e0e0e0; background: #0d1117; }
        .container { max-width: 800px; margin: 0 auto; padding: 2rem; }
        header { padding: 2rem 0; border-bottom: 1px solid #30363d; margin-bottom: 2rem; }
        h1 { color: #58a6ff; font-size: 2rem; margin-bottom: 0.5rem; }
        h2 { color: #58a6ff; margin: 2rem 0 1rem; font-size: 1.3rem; }
        p { margin-bottom: 1rem; color: #c9d1d9; }
        ul { margin: 0.5rem 0 1rem 1.5rem; color: #c9d1d9; }
        li { margin-bottom: 0.4rem; }
        .badge { display: inline-block; background: #238636; color: white; padding: 2px 8px; border-radius: 12px; font-size: 0.75rem; }
        footer { margin-top: 3rem; padding-top: 1rem; border-top: 1px solid #30363d; color: #8b949e; font-size: 0.85rem; }
    </style>
</head>
<body>
    <div class="container">
        <header>
            <h1>Resumen: [Titulo]</h1>
            <p><span class="badge">PDF</span> Generado automaticamente</p>
        </header>
        <section>
            <h2>Resumen Ejecutivo</h2>
            [CONTENIDO_RESUMEN]
        </section>
        <section>
            <h2>Puntos Clave</h2>
            <ul>[LISTA_PUNTOS]</ul>
        </section>
        <section>
            <h2>Conclusiones</h2>
            [CONCLUSIONES]
        </section>
        <footer>
            <p>Generado por OpenCode - pdf-to-web skill</p>
        </footer>
    </div>
</body>
</html>
```

## Paso 4: Desplegar en Cloudflare Pages

Usar la API de Cloudflare Pages. Requiere las variables de entorno:
- `CLOUDFLARE_API_TOKEN`
- `CLOUDFLARE_ACCOUNT_ID` (obtener de la API)

### 4.1 Obtener Account ID

```bash
curl -s -X GET "https://api.cloudflare.com/client/v4/accounts" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  -H "Content-Type: application/json"
```

### 4.2 Crear proyecto Pages (si no existe)

```bash
curl -s -X POST "https://api.cloudflare.com/client/v4/accounts/{ACCOUNT_ID}/pages/projects" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"name":"nombre-proyecto","production_branch":"main"}'
```

### 4.3 Calcular hash SHA1 del archivo

```bash
HASH=$(sha1sum site/index.html | cut -d' ' -f1)
```

### 4.4 Desplegar

```bash
curl -s -X POST "https://api.cloudflare.com/client/v4/accounts/{ACCOUNT_ID}/pages/projects/{PROJECT_NAME}/deployments" \
  -H "Authorization: Bearer $CLOUDFLARE_API_TOKEN" \
  -F "manifest={\"/\":\"$HASH\"}" \
  -F "index.html=@site/index.html;type=text/html"
```

## Notas importantes

- El archivo `.env` en la raiz del proyecto contiene las credenciales necesarias
- Usar `curl.exe` en Windows (no `curl` de PowerShell)
- El manifesto debe ser JSON valido con hash SHA1 en minusculas
- Los nombres de proyecto en Pages son unicos globalmente
- Si el proyecto ya existe, usar el nombre existente o crear uno nuevo con sufijo
