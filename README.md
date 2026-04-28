# 🥖 Padaria da Vovó — App de Gestão

App Flutter para gestão de pedidos e geração de notas em PDF.

---

## Pré-requisitos

- Flutter 3.19+
- Conta no [Firebase](https://console.firebase.google.com)
- `flutterfire_cli` instalado: `dart pub global activate flutterfire_cli`

---

## Setup Firebase

### 1. Criar projeto no Firebase Console
- Acesse https://console.firebase.google.com
- Clique em "Adicionar projeto"
- Nome: `padaria-vovo` (ou qualquer nome)

### 2. Habilitar serviços
No painel do projeto:
- **Authentication** → Ativar → Método: **Anônimo** ✅
- **Firestore Database** → Criar banco → Modo produção
- Regras do Firestore (para início):
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 3. Conectar o app
Na raiz do projeto:
```bash
flutterfire configure
```
Selecione o projeto criado. Isso gera o arquivo `lib/firebase_options.dart` automaticamente.

---

## Instalação

```bash
# Instalar dependências
flutter pub get

# Adicionar logo da padaria (opcional)
# Coloque o arquivo em: assets/logo.png

# Rodar em modo debug
flutter run

# Gerar APK para instalar no celular da vovó
flutter build apk --release
# APK gerado em: build/app/outputs/flutter-apk/app-release.apk
```

---

## Estrutura do projeto

```
lib/
├── main.dart                  # Entrada + roteamento de auth
├── firebase_options.dart      # Gerado pelo flutterfire (não editar)
├── theme/
│   └── app_theme.dart         # Cores e estilos globais
├── models/
│   └── models.dart            # Cliente, Produto, Pedido, ItemPedido
├── services/
│   ├── auth_service.dart      # Login por PIN + Firebase Anonymous
│   ├── firestore_service.dart # CRUD de clientes, produtos e pedidos
│   └── pdf_service.dart       # Geração do PDF e compartilhamento
└── screens/
    ├── login_screen.dart      # Tela de PIN
    ├── home_screen.dart       # Navegação principal
    ├── pedidos_screen.dart    # Lista de pedidos + detalhes
    ├── novo_pedido_screen.dart# Criar pedido + gerar nota
    ├── clientes_screen.dart   # CRUD de clientes
    └── produtos_screen.dart   # CRUD de produtos
```

---

## Como usar

### Primeiro acesso
- PIN padrão: **1234**
- Vá em Configurações para alterar o PIN

### Fluxo principal
1. Cadastre os **clientes** (mercados, lojas, particulares)
2. Cadastre os **produtos** (pão francês, bolo, etc.) com preço padrão
3. Ao fazer um pedido: selecione o cliente → adicione os pães → ajuste qtd/preço → **Salvar e gerar nota**
4. O PDF abre automaticamente — compartilhe pelo **WhatsApp** ou salve no celular

### Na nota gerada consta:
- Logo/nome da padaria
- Nº da nota + data
- Nome e endereço do cliente
- Lista de itens com quantidade, preço unitário e subtotal
- Total geral
- Observação (se houver)

---

## Próximos passos (fase 2)

- [ ] Portal web para clientes fazerem pedidos (Flutter Web ou PWA)
- [ ] Relatório de faturamento por período
- [ ] Notificação de novo pedido
- [ ] Múltiplos usuários com papéis (gerente/entregador)
