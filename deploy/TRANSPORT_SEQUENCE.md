# Sequência de Transporte — TM Planning Cockpit Lite

## Ambientes

| Ambiente | Papel |
|---|---|
| DEV | Desenvolvimento |
| QA | Testes e homologação |
| PRD | Produção |

## Requests e sequência de importação

| # | Request | Pacote | Conteúdo | Dep. |
|---|---|---|---|---|
| 1 | ZTMK900001 | ZTMPC_DDIC | Domínios, Data Elements, Tabelas, Índices | — |
| 2 | ZTMK900002 | ZTMPC_CDS | CDS Views + DCLs | 1 |
| 3 | ZTMK900004 | ZTMPC_ABAP | Classes de negócio + Exceções | 1 |
| 4 | ZTMK900005 | ZTMPC_BOPF | Classes de Actions BOPF | 3 |
| 5 | ZTMK900003 | ZTMPC_ODATA | OData Services (SEGW) | 2, 3 |
| 6 | ZTMK900006 | ZTMPC_BADI | BAdI Definitions | 3 |
| 7 | ZTMK900007 | ZTMPC_AUTH | Obj. autorização + Papéis | 3 |
| 8 | ZTMK900008 | ZTMPC_UI | UI5 App (BSP) | 5 |
| 9 | ZTMK900009 | Customizing | Fiori Launchpad tiles | 8 |

## Verificações pós-importação (QA/PRD)

### Após request 1 (DDIC)
- SE11: verificar que todas as tabelas existem e estão ativas
- SNRO: verificar objetos de numeração ZTMPC_VH, ZTMPC_DR, ZTMPC_PL

### Após request 2 (CDS)
- SE11 → CDS: verificar views ativas
- Data Preview: consultar ZCDS_TMPC_DELIVERY (deve retornar dados)

### Após request 5 (OData)
- /IWFND/MAINT_SERVICE: verificar 4 services ativos
- /IWFND/GW_CLIENT: testar $metadata de cada service

### Após request 8 (UI5)
- /UI5/UI5_REPOSITORY_LOAD: verificar app ZTMPC_UI5 no repositório

### Após request 9 (Customizing)
- Fiori Launchpad: tile "TM Planning Cockpit Lite" visível

## Checklist go-live PRD

- [ ] Janela de manutenção aprovada
- [ ] Change Request aprovado pelo Change Manager
- [ ] Backup do sistema realizado
- [ ] Plano de rollback documentado
- [ ] Suporte on-call disponível
- [ ] Todos os requests importados sem erros
- [ ] Smoke test executado com sucesso
- [ ] SM21 limpo após smoke test
- [ ] Comunicado enviado para usuários
