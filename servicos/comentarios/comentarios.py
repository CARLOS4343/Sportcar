import os

from flask import Flask, jsonify, request
import mysql.connector as mysql
import jwt

servico = Flask("comentarios")

DESCRICAO = "serviço de listagem e cadastro de comentários do SportCar"
VERSAO = "1.0"

SERVIDOR_BANCO = os.getenv("SERVIDOR_BANCO", "banco")
USUARIO_BANCO = os.getenv("USUARIO_BANCO", "root")
SENHA_BANCO = os.getenv("SENHA_BANCO", "admin")
NOME_BANCO = os.getenv("NOME_BANCO", "sportcar")

CHAVE_JWT = os.getenv("CHAVE_JWT", "sportcar_chave_de_desenvolvimento")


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
    cabecalho = request.headers.get("Authorization", "")
    if not cabecalho.startswith("Bearer "):
        return None

    try:
        return jwt.decode(cabecalho[7:], CHAVE_JWT, algorithms=["HS256"])
    except jwt.InvalidTokenError:
        return None


def carro_existe(cursor, carro_id):
    cursor.execute("SELECT id FROM carros WHERE id = %s", (carro_id,))
    return cursor.fetchone() is not None


def formatar_comentario(comentario):
    data = comentario["criado_em"]
    return {
        "_id": comentario["id"],
        "productId": comentario["carro_id"],
        "datetime": data.isoformat() if hasattr(data, "isoformat") else str(data),
        "content": comentario["conteudo"],
        "user": {
            "userId": comentario["usuario_id"],
            "email": comentario["email"],
            "name": comentario["nome"],
        },
    }


@servico.after_request
def liberar_acesso(resposta):
    resposta.headers["Access-Control-Allow-Origin"] = "*"
    resposta.headers["Access-Control-Allow-Headers"] = "Authorization, Content-Type"
    resposta.headers["Access-Control-Allow-Methods"] = "GET, POST, DELETE, OPTIONS"
    return resposta


@servico.get("/")
def get_info():
    return jsonify(descricao=DESCRICAO, versao=VERSAO)


# Lazy-loading: devolve os comentários mais novos primeiro, uma página por vez.
# ultimo_id = id do último comentário já recebido (0 na primeira página).
@servico.get("/carros/<int:carro_id>/comentarios")
def get_comentarios(carro_id):
    ultimo_id = max(request.args.get("ultimo_id", 0, type=int), 0)
    limite = min(max(request.args.get("limite", 5, type=int), 1), 50)

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)

    if not carro_existe(cursor, carro_id):
        cursor.close()
        conexao.close()
        return erro("Carro não encontrado.", 404)

    # Busca um a mais para saber se ainda existem páginas.
    if ultimo_id > 0:
        cursor.execute(
            "SELECT * FROM comentarios WHERE carro_id = %s AND id < %s ORDER BY id DESC LIMIT %s",
            (carro_id, ultimo_id, limite + 1),
        )
    else:
        cursor.execute(
            "SELECT * FROM comentarios WHERE carro_id = %s ORDER BY id DESC LIMIT %s",
            (carro_id, limite + 1),
        )
    comentarios = cursor.fetchall()
    cursor.close()
    conexao.close()

    tem_mais = len(comentarios) > limite
    comentarios = comentarios[:limite]

    return jsonify(
        comentarios=[formatar_comentario(comentario) for comentario in comentarios],
        ultimo_id=comentarios[-1]["id"] if comentarios else ultimo_id,
        tem_mais=tem_mais,
    )


@servico.post("/carros/<int:carro_id>/comentarios")
def adicionar_comentario(carro_id):
    usuario = usuario_do_token()
    if usuario is None:
        return erro("Autenticação necessária.", 401)

    dados = request.get_json(silent=True) or {}
    conteudo = str(dados.get("conteudo", "")).strip()
    if not conteudo:
        return erro("O comentário não pode ficar vazio.", 422)
    if len(conteudo) > 2000:
        return erro("O comentário pode ter no máximo 2000 caracteres.", 422)

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    try:
        if not carro_existe(cursor, carro_id):
            return erro("Carro não encontrado.", 404)

        cursor.execute(
            "INSERT INTO comentarios (carro_id, usuario_id, nome, email, conteudo) VALUES (%s, %s, %s, %s, %s)",
            (carro_id, int(usuario["sub"]), usuario["nome"], usuario["email"], conteudo),
        )
        conexao.commit()

        cursor.execute("SELECT * FROM comentarios WHERE id = %s", (cursor.lastrowid,))
        comentario = cursor.fetchone()
    except Exception as e:
        conexao.rollback()
        servico.logger.error(e)
        return erro("Não foi possível adicionar o comentário.", 500)
    finally:
        cursor.close()
        conexao.close()

    return jsonify(formatar_comentario(comentario)), 201


@servico.delete("/comentarios/<int:comentario_id>")
def remover_comentario(comentario_id):
    usuario = usuario_do_token()
    if usuario is None:
        return erro("Autenticação necessária.", 401)

    conexao = get_conexao_bd()
    cursor = conexao.cursor(dictionary=True)
    try:
        cursor.execute("SELECT usuario_id FROM comentarios WHERE id = %s", (comentario_id,))
        comentario = cursor.fetchone()

        if comentario is None:
            return erro("Comentário não encontrado.", 404)
        if comentario["usuario_id"] != int(usuario["sub"]):
            return erro("Você só pode excluir seus próprios comentários.", 403)

        cursor.execute("DELETE FROM comentarios WHERE id = %s", (comentario_id,))
        conexao.commit()
    except Exception as e:
        conexao.rollback()
        servico.logger.error(e)
        return erro("Não foi possível excluir o comentário.", 500)
    finally:
        cursor.close()
        conexao.close()

    return jsonify(mensagem="Comentário excluído.")


if __name__ == "__main__":
    servico.run(host="0.0.0.0", debug=True)
