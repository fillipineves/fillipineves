# Etapa 11 — Deploy e Estrutura de Transporte
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Visão geral do processo de deploy SAP

No SAP, "deploy" significa transportar objetos do ambiente de desenvolvimento (DEV) para qualidade (QA) e depois para produção (PRD), usando o **Correction and Transport System (CTS)**.

```
DEV  →  Transporte  →  QA  →  Aprovação  →  PRD
 ↑                              ↓
Desenvolvimento              Testes UAT
```

### O que é um "Request de Transporte"?
É um pacote de mudanças que contém todos os objetos ABAP/DDIC/UI5 desenvolvidos. Os objetos são atribuídos a um request durante o desenvolvimento. Quando o request é liberado ("released"), ele pode ser importado no sistema destino.

---

## 2. Estrutura de pacotes ABAP

Todos os objetos são organizados em sub-pacotes dentro do pacote raiz:

```
ZTMPC                    ← Pacote raiz (super-pacote)
│
├── ZTMPC_DDIC           ← Domínios, Data Elements, Tabelas, Índices
│   Objetos:
│   - Domínios: ZDO_TMPC_*
│   - Data Elements: ZDE_TMPC_*
│   - Tabelas: ZTMPC_*, ZTM_PLAN_*
│   - Includes: CI_ZTM_*
│
├── ZTMPC_CDS            ← CDS Views e DCLs
│   Objetos:
│   - CDS: ZCDS_TMPC_*
│   - DCL: ZCDS_TMPC_* (roles de acesso)
│
├── ZTMPC_ODATA          ← Gateway Services
│   Objetos:
│   - Service: ZTMPC_*_SRV
│   - Classes geradas: ZCL_ZTMPC_*_MPC, ZCL_ZTMPC_*_DPC
│   - Classes customizadas: ZCL_ZTMPC_*_MPC_EXT, ZCL_ZTMPC_*_DPC_EXT
│
├── ZTMPC_ABAP           ← Classes de negócio
│   Objetos:
│   - Exceções: ZCX_TMPC_*
│   - Interfaces: ZIF_TMPC_*
│   - Classes: ZCL_TMPC_*
│
├── ZTMPC_BOPF           ← Classes de Actions BOPF
│   Objetos:
│   - Classes: ZCL_TMPC_ACTION_*
│
├── ZTMPC_BADI           ← BAdI Definitions e Implementations
│   Objetos:
│   - BAdI Definitions: ZBADI_TMPC_*
│   - BAdI Implementations: ZIMPL_TMPC_*
│
├── ZTMPC_AUTH           ← Objetos de autorização
│   Objetos:
│   - Objeto autorização: ZTMPC_AUT
│   - Papéis: Z_TMPC_ADMIN, Z_TMPC_PLANNER, Z_TMPC_VIEWER
│
└── ZTMPC_UI             ← App SAPUI5 (BSP Repository)
    Objetos:
    - BSP Application: ZTMPC_UI5
    - UI5 Repository: /UI5/UI5_REPOSITORY (todos os arquivos webapp/)
```

---

## 3. Requests de transporte — Separação

Separar em **requests independentes** por camada permite transportar correções sem arrastar tudo junto:

| Request | Conteúdo | Quando liberar |
|---|---|---|
| ZTMK900001 | DDIC (tabelas, domínios, data elements) | Primeiro — base de tudo |
| ZTMK900002 | CDS Views + DCLs | Após DDIC ativado no QA |
| ZTMK900003 | OData Services (SEGW) | Após CDS no QA |
| ZTMK900004 | Classes ABAP de negócio | Após DDIC no QA |
| ZTMK900005 | Classes BOPF (actions) | Após ABAP no QA |
| ZTMK900006 | BAdI Definitions | Após ABAP no QA |
| ZTMK900007 | Autorizações (objeto + papéis) | Após ABAP no QA |
| ZTMK900008 | UI5 App (BSP) | Por último (depende do OData) |
| ZTMK900009 | Customizing (Fiori Launchpad tiles) | Com UI5 |

---

## 4. Sequência de importação em QA e PRD

A sequência de importação deve ser respeitada:

```
Etapa 1: Importar ZTMK900001 (DDIC)
         └─► Verificar: SE11 → tabelas existem e estão ativas

Etapa 2: Importar ZTMK900002 (CDS)
         └─► Verificar: ST05 → CDS ativadas sem erro

Etapa 3: Importar ZTMK900004 (Classes ABAP)
         └─► Verificar: SE24 → classes existem

Etapa 4: Importar ZTMK900005 (BOPF)
         └─► Verificar: BOBF → actions registradas no BO /SCMTMS/TOR

Etapa 5: Importar ZTMK900003 (OData)
         └─► Verificar: /IWFND/MAINT_SERVICE → services ativos
         └─► Verificar: /IWFND/GW_CLIENT → $metadata sem erro

Etapa 6: Importar ZTMK900006 (BAdI)
Etapa 7: Importar ZTMK900007 (Auth)
         └─► Verificar: SU21 → objeto ZTMPC_AUT existe

Etapa 8: Importar ZTMK900008 (UI5)
         └─► Verificar: /UI5/UI5_REPOSITORY → app no repositório

Etapa 9: Importar ZTMK900009 (Customizing/Launchpad)
         └─► Verificar: Fiori Launchpad → tile visível
```

---

## 5. Checklist pré-deploy QA

```
DDIC:
[ ] Todas as tabelas ativas no DEV
[ ] Índices secundários criados
[ ] Customer Includes vazios criados
[ ] Número ranges criados (ZTMPC_VH, ZTMPC_DR, ZTMPC_PL)

CDS:
[ ] Todas as CDS views ativas (verificar ícone azul no ADT)
[ ] DCLs criadas e ativas
[ ] Data Preview de cada CDS retorna dados no DEV

OData:
[ ] Todos os services registrados em /IWFND/MAINT_SERVICE (DEV)
[ ] $metadata funcional para todos os services
[ ] Todos os EntitySets testados no GW_CLIENT
[ ] Function Import ExecutePlanning testada com sucesso

Classes ABAP:
[ ] Todas as classes sem syntax errors
[ ] ABAP Unit: 0 falhas
[ ] Test coverage mínimo 80%

BOPF:
[ ] Actions registradas no BOBF Workbench
[ ] Teste manual de criação de FO via programa Z
[ ] Rollback testado (simulação de erro)

UI5:
[ ] App funcional no BAS Preview
[ ] Todos os módulos testados manualmente no DEV
[ ] i18n.properties completo (sem textos "TODO")
[ ] Console do browser sem erros críticos

Autorização:
[ ] Objeto ZTMPC_AUT criado em SU21
[ ] Papéis Z_TMPC_ADMIN, Z_TMPC_PLANNER, Z_TMPC_VIEWER criados em PFCG
[ ] Papéis testados com usuário específico
```

---

## 6. Checklist pós-deploy QA

```
[ ] Executar ABAP Unit em QA: 0 falhas
[ ] Executar roteiro UAT completo (seção 9 do plano de testes)
[ ] Verificar SM21 (system log): 0 dumps
[ ] Verificar ST22 (ABAP dumps): 0 dumps novos
[ ] Performance: medir tempo de resposta dos 4 cenários CT-80 a CT-83
[ ] Aprovação formal do key user (documento assinado)
```

---

## 7. Procedimento de deploy UI5 (SAP Business Application Studio → ABAP)

```bash
# 1. No BAS, abrir terminal e fazer login no sistema ABAP
npx @sap/cds-dk deploy --to abap

# Ou via wizard do BAS:
# 1. Right-click no arquivo manifest.json
# 2. "Deploy Application"
# 3. Selecionar sistema destino (DEV)
# 4. Informar credenciais
# 5. Aguardar confirmação: "Application deployed successfully"

# Verificar no sistema ABAP:
# Transação: /UI5/UI5_REPOSITORY_LOAD
# Repository name: ZTMPC_UI5
# Verificar arquivos upados
```

---

## 8. Configuração do tile no SAP Fiori Launchpad

### 8.1 Passos no Fiori Launchpad Designer (DEV/QA/PRD)

```
1. Transação: /UI2/FLPD_CUST (Launchpad Designer - Customizing)

2. Criar Semantic Object e Action:
   → Semantic Object: ZTMPC
   → Action: Display

3. Criar Target Mapping:
   → Semantic Object: ZTMPC
   → Action: Display
   → Application Type: SAPUI5
   → Application ID: com.empresa.tmpc
   → URL: /ui5appruntime/
   → System: (local)

4. Criar Tile:
   → Tipo: Static App Launcher
   → Título: TM Planning Cockpit Lite
   → Subtítulo: Planejamento de Transporte
   → Ícone: sap-icon://shipping-status
   → Navigation Semantic Object: ZTMPC
   → Navigation Action: Display

5. Criar Group (Grupo):
   → ID: ZTMPC_GROUP
   → Título: Logística de Transporte
   → Adicionar tile ao grupo

6. Criar Catalog:
   → ID: ZTMPC_CATALOG
   → Título: TM Planning Cockpit
   → Adicionar tile e group ao catalog

7. Atribuir Catalog ao Role:
   → PFCG: abrir papel Z_TMPC_PLANNER
   → Aba Menu → Launchpad → Adicionar catalog ZTMPC_CATALOG
   → Gerar perfil de autorização
```

### 8.2 Verificação

```
1. Fazer logon com usuário que tem role Z_TMPC_PLANNER
2. Abrir SAP Fiori Launchpad
3. Verificar grupo "Logística de Transporte"
4. Verificar tile "TM Planning Cockpit Lite"
5. Clicar no tile → app abre corretamente
6. Testar navegação entre os 4 módulos
```

---

## 9. Estratégia de rollback

Caso o deploy em PRD cause problemas:

```
Opção 1: Inativar tile no Launchpad (impacto zero no backend)
  → Launchpad Designer → ocultar tile do grupo
  → Usuários não conseguem mais acessar o app
  → Dados não são afetados

Opção 2: Desregistrar OData Service (bloqueia funcionalidade)
  → /IWFND/MAINT_SERVICE → Deactivate service
  → App fica sem backend (exibe erro)

Opção 3: Transporte de rollback (reverter para versão anterior)
  → Criar transport request com versão anterior
  → Importar em PRD na janela de manutenção

Opção 4: Deletar tabelas Z (SOMENTE em último caso)
  → NUNCA fazer em PRD sem aprovação do Change Manager
  → Causa perda permanente de dados históricos
```

---

## 10. Monitoramento pós-go-live

```
Primeiros 30 dias:
  [ ] Monitorar SM21 diariamente (system log)
  [ ] Monitorar ST22 diariamente (ABAP dumps)
  [ ] Verificar tabela ZTM_PLAN_LOG: erros frequentes?
  [ ] Monitorar /IWFND/ERROR_LOG: erros OData
  [ ] Reunião semanal com key users para feedback

Métricas a acompanhar:
  - Número de FOs criadas pelo cockpit (vs. manual)
  - Número de erros no ZTM_PLAN_LOG (status = 'E')
  - Tempo médio de resposta do botão PLANEJAR (SM50/ST12)
  - Quantidade de usuários ativos

Alertas críticos:
  - Status ERROR > 10% dos planejamentos → investigar
  - Tempo resposta > 30s → verificar performance
  - Dump na classe ZCL_TMPC_PLAN_ORCHESTRATOR → corrigir urgente
```

---

## 11. Documentação de suporte

Documentos a entregar junto com o deploy:

| Documento | Audiência | Formato |
|---|---|---|
| Manual do usuário | Analistas e planejadores | PDF |
| Guia de configuração | Administrador SAP | PDF |
| Documentação técnica (este repositório) | Equipe técnica | Markdown/PDF |
| Runbook de suporte | Basis/Suporte | PDF |
| Plano de testes assinado | Gestão/Auditoria | PDF |

---

## 12. Checklist final de go-live

```
Técnico:
[ ] Todos os 11 requests importados em PRD sem erros
[ ] Tile visível no Launchpad de PRD
[ ] Teste smoke: criar 1 FO em PRD (com remessa de teste)
[ ] FO aparece em /SCMTMS/FRTORD_MONO
[ ] ZTM_PLAN_HDR e ZTM_PLAN_LOG gravados
[ ] SM21 limpo após teste smoke

Negócio:
[ ] Key users treinados (sessão de treinamento realizada)
[ ] Manual do usuário distribuído
[ ] Suporte de hipercuidado definido: 1 semana de suporte dedicado
[ ] Rollback plan documentado e aprovado

Gestão:
[ ] Change Request aprovado
[ ] Janela de manutenção confirmada
[ ] Comunicado enviado para usuários
[ ] Contato de suporte divulgado
```
