from urllib.request import urlopen
import json
import os

from flask import Flask, jsonify, request
import mysql.connector as mysql
import jwt

servico = Flask("carros")

DESCRICAO = "serviço de listagem e consulta de carros do SportCar"
VERSAO = "1.0"

SERVIDOR_BANCO = os.getenv("SERVIDOR_BANCO", "banco")
USUARIO_BANCO = os.getenv("USUARIO_BANCO", "root")
SENHA_BANCO = os.getenv("SENHA_BANCO", "admin")
NOME_BANCO = os.getenv("NOME_BANCO", "sportcar")

CHAVE_JWT = os.getenv("CHAVE_JWT", "sportcar_chave_de_desenvolvimento")

# Os favoritos vêm de outro serviço.
URL_FAVORITOS = os.getenv("URL_FAVORITOS", "http://favoritos:5000")


def get_conexao_bd():
    # buffered=True lê o resultado inteiro, permitindo outra consulta no mesmo cursor.
    return mysql.connect(
        host=SERVIDOR_BANCO,
        user=USUARIO_BANCO,
        password=SENHA_BANCO,
        database=NOME_BANCO,
        buffered=True,
    )


def erro(mensagem, status):
    return jsonify(detail=mensagem), status


def usuario_do_token():
    # Retorna os dados do token, ou None para visitante e token inválido.
    cabecalho = request.headers.get("Authorization", "")
    if not cabecalho.startswith("Bearer "):
        return None

    try:
        return jwt.decode(cabecalho[7:], CHAVE_JWT, algorithms=["HS256"])
    except jwt.InvalidTokenError:
        return None


def get_quantidade_favoritos(carro_id):
    try:
        with urlopen(f"{URL_FAVORITOS}/quantidade/{carro_id}", timeout=3) as resposta:
            return json.loads(resposta.read())["quantidade"]
    except Exception as e:
        servico.logger.error(e)
        return 0


def formatar_carro(carro, com_detalhes):
    # Até três fotos por carro, como no modelo da aula.
    imagens = [carro[campo] for campo in ("imagem1", "imagem2", "imagem3") if carro[campo]]

    dados = {
        "_id": carro["id"],
        "company": {"name": carro["fabricante"]},
        "product": {
            "name": carro["nome"],
            "description": carro["descricao"],
            "price": float(carro["preco"]) if carro["preco"] is not None else None,
            "image": imagens[0] if imagens else None,
            "images": imagens,
            "year": carro["ano"],
        },
        "likes": get_quantidade_favoritos(carro["id"]),
    }

    # Potência e cilindrada só para quem está logado.
    if com_detalhes:
        dados["product"]["potencia"] = carro["potencia"]
        dados["product"]["cilindrada"] = carro["cilindrada"]

    return dados


def buscar_carro(carro_id):
    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    cursor.execute("SELECT * FROM carros WHERE id = %s", (carro_id,))
    carro = cursor.fetchone()
    cursor.close()
    conexao.close()

    return carro


@servico.after_request
def liberar_acesso(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)


@servico.get("/carros")
def listar_carros():
    ultimo_id = max(request.args.get("ultimo_id", 0, type=int), 0)
    limite = min(max(request.args.get("limite", 3, type=int), 1), 50)
    busca = request.args.get("busca", "").strip()

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    # Busca um a mais para saber se ainda existem páginas.
    cursor.execute(
        """
SELECT * FROM carros
WHERE id > %s
AND (nome LIKE %s OR fabricante LIKE %s)
ORDER BY id ASC
LIMIT %s
        """,
        (ultimo_id, f"%{busca}%", f"%{busca}%", limite + 1),
    )
    carros = cursor.fetchall()
    cursor.close()
    conexao.close()

    tem_mais = len(carros) > limite
    carros = carros[:limite]
    logado = usuario_do_token() is not None

    return jsonify(
        carros=[formatar_carro(carro, logado) for carro in carros],
        ultimo_id=carros[-1]["id"] if carros else ultimo_id,
        tem_mais=tem_mais,
    )


@servico.get("/carros/<int:carro_id>")
def get_carro(carro_id):
    carro = buscar_carro(carro_id)
    if carro is None:
        return erro("Carro não encontrado.", 404)

    return jsonify(formatar_carro(carro, False))


@servico.get("/carros/<int:carro_id>/detalhes-tecnicos")
def get_detalhes_tecnicos(carro_id):
    if usuario_do_token() is None:
        return erro("Autenticação necessária.", 401)

    carro = buscar_carro(carro_id)
    if carro is None:
        return erro("Carro não encontrado.", 404)

    return jsonify(formatar_carro(carro, True))


if __name__ == "__main__":
    servico.run(host="0.0.0.0", debug=True)
