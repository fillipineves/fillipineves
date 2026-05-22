# Guia de Testes Unitários ABAP — TM Planning Cockpit Lite

## Como executar os testes

### Via ADT (ABAP Development Tools / Eclipse)
1. Abrir o projeto no Eclipse com ADT instalado
2. Navegar até a classe de teste (ex: ZCL_TMPC_CAPACITY_CHECKER_TEST)
3. Right-click → "Run As" → "ABAP Unit Test"
4. Verificar resultado no painel "ABAP Unit"

### Via SAP GUI (SE80)
1. Transação SE80
2. Abrir classe de negócio (ex: ZCL_TMPC_CAPACITY_CHECKER)
3. Menu: Utilitários → Testes ABAP → Executar
4. Verificar resultado

### Via programa de teste
Criar programa ZTMPC_RUN_TESTS:
```abap
REPORT ztmpc_run_tests.
DATA(lo_runner) = cl_abap_unit_runner=>new( ).
lo_runner->run_all( ).
```

## Classes de teste a criar

| Classe de negócio | Classe de teste |
|---|---|
| ZCL_TMPC_CONFIG_HANDLER | ZCL_TMPC_CONFIG_HANDLER_TEST |
| ZCL_TMPC_VEHICLE_HANDLER | ZCL_TMPC_VEHICLE_HANDLER_TEST |
| ZCL_TMPC_DRIVER_HANDLER | ZCL_TMPC_DRIVER_HANDLER_TEST |
| ZCL_TMPC_CAPACITY_CHECKER | ZCL_TMPC_CAPACITY_TEST |
| ZCL_TMPC_FU_FINDER | ZCL_TMPC_FU_FINDER_TEST |
| ZCL_TMPC_FU_VALIDATOR | ZCL_TMPC_FU_VALIDATOR_TEST |
| ZCL_TMPC_PLAN_LOG_WRITER | ZCL_TMPC_LOG_WRITER_TEST |

## Critério de qualidade
- Mínimo 80% de cobertura de código
- 0 falhas antes do transporte para QA
- Testes de borda: entrada nula, valor máximo, valor negativo
