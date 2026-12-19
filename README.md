# SportCar

Aplicativo móvel de catálogo de carros esportivos. Qualquer pessoa pode ver os carros, e quem tem conta também vê as especificações técnicas, comenta e favorita.

- **Front-end:** Flutter (pasta `lib/`)
- **Back-end:** serviços web em Python com Flask (pasta `servicos/`)
- **Banco de dados:** MySQL

## Arquitetura

Cada serviço roda em um container Docker próprio:

| Container              | Pasta                    | O que faz                                  | Porta no PC |
|------------------------|--------------------------|--------------------------------------------|-------------|
| `sportcar_carros`      | `servicos/carros`        | Listagem paginada, pesquisa e detalhes     | 6001        |
| `sportcar_comentarios` | `servicos/comentarios`   | Comentários dos carros                     | 6002        |
| `sportcar_favoritos`   | `servicos/favoritos`     | Favoritos (curtidas)                       | 6003        |
| `sportcar_banco`       | `servicos/sportcar.sql`  | Banco de dados MySQL                       | 6004        |
| `sportcar_arquivos`    | `servicos/imagens`       | Servidor nginx com as imagens dos carros   | 6005        |
| `sportcar_usuarios`    | `servicos/usuarios`      | Contas, login e token JWT                  | 6006        |

- Os serviços Python usam a mesma imagem (`servicos/dockerfiles/python`), e o código de cada um entra no container por volume.
- O serviço de usuários gera um token JWT no login. Os outros serviços validam esse token com a mesma chave, então o login vale em todos.
- O serviço de carros consulta o serviço de favoritos por HTTP para mostrar a quantidade de curtidas de cada carro.
- O app busca as imagens no serviço de arquivos. As imagens são copiadas para dentro do container no build, então depois de adicionar uma imagem em `servicos/imagens` é preciso rodar `docker compose up -d --build arquivos`.

## Requisitos

- Docker e Docker Compose
- Flutter SDK (Dart 3.12 ou superior)
- Emulador Android (Android Studio) ou celular com depuração USB

## Como executar

### 1. Back-end

```bash
cd servicos
docker compose up -d --build
```

Não é preciso instalar o MySQL. Na primeira execução, o container `sportcar_banco` cria o banco com o script `sportcar.sql`, que já tem as tabelas, cinco carros de exemplo e o usuário de teste. O MySQL leva alguns segundos para ficar pronto na primeira vez.

Para conferir, `docker ps` deve mostrar os seis containers, e http://localhost:6001/carros deve listar os carros no navegador.

### 2. Front-end (app Flutter)

Com o emulador Android aberto, na raiz do projeto:

```bash
flutter pub get
flutter run
```

No emulador Android o app acessa os serviços em `http://10.0.2.2`, e no desktop e na web em `http://127.0.0.1`, cada um na sua porta (veja `lib/servicos/api.dart`). Para usar em um celular de verdade na mesma rede Wi-Fi, informe o IP do computador:

```bash
flutter run --dart-define=API_HOST=http://192.168.0.10
```

### 3. Login

Toque em **Entrar** e escolha uma das contas da lista ("Escolha uma conta"). As contas vêm do serviço de usuários, e o banco já tem três:

- Ana Souza (`ana@sportcar.com`)
- Bruno Lima (`bruno@sportcar.com`)
- Carla Mendes (`carla@sportcar.com`)

### 4. Testes dos serviços

Com os containers no ar:

```bash
python3 testes/testes.py
```

## Funcionalidades

- Listagem de carros com carregamento por páginas (lazy loading) e pesquisa por nome ou fabricante
- Detalhes do carro, com potência e cilindrada só para usuários logados
- Login escolhendo uma conta da lista e logout. O login devolve um token JWT, que os outros serviços usam para saber quem é o usuário (o app sai da conta sozinho quando o token expira)
- Comentários com carregamento por páginas ao rolar a tela (o autor pode apagar o próprio comentário arrastando para o lado)
- Favoritos (curtidas)
- Compartilhamento do carro

## Rotas

| Serviço     | Método | Rota                             | Login | Descrição                  |
|-------------|--------|----------------------------------|-------|----------------------------|
| usuarios    | GET    | `/auth/contas`                   | não   | Lista as contas            |
| usuarios    | POST   | `/auth/login`                    | não   | Entra pelo e-mail e retorna o token JWT |
| usuarios    | GET    | `/auth/usuario`                  | sim   | Dados do usuário logado    |
| carros      | GET    | `/carros?ultimo_id=0&limite=3&busca=` | não | Lista paginada e pesquisa |
| carros      | GET    | `/carros/{id}`                   | não   | Dados públicos do carro    |
| carros      | GET    | `/carros/{id}/detalhes-tecnicos` | sim   | Potência e cilindrada      |
| comentarios | GET    | `/carros/{id}/comentarios?ultimo_id=0&limite=5` | não | Comentários por página, mais novos primeiro |
| comentarios | POST   | `/carros/{id}/comentarios`       | sim   | Adiciona um comentário     |
| comentarios | DELETE | `/comentarios/{id}`              | sim   | Apaga o próprio comentário |
| favoritos   | GET    | `/quantidade/{id}`               | não   | Quantidade de curtidas     |
| favoritos   | GET    | `/carros/{id}/favorito`          | sim   | Diz se o usuário favoritou |
| favoritos   | POST   | `/carros/{id}/favorito`          | sim   | Favorita ou desfavorita    |
| arquivos    | GET    | `/{arquivo}`                     | não   | Imagem de um carro         |

Rotas com login esperam o cabeçalho `Authorization: Bearer <token>`.

## Estrutura

```
lib/
  componentes/        cartões, diálogo de login e controles
  servicos/           comunicação com os serviços
  telas/              listagem e detalhes
recursos/imagens/     logo do app
servicos/
  carros/             serviço de carros
  comentarios/        serviço de comentários
  favoritos/          serviço de favoritos
  usuarios/           serviço de usuários
  imagens/            imagens servidas pelo container de arquivos
  dockerfiles/        Dockerfiles do Python e do nginx
  sportcar.sql        criação do banco e dados de exemplo
  docker-compose.yml
testes/testes.py      testes dos serviços
```

## Comandos úteis

```bash
docker compose logs -f carros   # ver os logs de um serviço
docker compose down             # parar os containers
docker compose down -v          # parar e apagar o banco (recria tudo na próxima subida)
```
