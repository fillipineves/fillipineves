# TM Planning Cockpit Lite

Cockpit de planejamento operacional para SAP TM Basic License.

## Objetivo

Centralizar o planejamento operacional de transporte, eliminando a navegação em múltiplas transações SAP e reduzindo atividades manuais.

## Público-alvo

- Analistas de transporte
- Planejadores
- Operação logística
- Torre de controle
- Coordenadores de logística

## Tecnologia

| Camada | Tecnologia |
|---|---|
| Backend | SAP S/4HANA Embedded TM, ABAP OO, BOPF, CDS Views |
| Serviços | OData V2/V4 |
| Frontend | SAPUI5 / Fiori Elements |

## Módulos

| # | Módulo | Descrição |
|---|---|---|
| 1 | Configurações | Parâmetros administrativos do cockpit |
| 2 | Cadastros | Veículos e motoristas |
| 3 | Planejamento | Tela principal — seleção e criação de FOs |
| 4 | FOs Planejadas | Consulta e detalhe das Freight Orders criadas |

## Estrutura do repositório

```
fillipineves/
├── docs/                    # Documentação técnica por etapa
│   ├── 01-prd.md
│   ├── 02-arquitetura.md
│   ├── 03-tabelas-z.md
│   ├── 04-cds-views.md
│   ├── 05-odata-services.md
│   ├── 06-wireframes.md
│   ├── 07-classes-abap.md
│   ├── 08-bopf.md
│   ├── 09-sapui5.md
│   ├── 10-plano-testes.md
│   └── 11-deploy.md
├── src/
│   ├── backend/
│   │   ├── ddic/            # Tabelas Z (DDIC)
│   │   ├── cds/             # CDS Views
│   │   ├── odata/           # OData Services
│   │   ├── abap/            # Classes ABAP
│   │   └── bopf/            # BOPF Actions
│   └── frontend/
│       └── webapp/          # SAPUI5 App
├── tests/                   # Plano e scripts de teste
└── deploy/                  # Scripts e manifesto de transporte
```

## Etapas de desenvolvimento

- [x] Etapa 1 — PRD Completo
- [ ] Etapa 2 — Arquitetura Técnica SAP
- [ ] Etapa 3 — Modelo Tabelas Z
- [ ] Etapa 4 — CDS Views
- [ ] Etapa 5 — OData Services
- [ ] Etapa 6 — Wireframes Fiori
- [ ] Etapa 7 — Classes ABAP
- [ ] Etapa 8 — BOPF
- [ ] Etapa 9 — SAPUI5
- [ ] Etapa 10 — Plano de Testes
- [ ] Etapa 11 — Deploy
