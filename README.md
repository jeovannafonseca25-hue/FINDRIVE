# FINDRIVE

Copiloto financeiro para motoristas de aplicativo (Uber, 99, iFood):
meta reversa diária, hora líquida real, carteira de manutenção (CPK) e
turnos inteligentes.

| Pasta | O que é |
|---|---|
| `lib/` | App Flutter em **MVVM-C** (View, ViewModel, Coordinator, Factory, Server) |
| `server/` | API mock com **json-server** + **json-server-auth** (login, cadastro, dados por motorista) |
| `docs/` | Especificação funcional e contrato da API |
| `test/` | Testes de widget, de ViewModel e dos servidores remotos |

O design system fica em um repositório próprio, reutilizável em outros
projetos: [findrive-design-system](https://github.com/jeovannafonseca25-hue/findrive-design-system).

UI/UX no Figma (tokens, componentes e as 6 telas):
[FINDRIVE — UI/UX](https://www.figma.com/design/bsB96Qm9utthAQBjzQJXAl).

## Requisitos

- Flutter 3.47.x (Dart 3.13) — confira com `flutter doctor`
- Node.js 20+ (para o mock server)
- Android Studio com o plugin Flutter, e um emulador Android

## 1. Subir o mock server

```sh
cd server
npm install
npm start            # http://localhost:3000
```

- Login de teste: `carlos@findrive.dev` / `123456`
- Tudo o que o app grava fica em `server/db.json` (criado a partir de
  `db.seed.json` na primeira execução). Para voltar ao estado inicial:
  `npm run reset`.

| Método | Rota | Para quê |
|---|---|---|
| POST | `/register` | Cria motorista (`name`, `email`, `password`) e já gera veículo, meta, carteira e turno padrão |
| POST | `/login` | Devolve `accessToken` (JWT) e `user` |
| GET/PATCH | `/vehicles?userId=` | Perfil do veículo |
| GET/PATCH | `/goals?userId=` | Parâmetros da meta reversa |
| GET/POST/PATCH | `/shifts?userId=` | Turnos (iniciar, encerrar, registrar corrida) |
| GET/PATCH | `/maintenance?userId=` | Carteira de manutenção |
| GET | `/alerts?userId=` | Alertas inteligentes |
| GET | `/smartShifts?dayOfWeek=` | Mapa de calor (público) |

Rotas de dados exigem `Authorization: Bearer <token>` e cada motorista só
lê e altera os próprios registros.

## 2. Abrir no Android Studio

1. **File › Open** e escolha a pasta `FINDRIVE`.
2. Aceite o `flutter pub get` (ou rode no terminal). O design system vem
   do GitHub pela tag `v1.0.0`.
3. Suba o mock server e rode o app no emulador.

O emulador Android acessa o computador por `http://10.0.2.2:3000`; no
desktop/iOS é `http://localhost:3000`. Em um celular físico, use o IP do
computador:

```sh
flutter run --dart-define=API_BASE_URL=http://192.168.0.10:3000
```

Para mexer no design system junto com o app, clone
`findrive-design-system` ao lado desta pasta e troque temporariamente a
dependência no `pubspec.yaml` por `path: ../findrive-design-system`.

## 3. Testes

```sh
flutter analyze
flutter test
```

## Arquitetura (MVVM-C)

Cada cena em `lib/scenes/<cena>/` tem:

- `*_view.dart` — widget, só usa componentes do design system
- `*_view_model.dart` — estado (`ChangeNotifier`) e ações
- `*_coordinator.dart` — navegação
- `*_factory.dart` — monta a cena e injeta as dependências
- `server_*.dart` — contrato de dados com duas implementações:
  `Default*` (offline, para testes) e `Remote*` (json-server)

Infra compartilhada em `lib/core/`: `ApiClient` (http + token),
`SessionStore` (sessão salva com `shared_preferences`) e `AppDependencies`.
