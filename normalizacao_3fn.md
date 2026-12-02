# Modelagem conceitual, lógica e normalização

## Escopo conceitual
O Conecta Alimentos conecta organizações doadoras a organizações receptoras, registra os itens alimentares, solicitações, coletas e indicadores de impacto. As entidades centrais são: Endereço, Usuário, Organização, Categoria de Alimento, Doação, Item da Doação, Solicitação, Coleta e Histórico de Status.

## Relacionamentos e cardinalidades
- Um endereço pode localizar várias organizações; cada organização possui exatamente um endereço.
- Usuário e organização têm relação N:N, resolvida por `usuario_organizacao`.
- Uma organização doadora oferece várias doações; cada doação pertence a um doador.
- Uma doação contém um ou mais itens; cada item pertence a uma categoria.
- Uma doação pode receber várias solicitações; cada solicitação pertence a uma organização receptora e é registrada por um usuário.
- Uma solicitação aprovada pode gerar uma coleta; um voluntário pode realizar várias coletas.
- Uma doação possui vários registros de histórico de status.

## Modelo lógico
O modelo lógico está materializado no arquivo `sql/conecta_alimentos_mysql.sql`, com tipos MySQL, PKs, FKs, unicidade, checks, índices e regras de exclusão. A tabela associativa `usuario_organizacao` usa chave primária composta, evitando duplicidade de vínculo.

## Normalização até a 3ª Forma Normal
### 1ª FN
Todos os atributos são atômicos. Itens de uma doação não ficam em colunas repetidas: cada alimento ocupa uma linha em `item_doacao`. Vínculos entre usuários e organizações ocupam linhas em `usuario_organizacao`.

### 2ª FN
Nas tabelas de chave simples, atributos dependem integralmente da PK. Em `usuario_organizacao`, o atributo `papel` descreve o vínculo completo entre usuário e organização, não apenas uma parte da chave composta.

### 3ª FN
Não há dependências transitivas entre atributos não-chave. Dados de endereço, organização e categoria foram separados. Nome do doador e nome da categoria não são copiados para doação/item; são obtidos por FK. Métricas derivadas, como peso total e impacto mensal, são calculadas por views e consultas, evitando redundância persistida.

## Integridade
- Entidade: PKs auto incrementais e PK composta na associação.
- Referencial: FKs InnoDB; `ON DELETE CASCADE` somente para composição segura, como itens e histórico da doação.
- Domínio: `ENUM`, `CHECK`, `NOT NULL` e validações de datas, quantidades, peso, CEP e coordenadas.
- Negócio: triggers auditam mudanças, bloqueiam alimento vencido e sincronizam aprovação; procedures encapsulam publicação, aprovação e conclusão transacional.
