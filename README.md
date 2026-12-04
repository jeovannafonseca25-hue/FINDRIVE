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
| POST | `/register` | Cria motorista (`name`, `email`, `password`) e já gera veículo, meta, carteira, despesas e turno padrão |
| POST | `/login` | Devolve `accessToken` (JWT) e `user` |
| GET/PATCH | `/vehicles` | Perfil do veículo: tipo (`combustion`, `electric`, `motorcycle`), categoria (`moto`, `x`, `comfort`, `black`), modelo |
| GET/PATCH | `/goals` | Meta reversa: lucro, folgas, ticket médio, corridas por hora |
| GET/POST/PATCH/DELETE | `/shifts` | Turnos com início, fim, pausa de almoço (`breakStart`, `breakMinutes`), ganhos, km e corridas |
| GET/POST/PATCH/DELETE | `/expenses` | Despesas fixas e dívidas (`name`, `amount`, `dueDay`, `category`: `home` ou `vehicle`) |
| GET/PATCH | `/maintenance` | Carteira de manutenção (saldo, reserva, CPK) |
| GET | `/alerts` | Alertas inteligentes |
| GET | `/smartShifts?dayOfWeek=` | Mapa de calor (público) |

Rotas de dados exigem `Authorization: Bearer <token>`. As listas sempre
devolvem só os registros do motorista do token (o `userId` da URL é
ignorado), e cada um só altera os próprios dados. Um `db.json` antigo é
atualizado sozinho ao iniciar o servidor, sem perder registros.

## O que o app faz

- **Veículo:** carro a combustão, carro elétrico ou moto, categoria (Moto,
  X, Comfort, Black/Premium) e modelo da lista ou digitado. Isso muda o
  ticket médio, as corridas por hora, o combustível/energia, o desgaste e a
  reserva — e a meta é recalculada ao salvar.
- **Meus Turnos:** todos os turnos editáveis à mão (dia, início, fim,
  ganhos, corridas, km, combustível) com pausa de almoço em qualquer
  horário, que não conta como hora online.
- **Despesas fixas:** contas e dívidas da casa e do veículo com dia de
  vencimento; os totais entram direto na meta diária.
- Toda gravação mostra um aviso de "salvo" ou o motivo do erro.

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
