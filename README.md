# Conecta Alimentos - Banco de Dados MySQL

Repositório acadêmico focado exclusivamente nos entregáveis de banco de dados.

## Estrutura
- `sql/conecta_alimentos_mysql.sql`: banco, tabelas, constraints, índices, views, triggers, stored procedures, consultas de relatório e dados fictícios.
- `modelagem/der_responsivo.html`: DER completo, visual e responsivo.
- `modelagem/der.mmd`: fonte Mermaid editável do DER.
- `modelagem/normalizacao_3fn.md`: modelagem conceitual/lógica e justificativa da 1ª à 3ª FN.

## Requisitos e execução
1. MySQL 8.0.16 ou superior, para suporte efetivo a `CHECK`.
2. Execute: `mysql -u root -p < sql/conecta_alimentos_mysql.sql`.
3. Abra `modelagem/der_responsivo.html` no navegador. A primeira abertura requer internet para carregar Mermaid via CDN.

## Cobertura dos entregáveis
| Exigência | Implementação |
|---|---|
| Criação do banco e tabelas | `CREATE DATABASE` e 10 tabelas InnoDB |
| Constraints | PK, FK, UNIQUE, CHECK, NOT NULL e ENUM |
| Índices | status/prazo, validade, agenda, receptor e doador |
| Views | disponibilidade, impacto mensal e desempenho |
| Triggers | auditoria, validade e aprovação |
| Stored procedures | publicação, aprovação transacional e conclusão |
| Relatórios | 6 consultas prontas |
| Dados de teste | endereços, usuários, organizações, doações, itens, solicitações e coletas |
| DER e 3FN | Mermaid responsivo e documentação de normalização |

> Todos os nomes, documentos, contatos, hashes, lotes e URLs são fictícios e destinados somente a testes acadêmicos.

## Massa de dados ampliada
A versão ampliada acrescenta pelo menos 5 novos registros em cada tabela, incluindo endereços, usuários, organizações, vínculos, categorias, doações, itens, solicitações, coletas e histórico. O script permanece recriável: ele apaga e recria o banco antes de inserir os dados.
