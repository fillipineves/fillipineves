# DDIC — Tabelas Z do TM Planning Cockpit Lite

Criar as tabelas abaixo na transação SE11 do sistema SAP.
Detalhamento completo: /docs/03-tabelas-z.md

## Ordem de criação

1. Domínios (ZDO_TMPC_*)
2. Data Elements (ZDE_TMPC_*)
3. Tabelas:
   - ZTMPC_CONFIG
   - ZTMPC_DOCTYPE
   - ZTMPC_VEHICLE
   - ZTMPC_VEHICLE_TYPE
   - ZTMPC_DRIVER
   - ZTM_PLAN_HDR
   - ZTM_PLAN_ITEM
   - ZTM_PLAN_LOG
4. Índices secundários (ver docs/03-tabelas-z.md)
5. Customer Includes: CI_ZTM_PLAN_HDR, CI_ZTM_PLAN_ITEM, CI_ZTM_PLAN_LOG
6. Objetos de numeração: ZTMPC_VH, ZTMPC_DR, ZTMPC_PL (transação SNRO)
