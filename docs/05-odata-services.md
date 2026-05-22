# Etapa 5 — OData Services
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Visão geral

OData (Open Data Protocol) é o protocolo REST que conecta o backend ABAP ao frontend SAPUI5. No SAP, os serviços OData são criados via **SAP Gateway** e expostos no namespace `/sap/opu/odata/sap/`.

### Estrutura de um serviço OData SAP

```
SEGW (Service Builder)
    ├── MPC (Model Provider Class)    → define entidades e navegações
    ├── MPC_EXT                       → extensão customizada do MPC
    ├── DPC (Data Provider Class)     → lógica de CRUD gerada
    └── DPC_EXT                       → nossa lógica customizada (aqui entra o código)
```

**Regra de ouro:** Nunca editar MPC e DPC diretamente. Sempre usar MPC_EXT e DPC_EXT. Se o serviço for regerado, o MPC/DPC é sobrescrito, mas o MPC_EXT e DPC_EXT são preservados.

---

## 2. Serviços OData do projeto

| Service Name | URL | Módulo |
|---|---|---|
| ZTMPC_CONFIG_SRV | /sap/opu/odata/sap/ZTMPC_CONFIG_SRV | Módulo 1 |
| ZTMPC_MASTER_SRV | /sap/opu/odata/sap/ZTMPC_MASTER_SRV | Módulo 2 |
| ZTMPC_PLAN_SRV | /sap/opu/odata/sap/ZTMPC_PLAN_SRV | Módulo 3 |
| ZTMPC_FO_SRV | /sap/opu/odata/sap/ZTMPC_FO_SRV | Módulo 4 |

---

## 3. ZTMPC_CONFIG_SRV — Serviço de Configurações

### 3.1 Entidades

| EntitySet | Operações | CDS / Tabela base |
|---|---|---|
| ConfigSet | GET, PUT | ZCDS_TMPC_CONFIG |
| DocTypeSet | GET, POST, PUT | ZTMPC_DOCTYPE |

### 3.2 Modelo de dados (EntityType)

**ConfigType:**
```xml
<EntityType Name="ConfigType">
  <Key><PropertyRef Name="ParamName"/></Key>
  <Property Name="ParamName"   Type="Edm.String" MaxLength="30" Nullable="false"/>
  <Property Name="ParamValue"  Type="Edm.String" MaxLength="50"/>
  <Property Name="ParamDesc"   Type="Edm.String" MaxLength="100"/>
  <Property Name="ChangedBy"   Type="Edm.String" MaxLength="12"/>
  <Property Name="ChangedAt"   Type="Edm.DateTime"/>
</EntityType>
```

**DocTypeType:**
```xml
<EntityType Name="DocTypeType">
  <Key><PropertyRef Name="DocType"/></Key>
  <Property Name="DocType"     Type="Edm.String" MaxLength="4"   Nullable="false"/>
  <Property Name="Description" Type="Edm.String" MaxLength="50"/>
  <Property Name="Active"      Type="Edm.Boolean"/>
  <Property Name="ChangedBy"   Type="Edm.String" MaxLength="12"/>
  <Property Name="ChangedAt"   Type="Edm.DateTime"/>
</EntityType>
```

### 3.3 DPC_EXT — Implementação

**Classe:** `ZCL_ZTMPC_CONFIG_SRV_DPC_EXT`

```abap
CLASS zcl_ztmpc_config_srv_dpc_ext DEFINITION
  INHERITING FROM zcl_ztmpc_config_srv_dpc
  PUBLIC.

  PUBLIC SECTION.
    " GET lista de configurações
    METHODS configset_get_entityset REDEFINITION.
    " PUT - Salvar configuração
    METHODS configset_update_entity REDEFINITION.
    " GET - Tipos de documento
    METHODS doctypeset_get_entityset REDEFINITION.
    " PUT - Atualizar tipo de documento
    METHODS doctypeset_update_entity REDEFINITION.

  PRIVATE SECTION.
    DATA: mo_config_handler TYPE REF TO zcl_tmpc_config_handler.
ENDCLASS.

CLASS zcl_ztmpc_config_srv_dpc_ext IMPLEMENTATION.

  METHOD configset_get_entityset.
    " Instanciar handler
    CREATE OBJECT mo_config_handler.
    " Buscar todas configurações
    DATA(lt_configs) = mo_config_handler->get_all_configs( ).
    " Mapear para estrutura OData
    LOOP AT lt_configs INTO DATA(ls_config).
      APPEND CORRESPONDING #( ls_config ) TO et_entityset.
    ENDLOOP.
  ENDMETHOD.

  METHOD configset_update_entity.
    " Ler dados do body da requisição
    DATA(ls_config) = CORRESPONDING ztmpc_config( io_data_provider->get_odata_entry( ) ).
    " Gravar via handler
    CREATE OBJECT mo_config_handler.
    TRY.
      mo_config_handler->save_config( ls_config ).
      " Retornar entidade atualizada
      er_entity = CORRESPONDING #( ls_config ).
    CATCH zcx_tmpc_validation INTO DATA(lx_error).
      RAISE EXCEPTION TYPE /iwbep/cx_mgw_busi_exception
        EXPORTING
          message = lx_error->get_text( ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
```

---

## 4. ZTMPC_MASTER_SRV — Serviço de Cadastros

### 4.1 Entidades

| EntitySet | Operações | Descrição |
|---|---|---|
| VehicleSet | GET, POST, PUT, DELETE* | CRUD de veículos |
| DriverSet | GET, POST, PUT, DELETE* | CRUD de motoristas |
| VehicleTypeSet | GET | Value help de tipos de veículo |

\* DELETE = soft delete (status = 'I')

### 4.2 Modelo de dados

**VehicleType:**
```xml
<EntityType Name="VehicleType">
  <Key><PropertyRef Name="VehicleId"/></Key>
  <Property Name="VehicleId"       Type="Edm.String"  MaxLength="10" Nullable="false"/>
  <Property Name="Plate"           Type="Edm.String"  MaxLength="10" Nullable="false"/>
  <Property Name="VehicleType"     Type="Edm.String"  MaxLength="4"/>
  <Property Name="CapacityWeight"  Type="Edm.Decimal" Precision="13" Scale="3"/>
  <Property Name="CapacityVolume"  Type="Edm.Decimal" Precision="13" Scale="3"/>
  <Property Name="CarrierId"       Type="Edm.String"  MaxLength="10"/>
  <Property Name="CarrierName"     Type="Edm.String"  MaxLength="80"/>
  <Property Name="Observations"    Type="Edm.String"  MaxLength="255"/>
  <Property Name="Status"          Type="Edm.String"  MaxLength="1"/>
  <Property Name="CreatedBy"       Type="Edm.String"  MaxLength="12"/>
  <Property Name="CreatedAt"       Type="Edm.DateTime"/>
  <Property Name="ChangedBy"       Type="Edm.String"  MaxLength="12"/>
  <Property Name="ChangedAt"       Type="Edm.DateTime"/>
</EntityType>
```

**DriverType:**
```xml
<EntityType Name="DriverType">
  <Key><PropertyRef Name="DriverId"/></Key>
  <Property Name="DriverId"       Type="Edm.String" MaxLength="10" Nullable="false"/>
  <Property Name="FullName"       Type="Edm.String" MaxLength="80" Nullable="false"/>
  <Property Name="Document"       Type="Edm.String" MaxLength="14" Nullable="false"/>
  <Property Name="Phone"          Type="Edm.String" MaxLength="20"/>
  <Property Name="Cnh"            Type="Edm.String" MaxLength="11" Nullable="false"/>
  <Property Name="CnhCategory"    Type="Edm.String" MaxLength="2"/>
  <Property Name="CnhExpiry"      Type="Edm.DateTime"/>
  <Property Name="CarrierId"      Type="Edm.String" MaxLength="10"/>
  <Property Name="CarrierName"    Type="Edm.String" MaxLength="80"/>
  <Property Name="Status"         Type="Edm.String" MaxLength="1"/>
  <Property Name="CreatedBy"      Type="Edm.String" MaxLength="12"/>
  <Property Name="CreatedAt"      Type="Edm.DateTime"/>
</EntityType>
```

### 4.3 DPC_EXT — Implementação (Veículos)

```abap
CLASS zcl_ztmpc_master_srv_dpc_ext DEFINITION
  INHERITING FROM zcl_ztmpc_master_srv_dpc
  PUBLIC.
  PUBLIC SECTION.
    METHODS vehicleset_get_entityset REDEFINITION.
    METHODS vehicleset_get_entity     REDEFINITION.
    METHODS vehicleset_create_entity  REDEFINITION.
    METHODS vehicleset_update_entity  REDEFINITION.
    METHODS vehicleset_delete_entity  REDEFINITION.
    METHODS driverset_get_entityset   REDEFINITION.
    METHODS driverset_create_entity   REDEFINITION.
    METHODS driverset_update_entity   REDEFINITION.
    METHODS driverset_delete_entity   REDEFINITION.
ENDCLASS.

CLASS zcl_ztmpc_master_srv_dpc_ext IMPLEMENTATION.

  METHOD vehicleset_get_entityset.
    DATA(lo_handler) = NEW zcl_tmpc_vehicle_handler( ).
    " Extrair filtros do OData query options
    DATA(ls_filters) = zcl_tmpc_odata_helper=>extract_filters( it_filter_select_options ).
    " Buscar com filtros
    DATA(lt_vehicles) = lo_handler->get_list(
      iv_status    = ls_filters-status
      iv_carrier   = ls_filters-carrier_id
      iv_plate     = ls_filters-plate
    ).
    et_entityset = CORRESPONDING #( lt_vehicles ).
  ENDMETHOD.

  METHOD vehicleset_create_entity.
    DATA(lo_handler) = NEW zcl_tmpc_vehicle_handler( ).
    DATA(ls_vehicle) = CORRESPONDING ztmpc_vehicle( io_data_provider->get_odata_entry( ) ).
    TRY.
      DATA(lv_id) = lo_handler->create( ls_vehicle ).
      er_entity-vehicle_id = lv_id.
    CATCH zcx_tmpc_validation INTO DATA(lx_err).
      RAISE EXCEPTION TYPE /iwbep/cx_mgw_busi_exception
        EXPORTING message = lx_err->get_text( ).
    ENDTRY.
  ENDMETHOD.

  METHOD vehicleset_delete_entity.
    " Soft delete — não apaga, apenas inativa
    DATA(lo_handler) = NEW zcl_tmpc_vehicle_handler( ).
    DATA(lv_vehicle_id) = it_key_tab[ name = 'VehicleId' ]-value.
    lo_handler->deactivate( lv_vehicle_id ).
  ENDMETHOD.

ENDCLASS.
```

---

## 5. ZTMPC_PLAN_SRV — Serviço de Planejamento

Este é o serviço mais complexo. Inclui leitura de documentos e a **Function Import** para executar o planejamento.

### 5.1 Entidades e Function Imports

| Tipo | Nome | Operação | Descrição |
|---|---|---|---|
| EntitySet | DocumentSet | GET | Documentos a planejar |
| EntitySet | VehicleValueSet | GET | Value help de veículos (F4) |
| EntitySet | DriverValueSet | GET | Value help de motoristas (F4) |
| Function Import | ExecutePlanning | POST | Executa o fluxo PLANEJAR |

### 5.2 Function Import — ExecutePlanning

A Function Import é a operação mais importante. Ela recebe a seleção do usuário e retorna o resultado.

**Definição no SEGW:**
```xml
<FunctionImport Name="ExecutePlanning" ReturnType="PlanningResultType" m:HttpMethod="POST">
  <Parameter Name="Documents"  Type="Edm.String" Mode="In"/>  <!-- JSON array de remessas -->
  <Parameter Name="VehicleId"  Type="Edm.String" Mode="In" MaxLength="10"/>
  <Parameter Name="DriverId"   Type="Edm.String" Mode="In" MaxLength="10"/>
</FunctionImport>
```

**Tipo de retorno:**
```xml
<ComplexType Name="PlanningResultType">
  <Property Name="Success"    Type="Edm.Boolean"/>
  <Property Name="FoNumber"   Type="Edm.String" MaxLength="35"/>
  <Property Name="PlanId"     Type="Edm.String" MaxLength="22"/>
  <Property Name="Message"    Type="Edm.String" MaxLength="255"/>
  <Property Name="ErrorCount" Type="Edm.Int32"/>
</ComplexType>
```

### 5.3 DPC_EXT — Implementação do ExecutePlanning

```abap
CLASS zcl_ztmpc_plan_srv_dpc_ext DEFINITION
  INHERITING FROM zcl_ztmpc_plan_srv_dpc
  PUBLIC.
  PUBLIC SECTION.
    METHODS documentset_get_entityset    REDEFINITION.
    METHODS vehiclevalueset_get_entityset REDEFINITION.
    METHODS drivervalueset_get_entityset  REDEFINITION.
    " Function Import
    METHODS executeplanning_fi_post      REDEFINITION.
ENDCLASS.

CLASS zcl_ztmpc_plan_srv_dpc_ext IMPLEMENTATION.

  METHOD documentset_get_entityset.
    " Extrair filtros do request OData
    DATA: lv_doc_type    TYPE char4,
          lv_ship_point  TYPE char4,
          lv_customer    TYPE char10,
          lv_date_from   TYPE dats,
          lv_date_to     TYPE dats.

    LOOP AT it_filter_select_options INTO DATA(ls_filter).
      CASE ls_filter-property.
        WHEN 'ShippingPoint'. lv_ship_point = ls_filter-select_options[ 1 ]-low.
        WHEN 'CustomerId'.    lv_customer   = ls_filter-select_options[ 1 ]-low.
        WHEN 'DeliveryDate'.
          lv_date_from = ls_filter-select_options[ 1 ]-low.
          lv_date_to   = ls_filter-select_options[ 1 ]-high.
      ENDCASE.
    ENDLOOP.

    " Ler configuração para saber tipo de busca
    DATA(lo_config) = NEW zcl_tmpc_config_handler( ).
    DATA(lv_search_type) = lo_config->get_param( 'SEARCH_DATE_TYPE' ).

    " Buscar documentos via CDS
    SELECT FROM zcds_tmpc_delivery
      FIELDS *
      WHERE shipping_point = @lv_ship_point
        AND delivery_date >= @lv_date_from
        AND delivery_date <= @lv_date_to
      INTO TABLE @DATA(lt_documents).

    et_entityset = CORRESPONDING #( lt_documents ).
  ENDMETHOD.

  METHOD executeplanning_fi_post.
    " Ler parâmetros da Function Import
    DATA(lv_documents)  = it_parameter[ name = 'Documents' ]-value.
    DATA(lv_vehicle_id) = it_parameter[ name = 'VehicleId' ]-value.
    DATA(lv_driver_id)  = it_parameter[ name = 'DriverId'  ]-value.

    " Deserializar JSON de documentos
    DATA lt_documents TYPE STANDARD TABLE OF char10.
    /ui2/cl_json=>deserialize(
      EXPORTING json = lv_documents
      CHANGING  data = lt_documents ).

    " Verificar autorização
    AUTHORITY-CHECK OBJECT 'ZTMPC_AUT'
      ID 'ZTMPC_MOD' FIELD 'PLAN'
      ID 'ACTVT'     FIELD '01'.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE /iwbep/cx_mgw_busi_exception
        EXPORTING message = 'Sem autorização para executar planejamento.'.
    ENDIF.

    " Chamar orquestrador
    DATA(lo_orchestrator) = NEW zcl_tmpc_plan_orchestrator( ).
    TRY.
      DATA(ls_result) = lo_orchestrator->execute(
        it_documents  = lt_documents
        iv_vehicle_id = lv_vehicle_id
        iv_driver_id  = lv_driver_id
      ).
      " Preencher retorno OData
      er_data = VALUE #(
        success     = ls_result-success
        fo_number   = ls_result-fo_number
        plan_id     = ls_result-plan_id
        message     = ls_result-message
        error_count = ls_result-error_count
      ).
    CATCH zcx_tmpc_validation INTO DATA(lx_val).
      er_data = VALUE #(
        success     = abap_false
        message     = lx_val->get_text( )
        error_count = 1
      ).
    CATCH zcx_tmpc_base INTO DATA(lx_base).
      " Log técnico
      MESSAGE lx_base->get_text( ) TYPE 'E'.
      er_data = VALUE #(
        success = abap_false
        message = 'Erro técnico. Contate o administrador.'
      ).
    ENDTRY.
  ENDMETHOD.

ENDCLASS.
```

---

## 6. ZTMPC_FO_SRV — Serviço de FOs Planejadas

### 6.1 Entidades

| EntitySet | Operações | Descrição |
|---|---|---|
| FOSet | GET | Lista e detalhe de FOs |
| FOItemSet | GET | Itens da FO (navigation) |
| FOCostSet | GET | Custos standard da FO |
| FOLogSet | GET | Logs do planejamento |

### 6.2 Navegações (AssociationSets)

```xml
<!-- FO → Itens -->
<Association Name="FOToItems">
  <End Type="FOType"     Multiplicity="1" Role="FromFO"/>
  <End Type="FOItemType" Multiplicity="*" Role="ToItems"/>
  <ReferentialConstraint>
    <Principal Role="FromFO">   <PropertyRef Name="PlanId"/> </Principal>
    <Dependent Role="ToItems">  <PropertyRef Name="PlanId"/> </Dependent>
  </ReferentialConstraint>
</Association>

<!-- FO → Custos -->
<Association Name="FOToCosts">
  <End Type="FOType"     Multiplicity="1" Role="FromFO"/>
  <End Type="FOCostType" Multiplicity="*" Role="ToCosts"/>
  <ReferentialConstraint>
    <Principal Role="FromFO">  <PropertyRef Name="TorId"/>  </Principal>
    <Dependent Role="ToCosts"> <PropertyRef Name="TorId"/>  </Dependent>
  </ReferentialConstraint>
</Association>

<!-- FO → Logs -->
<Association Name="FOToLogs">
  <End Type="FOType"    Multiplicity="1" Role="FromFO"/>
  <End Type="FOLogType" Multiplicity="*" Role="ToLogs"/>
  <ReferentialConstraint>
    <Principal Role="FromFO">  <PropertyRef Name="PlanId"/> </Principal>
    <Dependent Role="ToLogs">  <PropertyRef Name="PlanId"/> </Dependent>
  </ReferentialConstraint>
</Association>
```

### 6.3 DPC_EXT — Implementação (FOCostSet)

O detalhe mais importante: custos são buscados do SAP TM standard, sem tabela Z.

```abap
METHOD focostset_get_entityset.
  " Obter TOR_ID do filtro (navigation ou query)
  DATA(lv_tor_id) = zcl_tmpc_odata_helper=>get_nav_key(
    it_navigation_path = it_navigation_path
    iv_entity_name     = 'FOSet'
    iv_property        = 'TorId'
  ).

  " Buscar custos via classe de leitura
  DATA(lo_cost_reader) = NEW zcl_tmpc_cost_reader( ).
  DATA(lt_costs) = lo_cost_reader->get_fo_costs( lv_tor_id ).

  " Mapear para OData
  LOOP AT lt_costs INTO DATA(ls_cost).
    APPEND VALUE #(
      tor_id          = ls_cost-tor_id
      charge_type     = ls_cost-charge_type
      charge_desc     = ls_cost-charge_desc
      amount          = ls_cost-amount
      currency        = ls_cost-currency
      calc_base       = ls_cost-calc_base
      carrier_id      = ls_cost-carrier_id
      calc_status     = ls_cost-calc_status
      calc_date       = ls_cost-calc_date
    ) TO et_entityset.
  ENDLOOP.
ENDMETHOD.
```

---

## 7. Registro e ativação dos serviços

### 7.1 Passos para ativar no SAP Gateway

```
1. Transação SEGW (Service Builder)
   → Criar projeto: ZTMPC_CONFIG_SRV
   → Importar entidades (via CDS ou definição manual)
   → Gerar MPC e DPC
   → Implementar DPC_EXT

2. Transação /IWFND/MAINT_SERVICE (Maint. of Gateway Services)
   → Add Service
   → System Alias: LOCAL
   → Service Name: ZTMPC_CONFIG_SRV
   → Versão: 1
   → Adicionar para todos os mandantes relevantes

3. Teste: /IWFND/GW_CLIENT
   → URL: /sap/opu/odata/sap/ZTMPC_CONFIG_SRV/$metadata
   → Verificar metadata XML sem erros
   → Testar: /ConfigSet?$format=json
```

### 7.2 Sequência de ativação

```
1. ZTMPC_CONFIG_SRV   (mais simples — validar base primeiro)
2. ZTMPC_MASTER_SRV   (CRUD simples)
3. ZTMPC_FO_SRV       (consulta — sem escrita)
4. ZTMPC_PLAN_SRV     (mais complexo — validar por último)
```

---

## 8. Boas práticas implementadas

| Prática | Implementação |
|---|---|
| Nunca editar DPC/MPC base | Apenas DPC_EXT e MPC_EXT |
| Tratamento de erro | Sempre CATCH → /iwbep/cx_mgw_busi_exception |
| Paginação | $top/$skip nativos do OData |
| CSRF Token | Habilitado por padrão no Gateway |
| Performance | SELECT via CDS (nunca SELECT direto no DPC_EXT) |
| Autorização | AUTHORITY-CHECK antes de toda operação de escrita |
| Logging | Erros técnicos em SM21 via MESSAGE TYPE 'E' |

---

## 9. URLs de teste por serviço

```
Configurações:
GET  /sap/opu/odata/sap/ZTMPC_CONFIG_SRV/ConfigSet
PUT  /sap/opu/odata/sap/ZTMPC_CONFIG_SRV/ConfigSet('PLANNING_BY')

Veículos:
GET  /sap/opu/odata/sap/ZTMPC_MASTER_SRV/VehicleSet
POST /sap/opu/odata/sap/ZTMPC_MASTER_SRV/VehicleSet
GET  /sap/opu/odata/sap/ZTMPC_MASTER_SRV/VehicleSet('VH001')

Planejamento:
GET  /sap/opu/odata/sap/ZTMPC_PLAN_SRV/DocumentSet?$filter=ShippingPoint eq '0001'
POST /sap/opu/odata/sap/ZTMPC_PLAN_SRV/ExecutePlanning

FOs Planejadas:
GET  /sap/opu/odata/sap/ZTMPC_FO_SRV/FOSet
GET  /sap/opu/odata/sap/ZTMPC_FO_SRV/FOSet('PLAN001')/FOItemSet
GET  /sap/opu/odata/sap/ZTMPC_FO_SRV/FOSet('PLAN001')/FOCostSet
GET  /sap/opu/odata/sap/ZTMPC_FO_SRV/FOSet('PLAN001')/FOLogSet
```
