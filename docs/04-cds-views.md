# Etapa 4 — CDS Views
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Visão geral e estratégia

### O que é uma CDS View?

CDS (Core Data Services) é a camada de "visões semânticas" do SAP ABAP. Em vez de escrever SELECT diretamente nas classes ABAP, define-se a lógica de leitura em uma CDS View. O OData então consome essa view.

**Vantagens:**
- Performance: o banco de dados otimiza as queries
- Reuso: várias camadas consomem a mesma view
- Anotações Fiori: as views carregam metadados de UI diretamente
- Upgrade safety: não acessamos tabelas standard diretamente no código

### Camadas de CDS no projeto

```
Nível 3: CDS de Exposição (OData)     → @OData.publish: true
               │
               │ consome
               ▼
Nível 2: CDS de Composição (Join)     → joins entre tabelas Z e standard
               │
               │ consome
               ▼
Nível 1: CDS Base (tabela única)      → uma tabela Z ou standard
```

---

## 2. CDS Base — Tabelas Z

---

### 2.1 ZCDS_TMPC_CONFIG — Configurações

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_CFG'
@AbapCatalog.compiler.compareFilter: true
@AbapCatalog.preserveKey: true
@AccessControl.authorizationCheck: #NOT_REQUIRED
@EndUserText.label: 'TM Cockpit - Configurações'
@AbapCatalog.buffering.status: #ACTIVE
@AbapCatalog.buffering.type: #FULL

define view ZCDS_TMPC_CONFIG
  as select from ztmpc_config
{
  key mandt        as Mandt,
  key param_name   as ParamName,
      param_value  as ParamValue,
      param_desc   as ParamDesc,
      changed_by   as ChangedBy,
      changed_at   as ChangedAt
}
```

**Por que buffer ativo aqui?**
Configurações são lidas em TODA requisição do módulo 3. Com buffer full, a segunda leitura vem da memória — sem ir ao banco.

---

### 2.2 ZCDS_TMPC_VEHICLE — Veículos

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_VH'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Veículos'
@Metadata.allowExtensions: true

define view ZCDS_TMPC_VEHICLE
  as select from ztmpc_vehicle
{
  key mandt          as Mandt,
  key vehicle_id     as VehicleId,
      plate          as Plate,
      vehicle_type   as VehicleType,
      capacity_weight as CapacityWeight,
      capacity_volume as CapacityVolume,
      carrier_id     as CarrierId,
      carrier_name   as CarrierName,
      observations   as Observations,
      status         as Status,
      created_by     as CreatedBy,
      created_at     as CreatedAt,
      changed_by     as ChangedBy,
      changed_at     as ChangedAt
}
where status = 'A'   -- Somente ativos por padrão (pode ser removido na extensão)
```

---

### 2.3 ZCDS_TMPC_DRIVER — Motoristas

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_DRV'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Motoristas'
@Metadata.allowExtensions: true

define view ZCDS_TMPC_DRIVER
  as select from ztmpc_driver
{
  key mandt         as Mandt,
  key driver_id     as DriverId,
      full_name     as FullName,
      document      as Document,
      phone         as Phone,
      cnh           as Cnh,
      cnh_category  as CnhCategory,
      cnh_expiry    as CnhExpiry,
      carrier_id    as CarrierId,
      carrier_name  as CarrierName,
      status        as Status,
      created_by    as CreatedBy,
      created_at    as CreatedAt,
      changed_by    as ChangedBy,
      changed_at    as ChangedAt
}
where status = 'A'
```

---

### 2.4 ZCDS_TMPC_PLAN_HDR — Cabeçalho planejamento (Base)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_PHDR'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Planejamento Cabeçalho Base'

define view ZCDS_TMPC_PLAN_HDR
  as select from ztm_plan_hdr
{
  key mandt                 as Mandt,
  key plan_id               as PlanId,
      tor_id                as TorId,
      fo_number             as FoNumber,
      vehicle_id            as VehicleId,
      plate                 as Plate,
      driver_id             as DriverId,
      driver_name           as DriverName,
      carrier_id            as CarrierId,
      carrier_name          as CarrierName,
      source_location       as SourceLocation,
      destination_location  as DestinationLocation,
      total_weight          as TotalWeight,
      total_volume          as TotalVolume,
      total_freight_cost    as TotalFreightCost,
      currency              as Currency,
      fo_status             as FoStatus,
      status                as Status,
      created_by            as CreatedBy,
      created_at            as CreatedAt,
      changed_by            as ChangedBy,
      changed_at            as ChangedAt
}
```

---

### 2.5 ZCDS_TMPC_PLAN_ITEM — Itens planejamento (Base)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_PITM'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Planejamento Itens Base'

define view ZCDS_TMPC_PLAN_ITEM
  as select from ztm_plan_item
{
  key mandt                as Mandt,
  key plan_id              as PlanId,
  key item_num             as ItemNum,
      delivery             as Delivery,
      sales_order          as SalesOrder,
      nf_number            as NfNumber,
      nf_series            as NfSeries,
      fu_number            as FuNumber,
      material             as Material,
      material_desc        as MaterialDesc,
      quantity             as Quantity,
      quantity_unit        as QuantityUnit,
      weight               as Weight,
      volume               as Volume,
      customer             as Customer,
      customer_name        as CustomerName,
      source_location      as SourceLocation,
      destination_location as DestinationLocation,
      delivery_status      as DeliveryStatus,
      status               as Status
}
```

---

### 2.6 ZCDS_TMPC_PLAN_LOG — Log planejamento (Base)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_PLOG'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Log de Planejamento'

define view ZCDS_TMPC_PLAN_LOG
  as select from ztm_plan_log
{
  key mandt        as Mandt,
  key plan_id      as PlanId,
  key log_num      as LogNum,
      step         as Step,
      step_desc    as StepDesc,
      status       as Status,
      message      as Message,
      tech_message as TechMessage,
      created_by   as CreatedBy,
      created_at   as CreatedAt
}
```

---

## 3. CDS de Composição — Joins com tabelas Standard

---

### 3.1 ZCDS_TMPC_DELIVERY — Remessas para planejamento

Esta é a CDS mais importante do Módulo 3. Ela busca as remessas abertas a planejar, fazendo join com as tabelas SAP TM para obter a Freight Unit vinculada.

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_DLV'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Remessas para Planejamento'
@Metadata.allowExtensions: true

define view ZCDS_TMPC_DELIVERY
  as select from likp  as Delivery           -- Delivery header
  left outer join lips as DeliveryItem
    on  DeliveryItem.mandt = Delivery.mandt
    and DeliveryItem.vbeln = Delivery.vbeln

  -- Join com TM: referência ao documento de origem
  left outer join /scmtms/d_torref as TorRef
    on  TorRef.mandt    = Delivery.mandt
    and TorRef.ref_doc  = Delivery.vbeln    -- número remessa
    and TorRef.ref_type = 'OUTBDLV'         -- tipo referência outbound delivery

  -- Freight Unit vinculada
  left outer join /scmtms/d_tu as FreightUnit
    on  FreightUnit.mandt  = TorRef.mandt
    and FreightUnit.tor_id = TorRef.tu_id

  -- Dados do cliente
  inner join kna1 as Customer
    on  Customer.mandt  = Delivery.mandt
    and Customer.kunnr  = Delivery.kunnr

{
  key Delivery.mandt            as Mandt,
  key Delivery.vbeln            as Delivery,
      Delivery.vkorg            as SalesOrg,
      Delivery.vstel            as ShippingPoint,
      Delivery.werks            as Plant,
      Delivery.kunnr            as CustomerId,
      Customer.name1            as CustomerName,
      Delivery.lfdat            as DeliveryDate,
      Delivery.lddat            as LoadingDate,
      Delivery.wadat_ist        as GoodsIssueDate,
      Delivery.erdat            as CreatedDate,

      -- Freight Unit
      FreightUnit.tor_id        as FuTorId,
      FreightUnit.tor_num       as FuNumber,
      FreightUnit.tor_cat       as FuCategory,
      FreightUnit.tor_status    as FuStatus,

      -- Origem e destino
      Delivery.werks            as SourcePlant,
      Delivery.vstel            as SourceShippingPoint,
      Delivery.kunnr            as DestinationCustomer,

      -- Agregados (peso/volume total da remessa)
      sum(DeliveryItem.brgew)   as TotalWeight,
      sum(DeliveryItem.volum)   as TotalVolume,
      DeliveryItem.gewei        as WeightUnit,
      DeliveryItem.voleh        as VolumeUnit,

      -- Status
      Delivery.kostk            as OverallStatus
}
group by
  Delivery.mandt, Delivery.vbeln, Delivery.vkorg, Delivery.vstel,
  Delivery.werks, Delivery.kunnr, Customer.name1, Delivery.lfdat,
  Delivery.lddat, Delivery.wadat_ist, Delivery.erdat,
  FreightUnit.tor_id, FreightUnit.tor_num, FreightUnit.tor_cat,
  FreightUnit.tor_status, Delivery.kostk, DeliveryItem.gewei,
  DeliveryItem.voleh
```

---

### 3.2 ZCDS_TMPC_FO_MAIN — FOs Planejadas (Composição)

View de composição para o Módulo 4. Combina dados das tabelas Z com dados standard da Freight Order.

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_FOMAIN'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - FOs Planejadas (Composição)'
@Metadata.allowExtensions: true

define view ZCDS_TMPC_FO_MAIN
  as select from ztm_plan_hdr as PlanHdr

  -- Freight Order standard do TM
  left outer join /scmtms/d_tor as FreightOrder
    on  FreightOrder.mandt   = PlanHdr.mandt
    and FreightOrder.tor_id  = PlanHdr.tor_id

  -- Business Partner da transportadora
  left outer join but000 as Carrier
    on  Carrier.mandt    = PlanHdr.mandt
    and Carrier.partner  = PlanHdr.carrier_id

{
  key PlanHdr.mandt               as Mandt,
  key PlanHdr.plan_id             as PlanId,
      PlanHdr.fo_number           as FoNumber,
      PlanHdr.tor_id              as TorId,

      -- Dados da FO standard
      FreightOrder.tor_type       as FoType,
      FreightOrder.tor_status     as FoStatusTm,     -- Status no TM
      PlanHdr.fo_status           as FoStatusZ,      -- Status gravado na Z
      PlanHdr.status              as PlanStatus,      -- Status do cockpit

      -- Datas
      PlanHdr.created_at          as CreatedAt,
      FreightOrder.plnd_start_dts as PlannedStartDate,
      FreightOrder.plnd_end_dts   as PlannedEndDate,

      -- Responsável
      PlanHdr.created_by          as CreatedBy,

      -- Transportadora
      PlanHdr.carrier_id          as CarrierId,
      PlanHdr.carrier_name        as CarrierName,

      -- Veículo e motorista
      PlanHdr.vehicle_id          as VehicleId,
      PlanHdr.plate               as Plate,
      PlanHdr.driver_id           as DriverId,
      PlanHdr.driver_name         as DriverName,

      -- Localidades
      PlanHdr.source_location     as SourceLocation,
      PlanHdr.destination_location as DestinationLocation,

      -- Totais
      PlanHdr.total_weight        as TotalWeight,
      PlanHdr.total_volume        as TotalVolume,
      PlanHdr.total_freight_cost  as TotalFreightCost,
      PlanHdr.currency            as Currency
}
```

---

### 3.3 ZCDS_TMPC_FO_ITEM — Itens da FO (Composição)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_FOITM'
@AbapCatalog.compiler.compareFilter: true
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Itens FO (Composição)'

define view ZCDS_TMPC_FO_ITEM
  as select from ztm_plan_item as PlanItem

  -- Dados da remessa SD
  left outer join likp as Delivery
    on  Delivery.mandt = PlanItem.mandt
    and Delivery.vbeln = PlanItem.delivery

  -- Dados do material
  left outer join mara as Material
    on  Material.mandt  = PlanItem.mandt
    and Material.matnr  = PlanItem.material

  left outer join makt as MaterialText
    on  MaterialText.mandt  = PlanItem.mandt
    and MaterialText.matnr  = PlanItem.material
    and MaterialText.spras  = $session.system_language

  -- Cliente
  left outer join kna1 as Customer
    on  Customer.mandt = PlanItem.mandt
    and Customer.kunnr = PlanItem.customer

{
  key PlanItem.mandt              as Mandt,
  key PlanItem.plan_id            as PlanId,
  key PlanItem.item_num           as ItemNum,
      PlanItem.delivery           as Delivery,
      PlanItem.sales_order        as SalesOrder,
      PlanItem.nf_number          as NfNumber,
      PlanItem.nf_series          as NfSeries,
      PlanItem.fu_number          as FuNumber,
      PlanItem.material           as Material,
      MaterialText.maktx          as MaterialDesc,  -- Desc. no idioma da sessão
      PlanItem.quantity           as Quantity,
      PlanItem.quantity_unit      as QuantityUnit,
      PlanItem.weight             as Weight,
      PlanItem.volume             as Volume,
      PlanItem.customer           as Customer,
      Customer.name1              as CustomerName,
      PlanItem.source_location    as SourceLocation,
      PlanItem.destination_location as DestinationLocation,
      Delivery.kostk              as DeliveryStatus,
      PlanItem.status             as ItemStatus
}
```

---

## 4. CDS de Exposição — OData

As CDS de exposição adicionam anotações Fiori e marcam @OData.publish para geração automática de serviço.

---

### 4.1 ZCDS_TMPC_VEHICLE_E — Veículos (Exposição OData)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_VH_E'
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Veículos (OData)'
@Metadata.allowExtensions: true

-- Anotações para Fiori List Report
@UI.headerInfo: {
  typeName: 'Veículo',
  typeNamePlural: 'Veículos',
  title: { type: #STANDARD, value: 'Plate' },
  description: { type: #STANDARD, value: 'CarrierName' }
}

@OData.publish: true

define view ZCDS_TMPC_VEHICLE_E
  as select from ZCDS_TMPC_VEHICLE
{
      @UI.lineItem: [{ position: 10, label: 'ID Veículo' }]
      @UI.selectionField: [{ position: 10 }]
  key VehicleId,

      @UI.lineItem: [{ position: 20, label: 'Placa' }]
      @UI.selectionField: [{ position: 20 }]
      Plate,

      @UI.lineItem: [{ position: 30, label: 'Tipo' }]
      VehicleType,

      @UI.lineItem: [{ position: 40, label: 'Cap. Peso (kg)' }]
      @Semantics.quantity.unitOfMeasure: 'KG'
      CapacityWeight,

      @UI.lineItem: [{ position: 50, label: 'Cap. Volume (m³)' }]
      CapacityVolume,

      @UI.lineItem: [{ position: 60, label: 'Transportadora' }]
      @UI.selectionField: [{ position: 30 }]
      CarrierId,

      CarrierName,

      @UI.lineItem: [{ position: 70, label: 'Status' }]
      @UI.selectionField: [{ position: 40 }]
      Status,

      CreatedBy,
      CreatedAt,
      ChangedBy,
      ChangedAt
}
```

---

### 4.2 ZCDS_TMPC_FO_E — FOs Planejadas (Exposição OData)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_FO_E'
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - FOs Planejadas (OData)'
@Metadata.allowExtensions: true

@UI.headerInfo: {
  typeName: 'Freight Order',
  typeNamePlural: 'Freight Orders',
  title: { type: #STANDARD, value: 'FoNumber' },
  description: { type: #STANDARD, value: 'CarrierName' }
}

@OData.publish: true

define view ZCDS_TMPC_FO_E
  as select from ZCDS_TMPC_FO_MAIN
{
      @UI.lineItem: [{ position: 10, label: 'FO Number' }]
      @UI.selectionField: [{ position: 10 }]
  key PlanId,

      @UI.lineItem: [{ position: 20, label: 'FO Number' }]
      @UI.selectionField: [{ position: 20 }]
      FoNumber,

      TorId,

      @UI.lineItem: [{ position: 30, label: 'Data Criação' }]
      @UI.selectionField: [{ position: 30 }]
      CreatedAt,

      @UI.lineItem: [{ position: 40, label: 'Criado por' }]
      CreatedBy,

      @UI.lineItem: [{ position: 50, label: 'Transportadora' }]
      @UI.selectionField: [{ position: 40 }]
      CarrierId,

      CarrierName,

      @UI.lineItem: [{ position: 60, label: 'Placa' }]
      @UI.selectionField: [{ position: 50 }]
      Plate,

      @UI.lineItem: [{ position: 70, label: 'Motorista' }]
      @UI.selectionField: [{ position: 60 }]
      DriverName,

      @UI.lineItem: [{ position: 80, label: 'Origem' }]
      SourceLocation,

      @UI.lineItem: [{ position: 90, label: 'Destino' }]
      DestinationLocation,

      @UI.lineItem: [{ position: 100, label: 'Peso Total (kg)' }]
      TotalWeight,

      @UI.lineItem: [{ position: 110, label: 'Volume Total (m³)' }]
      TotalVolume,

      @UI.lineItem: [{ position: 120, label: 'Status FO' }]
      @UI.selectionField: [{ position: 70 }]
      FoStatusTm,

      @UI.lineItem: [{ position: 130, label: 'Status Planej.' }]
      @UI.selectionField: [{ position: 80 }]
      PlanStatus,

      @UI.lineItem: [{ position: 140, label: 'Custo Frete' }]
      @Semantics.amount.currencyCode: 'Currency'
      TotalFreightCost,

      @Semantics.currencyCode: true
      Currency,

      FoType,
      PlannedStartDate,
      PlannedEndDate,
      VehicleId,
      DriverId
}
```

---

## 5. CDS para Módulo 3 — Planejamento (Exposição)

```abap
@AbapCatalog.sqlViewName: 'ZTMPC_V_PLAN_E'
@AccessControl.authorizationCheck: #CHECK
@EndUserText.label: 'TM Cockpit - Documentos para Planejamento (OData)'
@Metadata.allowExtensions: true

@OData.publish: true

define view ZCDS_TMPC_PLAN_DOC_E
  as select from ZCDS_TMPC_DELIVERY
{
      @UI.lineItem: [{ position: 10, label: 'Remessa' }]
      @UI.selectionField: [{ position: 10 }]
  key Delivery,

      @UI.lineItem: [{ position: 20, label: 'Cliente' }]
      @UI.selectionField: [{ position: 20 }]
      CustomerId,

      CustomerName,

      @UI.lineItem: [{ position: 30, label: 'Origem' }]
      @UI.selectionField: [{ position: 30 }]
      SourcePlant,

      @UI.lineItem: [{ position: 40, label: 'Destino' }]
      DestinationCustomer,

      @UI.lineItem: [{ position: 50, label: 'Peso (kg)' }]
      TotalWeight,
      WeightUnit,

      @UI.lineItem: [{ position: 60, label: 'Volume (m³)' }]
      TotalVolume,
      VolumeUnit,

      @UI.lineItem: [{ position: 70, label: 'Freight Unit' }]
      FuNumber,

      @UI.lineItem: [{ position: 80, label: 'Status FU' }]
      FuStatus,

      @UI.selectionField: [{ position: 40 }]
      ShippingPoint,

      @UI.selectionField: [{ position: 50 }]
      DeliveryDate,

      OverallStatus,
      LoadingDate,
      GoodsIssueDate,
      CreatedDate,
      FuTorId,
      FuCategory
}
```

---

## 6. Access Control (DCL)

Para cada CDS de exposição, criar um objeto DCL correspondente que restringe o acesso ao objeto de autorização Z.

### ZCDS_TMPC_VEHICLE_E — DCL

```abap
@EndUserText.label: 'DCL - Veículos TM Cockpit'
@MappingRole: true

define role ZCDS_TMPC_VEHICLE_E {
  grant select on ZCDS_TMPC_VEHICLE_E
    where ( ZTMPC_MOD = 'MAST' and ACTVT in ( '01', '02', '03', '06' ) )
       or ( ZTMPC_MOD = 'PLAN' and ACTVT = '03' );
}
```

### ZCDS_TMPC_FO_E — DCL

```abap
@EndUserText.label: 'DCL - FOs Planejadas TM Cockpit'
@MappingRole: true

define role ZCDS_TMPC_FO_E {
  grant select on ZCDS_TMPC_FO_E
    where ( ZTMPC_MOD in ( 'PLAN', 'FO' ) and ACTVT = '03' );
}
```

---

## 7. Checklist de desenvolvimento CDS

```
Para cada CDS View, realizar:

[ ] 1. Criar CDS base (tabela única)
[ ] 2. Ativar e verificar dados com Data Preview (SE11 ou BAS)
[ ] 3. Criar CDS de composição (joins)
[ ] 4. Testar queries com filtros esperados
[ ] 5. Criar CDS de exposição com anotações @UI
[ ] 6. Criar DCL correspondente
[ ] 7. Testar acesso com usuário de teste (role configurado)
[ ] 8. Verificar performance com EXPLAIN PLAN (ST05)
[ ] 9. Incluir no pacote ZTMPC_CDS
[ ] 10. Transportar junto com tabelas DDIC
```

---

## 8. Sequência de ativação (importante)

A ativação deve seguir a ordem de dependência:

```
1. ZCDS_TMPC_CONFIG        (base — sem dependências)
2. ZCDS_TMPC_VEHICLE       (base)
3. ZCDS_TMPC_DRIVER        (base)
4. ZCDS_TMPC_PLAN_HDR      (base)
5. ZCDS_TMPC_PLAN_ITEM     (base)
6. ZCDS_TMPC_PLAN_LOG      (base)
7. ZCDS_TMPC_DELIVERY      (composição — depende de tabelas SD + TM)
8. ZCDS_TMPC_FO_MAIN       (composição — depende de 4)
9. ZCDS_TMPC_FO_ITEM       (composição — depende de 5)
10. ZCDS_TMPC_VEHICLE_E    (exposição — depende de 2)
11. ZCDS_TMPC_PLAN_DOC_E   (exposição — depende de 7)
12. ZCDS_TMPC_FO_E         (exposição — depende de 8)
13. DCLs correspondentes
```
