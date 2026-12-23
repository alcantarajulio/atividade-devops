# Diagnóstico

## Agente e modelo

O agente usado foi o OpenCode 2.6.5, apenas com modelos gratuitos. O deepseek v4.1 flash atingiu o limite de uso logo no planejamento, e o subq-savant 1.4 escreveu o `ci.yml`, o `Dockerfile` e a correção, com o `ci` revisado pelo iceman e pelo flint 1.1.

O nemotron 3.5 lightning foi descartado porque criou arquivos quando o pedido era apenas planejar e porque afirmou que a imagem slim do Python usa musl, o que é falso. Na revisão do `ci`, os dois revisores acharam que `__pycache__` sem `**/` no `.dockerignore` só vale na raiz, e isso foi corrigido antes do primeiro push.

## Trecho do log entregue ao agente

```text
============================= test session starts ==============================
platform linux -- Python 3.12.16, pytest-9.2.0, pluggy-1.7.0
rootdir: /home/runner/work/atividade-devops/atividade-devops
configfile: pyproject.toml
testpaths: tests
collected 7 items

tests/test_descontos.py ....                                             [ 57%]
tests/test_relatorio.py .F.                                              [100%]

=================================== FAILURES ===================================
________________ test_pedido_feito_a_noite_conta_no_dia_da_loja ________________

    def test_pedido_feito_a_noite_conta_no_dia_da_loja():
        # Pedido feito às 22h30 do dia 1º de março no horário da loja.
        pedidos = [{"criado_em": instante(2026, 3, 2, 1, 30), "valor_centavos": 4990}]
>       assert vendas_por_dia(pedidos) == {"2026-03-01": 4990}
E       AssertionError: assert {'2026-03-02': 4990} == {'2026-03-01': 4990}
E         
E         Left contains 1 more item:
E         {'2026-03-02': 4990}
E         Right contains 1 more item:
E         {'2026-03-01': 4990}
E         
E         Full diff: (-: missing in left side, +: extra in left side)
E           {
E         -     '2026-03-01': 4990,
E         ?               ^
E         +     '2026-03-02': 4990,
E         ?               ^
E           }

tests/test_relatorio.py:22: AssertionError
=========================== short test summary info ============================
FAILED tests/test_relatorio.py::test_pedido_feito_a_noite_conta_no_dia_da_loja - AssertionError: assert {'2026-03-02': 4990} == {'2026-03-01': 4990}
========================= 1 failed, 6 passed in 0.03s ==========================
```

## Causa apontada pelo agente

O agente apontou que o `data_do_pedido` usa o fuso do computador onde está rodando para decidir o dia da venda, porque o `fromtimestamp` é chamado sem dizer qual é o fuso. O pedido do teste foi às 22h30 do dia 1º de março em Campina Grande, só que em UTC já era 1h30 do dia 2, e o runner do GitHub usa UTC. Por isso lá a venda caía no dia seguinte e o teste quebrava. No meu computador passava porque ele já está no mesmo horário da loja.

## A causa estava certa?

Sim. Rodei a suíte na minha máquina com `TZ=America/Fortaleza` e obtive `7 passed`; com `TZ=UTC`, `1 failed` e `6 passed`, o mesmo teste do log. Em `Asia/Tokyo`, o código antigo falhava em três testes. O agente já havia avisado do problema ao ler o código, antes do primeiro push, e a correção ficou para depois do run porque o enunciado pede.

## Correção aplicada

A correção definiu a constante `FUSO_DA_LOJA = ZoneInfo("America/Fortaleza")`, passada no `tz` do `fromtimestamp`, e incluiu `tzdata` no `requirements.txt` para máquinas sem base de fusos, como o Windows. A mudança foi testada em sete fusos e com `PYTHONTZPATH` vazio, com `7 passed` em todos, e nada mudou em `tests/`.

O iceman propôs um offset fixo de -3h, dizendo que Campina Grande não tem horário de verão e que a imagem slim poderia não ter `tzdata`. O `Dockerfile` oficial da slim instala `tzdata`, e a ausência de horário de verão só vale para hoje, porque o fuso `America/Fortaleza` já foi -2 em alguns verões. No timestamp `939002400` (outubro de 1999), o offset fixo daria dia 3 e o certo é dia 4. Confrontado com isso, o iceman mudou a própria proposta. Fixar `TZ` no `ci` também ficou de fora, porque só esconderia o erro.
