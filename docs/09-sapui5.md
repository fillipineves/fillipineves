# Etapa 9 — SAPUI5 / Frontend
# TM Planning Cockpit Lite

**Versão:** 1.0  
**Data:** 2026-05-22

---

## 1. Estrutura do projeto SAPUI5

```
webapp/
├── manifest.json               ← Configuração do app (rotas, modelos, i18n)
├── index.html                  ← Ponto de entrada (dev local)
├── Component.js                ← Componente raiz SAPUI5
│
├── controller/
│   ├── App.controller.js       ← Controller da app shell
│   ├── Config.controller.js    ← Módulo 1: Configurações
│   ├── Vehicle.controller.js   ← Módulo 2: Veículos (list)
│   ├── VehicleDetail.controller.js  ← Módulo 2: Veículo (detalhe/form)
│   ├── Driver.controller.js    ← Módulo 2: Motoristas (list)
│   ├── DriverDetail.controller.js   ← Módulo 2: Motorista (detalhe/form)
│   ├── Planning.controller.js  ← Módulo 3: Planejamento (principal)
│   └── FreightOrders.controller.js  ← Módulo 4: FOs planejadas
│
├── view/
│   ├── App.view.xml
│   ├── Config.view.xml
│   ├── Vehicle.view.xml
│   ├── VehicleDetail.view.xml
│   ├── Driver.view.xml
│   ├── DriverDetail.view.xml
│   ├── Planning.view.xml
│   └── FreightOrders.view.xml
│
├── fragment/
│   ├── PlanningPanel.fragment.xml     ← Painel lateral (veículo/motorista)
│   ├── CapacityIndicator.fragment.xml ← Semáforo de capacidade
│   ├── PlanningProgress.fragment.xml  ← Dialog de progresso
│   ├── PlanningResult.fragment.xml    ← Dialog resultado
│   ├── VehicleValueHelp.fragment.xml  ← F4-Help veículos
│   └── DriverValueHelp.fragment.xml   ← F4-Help motoristas
│
├── model/
│   └── formatter.js            ← Formatadores (semáforo, datas, status)
│
└── i18n/
    ├── i18n.properties         ← Textos em português (padrão)
    └── i18n_en.properties      ← Textos em inglês
```

---

## 2. manifest.json

```json
{
  "_version": "1.58.0",
  "sap.app": {
    "id": "com.empresa.tmpc",
    "type": "application",
    "title": "{{appTitle}}",
    "description": "{{appDescription}}",
    "applicationVersion": { "version": "1.0.0" },
    "dataSources": {
      "configService": {
        "uri": "/sap/opu/odata/sap/ZTMPC_CONFIG_SRV/",
        "type": "OData",
        "settings": { "odataVersion": "2.0" }
      },
      "masterService": {
        "uri": "/sap/opu/odata/sap/ZTMPC_MASTER_SRV/",
        "type": "OData",
        "settings": { "odataVersion": "2.0" }
      },
      "planService": {
        "uri": "/sap/opu/odata/sap/ZTMPC_PLAN_SRV/",
        "type": "OData",
        "settings": { "odataVersion": "2.0" }
      },
      "foService": {
        "uri": "/sap/opu/odata/sap/ZTMPC_FO_SRV/",
        "type": "OData",
        "settings": { "odataVersion": "2.0" }
      }
    }
  },
  "sap.ui": {
    "technology": "UI5",
    "deviceTypes": { "desktop": true, "tablet": true, "phone": false },
    "supportedThemes": ["sap_horizon", "sap_fiori_3"]
  },
  "sap.ui5": {
    "rootView": {
      "viewName": "com.empresa.tmpc.view.App",
      "type": "XML",
      "id": "app"
    },
    "dependencies": {
      "minUI5Version": "1.108.0",
      "libs": {
        "sap.m": {},
        "sap.ui.core": {},
        "sap.f": {},
        "sap.ui.table": {},
        "sap.ui.layout": {},
        "sap.ui.comp": {}
      }
    },
    "models": {
      "i18n": {
        "type": "sap.ui.model.resource.ResourceModel",
        "settings": { "bundleName": "com.empresa.tmpc.i18n.i18n" }
      },
      "config": {
        "dataSource": "configService",
        "settings": { "useBatch": false }
      },
      "master": {
        "dataSource": "masterService",
        "settings": { "useBatch": false }
      },
      "plan": {
        "dataSource": "planService",
        "settings": { "useBatch": false }
      },
      "fo": {
        "dataSource": "foService",
        "settings": { "useBatch": false }
      }
    },
    "routing": {
      "config": {
        "routerClass": "sap.m.routing.Router",
        "viewType": "XML",
        "viewPath": "com.empresa.tmpc.view",
        "controlId": "appNav",
        "controlAggregation": "pages",
        "transition": "slide"
      },
      "routes": [
        { "name": "planning",      "pattern": "",                    "target": "planning" },
        { "name": "config",        "pattern": "config",              "target": "config" },
        { "name": "vehicles",      "pattern": "vehicles",            "target": "vehicles" },
        { "name": "vehicleDetail", "pattern": "vehicles/{vehicleId}","target": "vehicleDetail" },
        { "name": "drivers",       "pattern": "drivers",             "target": "drivers" },
        { "name": "driverDetail",  "pattern": "drivers/{driverId}",  "target": "driverDetail" },
        { "name": "freightOrders", "pattern": "fo",                  "target": "freightOrders" },
        { "name": "foDetail",      "pattern": "fo/{planId}",         "target": "foDetail" }
      ],
      "targets": {
        "planning":      { "viewName": "Planning" },
        "config":        { "viewName": "Config" },
        "vehicles":      { "viewName": "Vehicle" },
        "vehicleDetail": { "viewName": "VehicleDetail" },
        "drivers":       { "viewName": "Driver" },
        "driverDetail":  { "viewName": "DriverDetail" },
        "freightOrders": { "viewName": "FreightOrders" },
        "foDetail":      { "viewName": "FODetail" }
      }
    }
  }
}
```

---

## 3. Planning.view.xml — Módulo 3 (tela principal)

```xml
<mvc:View
  controllerName="com.empresa.tmpc.controller.Planning"
  xmlns="sap.m"
  xmlns:mvc="sap.ui.core.mvc"
  xmlns:table="sap.ui.table"
  xmlns:l="sap.ui.layout"
  xmlns:f="sap.ui.layout.form"
  displayBlock="true">

  <Page
    id="planningPage"
    title="{i18n>planningTitle}"
    showNavButton="false"
    class="sapUiContentPadding">

    <content>
      <!-- PAINEL DE FILTROS -->
      <Panel headerText="{i18n>filters}" expandable="true" expanded="true">
        <f:SimpleForm editable="true" layout="ResponsiveGridLayout"
          labelSpanL="3" labelSpanM="3" emptySpanL="1"
          columnsL="3" columnsM="2">
          <f:content>
            <Label text="{i18n>docType}"/>
            <Select id="selDocType" items="{
              path: 'config>/DocTypeSet',
              filters: [{ path: 'Active', operator: 'EQ', value1: true }]
            }">
              <items><core:Item key="{config>DocType}" text="{config>Description}"/></items>
            </Select>

            <Label text="{i18n>shippingPoint}"/>
            <Input id="inpShipPoint" showValueHelp="true"
              valueHelpRequest="onShipPointHelp"/>

            <Label text="{i18n>customer}"/>
            <Input id="inpCustomer" showValueHelp="true"
              valueHelpRequest="onCustomerHelp"/>

            <Label text="{i18n>dateFrom}"/>
            <DatePicker id="dpDateFrom" valueFormat="yyyyMMdd"
              displayFormat="dd/MM/yyyy"/>

            <Label text="{i18n>dateTo}"/>
            <DatePicker id="dpDateTo" valueFormat="yyyyMMdd"
              displayFormat="dd/MM/yyyy"/>

            <Label text="{i18n>carrier}"/>
            <Input id="inpCarrier" showValueHelp="true"
              valueHelpRequest="onCarrierHelp"/>
          </f:content>
        </f:SimpleForm>

        <Toolbar>
          <ToolbarSpacer/>
          <Button text="{i18n>search}" type="Emphasized"
            icon="sap-icon://search" press="onSearch"/>
          <Button text="{i18n>clear}"
            icon="sap-icon://clear-filter" press="onClear"/>
        </Toolbar>
      </Panel>

      <!-- LAYOUT PRINCIPAL: TABELA + PAINEL LATERAL -->
      <l:HorizontalLayout width="100%">

        <!-- TABELA DE DOCUMENTOS -->
        <l:content>
          <Panel width="75%" class="sapUiSmallMarginEnd">
            <headerToolbar>
              <Toolbar>
                <Title text="{i18n>documents} ({planningModel>/totalCount})"/>
                <ToolbarSpacer/>
                <Text text="{i18n>selected}: {planningModel>/selectedCount}"/>
              </Toolbar>
            </headerToolbar>

            <table:Table id="docTable"
              rows="{planningModel>/documents}"
              selectionMode="MultiToggle"
              rowSelectionChange="onRowSelectionChange"
              visibleRowCountMode="Auto"
              minAutoRowCount="5"
              enableSelectAll="false">

              <table:columns>
                <table:Column width="8rem">
                  <Label text="{i18n>delivery}"/>
                  <table:template>
                    <Text text="{planningModel>Delivery}"/>
                  </table:template>
                </table:Column>

                <table:Column width="12rem">
                  <Label text="{i18n>customer}"/>
                  <table:template>
                    <Text text="{planningModel>CustomerName}"/>
                  </table:template>
                </table:Column>

                <table:Column width="6rem">
                  <Label text="{i18n>origin}"/>
                  <table:template>
                    <Text text="{planningModel>SourcePlant}"/>
                  </table:template>
                </table:Column>

                <table:Column width="6rem">
                  <Label text="{i18n>weight}"/>
                  <table:template>
                    <ObjectNumber
                      number="{path: 'planningModel>TotalWeight', formatter: '.formatter.formatWeight'}"
                      unit="kg"/>
                  </table:template>
                </table:Column>

                <table:Column width="6rem">
                  <Label text="{i18n>freightUnit}"/>
                  <table:template>
                    <ObjectStatus
                      text="{planningModel>FuNumber}"
                      state="{path: 'planningModel>FuStatus', formatter: '.formatter.fuStatusState'}"
                      icon="{path: 'planningModel>FuStatus', formatter: '.formatter.fuStatusIcon'}"/>
                  </table:template>
                </table:Column>
              </table:columns>

            </table:Table>
          </Panel>
        </l:content>

        <!-- PAINEL LATERAL -->
        <l:content>
          <core:Fragment fragmentName="com.empresa.tmpc.fragment.PlanningPanel" type="XML"/>
        </l:content>

      </l:HorizontalLayout>
    </content>
  </Page>
</mvc:View>
```

---

## 4. PlanningPanel.fragment.xml — Painel lateral

```xml
<core:FragmentDefinition
  xmlns="sap.m"
  xmlns:core="sap.ui.core"
  xmlns:l="sap.ui.layout">

  <VBox width="24rem" class="sapUiSmallMarginBegin">

    <!-- VEÍCULO -->
    <Panel headerText="{i18n>vehicle}" class="sapUiSmallMarginBottom">
      <l:VerticalLayout width="100%" class="sapUiSmallMargin">

        <Label text="{i18n>plate}" required="true"/>
        <HBox>
          <Input id="inpPlate"
            value="{planningModel>/selectedVehicle/Plate}"
            placeholder="{i18n>searchPlate}"
            width="80%"
            showValueHelp="true"
            valueHelpRequest="onVehicleHelp"
            change="onVehicleChange"/>
          <Button icon="sap-icon://search"
            press="onVehicleHelp"/>
        </HBox>

        <Label text="{i18n>vehicleType}"/>
        <Text text="{planningModel>/selectedVehicle/VehicleType}"/>

        <Label text="{i18n>capacityWeight}"/>
        <Text text="{
          parts: ['planningModel>/selectedVehicle/CapacityWeight'],
          formatter: '.formatter.formatCapacityKg'
        }"/>

        <Label text="{i18n>capacityVolume}"/>
        <Text text="{
          parts: ['planningModel>/selectedVehicle/CapacityVolume'],
          formatter: '.formatter.formatCapacityM3'
        }"/>

      </l:VerticalLayout>
    </Panel>

    <!-- MOTORISTA -->
    <Panel headerText="{i18n>driver}" class="sapUiSmallMarginBottom">
      <l:VerticalLayout width="100%" class="sapUiSmallMargin">

        <Label text="{i18n>driverId}" required="true"/>
        <HBox>
          <Input id="inpDriver"
            value="{planningModel>/selectedDriver/DriverId}"
            showValueHelp="true"
            valueHelpRequest="onDriverHelp"
            change="onDriverChange"
            width="80%"/>
          <Button icon="sap-icon://search" press="onDriverHelp"/>
        </HBox>

        <Label text="{i18n>driverName}"/>
        <Text text="{planningModel>/selectedDriver/FullName}"/>

        <Label text="{i18n>document}"/>
        <Text text="{planningModel>/selectedDriver/Document}"/>

      </l:VerticalLayout>
    </Panel>

    <!-- INDICADORES DE CAPACIDADE -->
    <Panel headerText="{i18n>capacityIndicators}">
      <l:VerticalLayout width="100%" class="sapUiSmallMargin">

        <Label text="{i18n>weight}"/>
        <HBox>
          <ProgressIndicator
            width="70%"
            percentValue="{planningModel>/capacity/weightPct}"
            state="{path: 'planningModel>/capacity/weightPct',
                   formatter: '.formatter.capacityState'}"/>
          <ObjectStatus
            class="sapUiSmallMarginBegin"
            text="{planningModel>/capacity/weightPct}%"
            state="{path: 'planningModel>/capacity/weightPct',
                   formatter: '.formatter.capacityState'}"
            icon="{path: 'planningModel>/capacity/trafficLight',
                  formatter: '.formatter.trafficLightIcon'}"/>
        </HBox>

        <Label text="{i18n>volume}"/>
        <HBox>
          <ProgressIndicator
            width="70%"
            percentValue="{planningModel>/capacity/volumePct}"
            state="{path: 'planningModel>/capacity/volumePct',
                   formatter: '.formatter.capacityState'}"/>
          <ObjectStatus
            class="sapUiSmallMarginBegin"
            text="{planningModel>/capacity/volumePct}%"
            state="{path: 'planningModel>/capacity/volumePct',
                   formatter: '.formatter.capacityState'}"/>
        </HBox>

      </l:VerticalLayout>
    </Panel>

    <!-- BOTÃO PLANEJAR -->
    <Button id="btnPlan"
      text="{i18n>plan}"
      type="Emphasized"
      icon="sap-icon://journey-depart"
      width="100%"
      enabled="{planningModel>/canPlan}"
      press="onPlan"
      class="sapUiSmallMarginTop"/>

  </VBox>
</core:FragmentDefinition>
```

---

## 5. Planning.controller.js

```javascript
sap.ui.define([
  "sap/ui/core/mvc/Controller",
  "sap/ui/model/json/JSONModel",
  "sap/m/MessageBox",
  "sap/m/MessageToast",
  "../model/formatter"
], function(Controller, JSONModel, MessageBox, MessageToast, formatter) {
  "use strict";

  return Controller.extend("com.empresa.tmpc.controller.Planning", {

    formatter: formatter,

    // ─── Ciclo de vida ────────────────────────────────────────────────────────

    onInit: function() {
      // Modelo local para estado da tela
      var oPlanningModel = new JSONModel({
        documents: [],
        totalCount: 0,
        selectedCount: 0,
        selectedDocuments: [],
        selectedVehicle: {},
        selectedDriver: {},
        capacity: {
          weightUsed: 0,
          volumeUsed: 0,
          weightPct: 0,
          volumePct: 0,
          trafficLight: "G"
        },
        canPlan: false
      });
      this.getView().setModel(oPlanningModel, "planningModel");
    },

    // ─── Filtros e busca ──────────────────────────────────────────────────────

    onSearch: function() {
      var sDocType   = this.byId("selDocType").getSelectedKey();
      var sShipPoint = this.byId("inpShipPoint").getValue();
      var sCustomer  = this.byId("inpCustomer").getValue();
      var sDateFrom  = this.byId("dpDateFrom").getDateValue();
      var sDateTo    = this.byId("dpDateTo").getDateValue();

      if (!sShipPoint && !sCustomer) {
        MessageBox.warning(this._i18n("filterRequired"));
        return;
      }

      // Construir filtros OData
      var aFilters = [];
      if (sDocType)    aFilters.push(new sap.ui.model.Filter("DocType", "EQ", sDocType));
      if (sShipPoint)  aFilters.push(new sap.ui.model.Filter("ShippingPoint", "EQ", sShipPoint));
      if (sCustomer)   aFilters.push(new sap.ui.model.Filter("CustomerId", "EQ", sCustomer));
      if (sDateFrom)   aFilters.push(new sap.ui.model.Filter("DeliveryDate", "GE", sDateFrom));
      if (sDateTo)     aFilters.push(new sap.ui.model.Filter("DeliveryDate", "LE", sDateTo));

      // Buscar via OData
      var oModel = this.getView().getModel("plan");
      var oPlanModel = this.getView().getModel("planningModel");

      oModel.read("/DocumentSet", {
        filters: aFilters,
        success: function(oData) {
          oPlanModel.setProperty("/documents", oData.results);
          oPlanModel.setProperty("/totalCount", oData.results.length);
          oPlanModel.setProperty("/selectedCount", 0);
          oPlanModel.setProperty("/selectedDocuments", []);
          this._updateCanPlan();
        }.bind(this),
        error: function(oError) {
          MessageBox.error(this._i18n("searchError"));
        }.bind(this)
      });
    },

    onClear: function() {
      this.byId("selDocType").setSelectedKey("");
      this.byId("inpShipPoint").setValue("");
      this.byId("inpCustomer").setValue("");
      this.byId("dpDateFrom").setValue("");
      this.byId("dpDateTo").setValue("");
      var oPlanModel = this.getView().getModel("planningModel");
      oPlanModel.setProperty("/documents", []);
      oPlanModel.setProperty("/totalCount", 0);
    },

    // ─── Seleção de linhas ────────────────────────────────────────────────────

    onRowSelectionChange: function(oEvent) {
      var oTable = this.byId("docTable");
      var aSelectedIndices = oTable.getSelectedIndices();
      var oPlanModel = this.getView().getModel("planningModel");
      var aDocuments = oPlanModel.getProperty("/documents");

      var aSelected = aSelectedIndices.map(function(idx) {
        return aDocuments[idx];
      });

      oPlanModel.setProperty("/selectedDocuments", aSelected);
      oPlanModel.setProperty("/selectedCount", aSelected.length);

      this._updateCapacity(aSelected);
      this._updateCanPlan();
    },

    // ─── Veículo ──────────────────────────────────────────────────────────────

    onVehicleHelp: function() {
      if (!this._oVehicleDialog) {
        this._oVehicleDialog = sap.ui.xmlfragment(
          this.getView().getId(),
          "com.empresa.tmpc.fragment.VehicleValueHelp",
          this
        );
        this.getView().addDependent(this._oVehicleDialog);
      }
      this._oVehicleDialog.open();
    },

    onVehicleSelected: function(oEvent) {
      var oSelected = oEvent.getParameter("selectedItem");
      if (!oSelected) { return; }

      var oCtx = oSelected.getBindingContext("master");
      var oVehicle = oCtx.getObject();

      var oPlanModel = this.getView().getModel("planningModel");
      oPlanModel.setProperty("/selectedVehicle", oVehicle);

      // Recalcular capacidade com novo veículo
      var aSelected = oPlanModel.getProperty("/selectedDocuments");
      this._updateCapacity(aSelected);
      this._updateCanPlan();
    },

    onVehicleChange: function() {
      var sPlate = this.byId("inpPlate").getValue();
      if (!sPlate) {
        this.getView().getModel("planningModel").setProperty("/selectedVehicle", {});
        this._updateCanPlan();
      }
    },

    // ─── Capacidade ───────────────────────────────────────────────────────────

    _updateCapacity: function(aSelectedDocs) {
      var oPlanModel = this.getView().getModel("planningModel");
      var oVehicle = oPlanModel.getProperty("/selectedVehicle");

      var fTotalWeight = aSelectedDocs.reduce(function(acc, doc) {
        return acc + parseFloat(doc.TotalWeight || 0);
      }, 0);

      var fTotalVolume = aSelectedDocs.reduce(function(acc, doc) {
        return acc + parseFloat(doc.TotalVolume || 0);
      }, 0);

      var fCapWeight = parseFloat(oVehicle.CapacityWeight || 0);
      var fCapVolume = parseFloat(oVehicle.CapacityVolume || 0);

      var fWeightPct = fCapWeight > 0 ? Math.round((fTotalWeight / fCapWeight) * 100) : 0;
      var fVolumePct = fCapVolume > 0 ? Math.round((fTotalVolume / fCapVolume) * 100) : 0;
      var fMaxPct = Math.max(fWeightPct, fVolumePct);

      var sTrafficLight = fMaxPct < 80 ? "G" : fMaxPct < 95 ? "Y" : "R";

      oPlanModel.setProperty("/capacity", {
        weightUsed:   fTotalWeight,
        volumeUsed:   fTotalVolume,
        weightPct:    fWeightPct,
        volumePct:    fVolumePct,
        trafficLight: sTrafficLight
      });
    },

    _updateCanPlan: function() {
      var oPlanModel = this.getView().getModel("planningModel");
      var aSelected = oPlanModel.getProperty("/selectedDocuments");
      var oVehicle  = oPlanModel.getProperty("/selectedVehicle");
      var oDriver   = oPlanModel.getProperty("/selectedDriver");

      var bCanPlan = aSelected.length > 0
        && oVehicle.VehicleId
        && oDriver.DriverId;

      oPlanModel.setProperty("/canPlan", bCanPlan);
    },

    // ─── AÇÃO PLANEJAR ────────────────────────────────────────────────────────

    onPlan: function() {
      var oPlanModel = this.getView().getModel("planningModel");
      var aSelected  = oPlanModel.getProperty("/selectedDocuments");
      var oVehicle   = oPlanModel.getProperty("/selectedVehicle");
      var oDriver    = oPlanModel.getProperty("/selectedDriver");

      // Verificar capacidade > 100%
      var fWeightPct = oPlanModel.getProperty("/capacity/weightPct");
      var fVolumePct = oPlanModel.getProperty("/capacity/volumePct");
      if (fWeightPct > 100 || fVolumePct > 100) {
        MessageBox.error(this._i18n("capacityExceeded"));
        return;
      }

      // Aviso se > 95%
      var fnExecute = this._executePlanning.bind(this, aSelected, oVehicle, oDriver);
      if (fWeightPct > 95 || fVolumePct > 95) {
        MessageBox.warning(this._i18n("capacityWarning"), {
          actions: [MessageBox.Action.OK, MessageBox.Action.CANCEL],
          onClose: function(sAction) {
            if (sAction === MessageBox.Action.OK) { fnExecute(); }
          }
        });
      } else {
        fnExecute();
      }
    },

    _executePlanning: function(aSelected, oVehicle, oDriver) {
      // Mostrar dialog de progresso
      if (!this._oProgressDialog) {
        this._oProgressDialog = sap.ui.xmlfragment(
          "com.empresa.tmpc.fragment.PlanningProgress",
          this
        );
        this.getView().addDependent(this._oProgressDialog);
      }
      this._oProgressDialog.open();

      // Preparar parâmetros
      var aDocNumbers = aSelected.map(function(doc) {
        return doc.Delivery;
      });

      var oModel = this.getView().getModel("plan");

      oModel.callFunction("/ExecutePlanning", {
        method: "POST",
        urlParameters: {
          Documents:  JSON.stringify(aDocNumbers),
          VehicleId:  oVehicle.VehicleId,
          DriverId:   oDriver.DriverId
        },
        success: function(oData) {
          this._oProgressDialog.close();
          var oResult = oData.ExecutePlanning;

          if (oResult.Success) {
            this._showSuccessResult(oResult);
          } else {
            this._showErrorResult(oResult);
          }
        }.bind(this),
        error: function(oError) {
          this._oProgressDialog.close();
          var sMessage = oError.responseText || this._i18n("planningError");
          MessageBox.error(sMessage);
        }.bind(this)
      });
    },

    _showSuccessResult: function(oResult) {
      MessageBox.success(
        this._i18n("planningSuccess", [oResult.FoNumber]),
        {
          actions: [this._i18n("viewFO"), MessageBox.Action.CLOSE],
          onClose: function(sAction) {
            if (sAction === this._i18n("viewFO")) {
              this.getOwnerComponent().getRouter().navTo("foDetail", {
                planId: oResult.PlanId
              });
            } else {
              // Limpar seleção para novo planejamento
              this.byId("docTable").clearSelection();
              var oPlanModel = this.getView().getModel("planningModel");
              oPlanModel.setProperty("/selectedDocuments", []);
              oPlanModel.setProperty("/selectedCount", 0);
              oPlanModel.setProperty("/canPlan", false);
            }
          }.bind(this)
        }
      );
    },

    _showErrorResult: function(oResult) {
      MessageBox.warning(oResult.Message);
    },

    // ─── Helpers ─────────────────────────────────────────────────────────────

    _i18n: function(sKey, aParams) {
      return this.getView().getModel("i18n").getResourceBundle().getText(sKey, aParams);
    }

  });
});
```

---

## 6. formatter.js

```javascript
sap.ui.define([], function() {
  "use strict";

  return {

    // Semáforo de capacidade: percentual → estado SAPUI5
    capacityState: function(fPct) {
      if (!fPct) { return "None"; }
      if (fPct < 80)  { return "Success"; }
      if (fPct < 95)  { return "Warning"; }
      return "Error";
    },

    // Semáforo: percentual → ícone
    trafficLightIcon: function(sLight) {
      switch (sLight) {
        case "G": return "sap-icon://status-positive";
        case "Y": return "sap-icon://status-critical";
        case "R": return "sap-icon://status-negative";
        default:  return "";
      }
    },

    // Status FU: estado do ObjectStatus
    fuStatusState: function(sStatus) {
      if (!sStatus) { return "None"; }
      if (sStatus === "10") { return "Success"; }  // FU disponível
      if (sStatus === "20") { return "Warning"; }  // FU já planejada
      return "None";
    },

    fuStatusIcon: function(sStatus) {
      if (!sStatus) { return ""; }
      if (sStatus === "20") { return "sap-icon://alert"; }
      return "sap-icon://accept";
    },

    // Status do planejamento Z → estado
    planStatusState: function(sStatus) {
      switch (sStatus) {
        case "FU_ASSIGNED": return "Success";
        case "FO_CREATED":  return "Success";
        case "VALIDATED":   return "Information";
        case "DRAFT":       return "None";
        case "ERROR":       return "Error";
        case "CANCELLED":   return "Warning";
        default:            return "None";
      }
    },

    // Formatação de peso
    formatWeight: function(fWeight) {
      if (!fWeight) { return "—"; }
      return parseFloat(fWeight).toLocaleString("pt-BR", {
        minimumFractionDigits: 0,
        maximumFractionDigits: 0
      });
    },

    // Formatação de capacidade (kg)
    formatCapacityKg: function(fCap) {
      if (!fCap) { return "—"; }
      return parseFloat(fCap).toLocaleString("pt-BR") + " kg";
    },

    // Formatação de capacidade (m³)
    formatCapacityM3: function(fCap) {
      if (!fCap) { return "—"; }
      return parseFloat(fCap).toLocaleString("pt-BR", {
        minimumFractionDigits: 1
      }) + " m³";
    },

    // Formatação de moeda
    formatCurrency: function(fValue, sCurrency) {
      if (!fValue) { return "—"; }
      return parseFloat(fValue).toLocaleString("pt-BR", {
        style: "currency",
        currency: sCurrency || "BRL"
      });
    },

    // Formatação de data/hora timestamp
    formatTimestamp: function(sTs) {
      if (!sTs) { return "—"; }
      var oDate = new Date(sTs);
      return oDate.toLocaleString("pt-BR");
    },

    // Log status → estado
    logStatusState: function(sStatus) {
      switch (sStatus) {
        case "S": return "Success";
        case "W": return "Warning";
        case "E": return "Error";
        case "I": return "Information";
        default:  return "None";
      }
    },

    logStatusIcon: function(sStatus) {
      switch (sStatus) {
        case "S": return "sap-icon://accept";
        case "W": return "sap-icon://alert";
        case "E": return "sap-icon://error";
        case "I": return "sap-icon://information";
        default:  return "";
      }
    }

  };
});
```

---

## 7. i18n.properties — Textos em português

```properties
# App
appTitle=TM Planning Cockpit Lite
appDescription=Cockpit de Planejamento de Transporte

# Navegação
planning=Planejamento
config=Configurações
vehicles=Veículos
drivers=Motoristas
freightOrders=FOs Planejadas

# Planejamento
planningTitle=Planejamento de Transporte
filters=Filtros
docType=Tipo de Documento
shippingPoint=Ponto de Expedição
customer=Cliente
dateFrom=Data de
dateTo=Data até
carrier=Transportadora
search=Pesquisar
clear=Limpar
documents=Documentos
selected=Selecionados
delivery=Remessa
origin=Origem
destination=Destino
weight=Peso
volume=Volume
freightUnit=Freight Unit

# Painel lateral
vehicle=Veículo
plate=Placa
searchPlate=Buscar por placa...
vehicleType=Tipo de veículo
capacityWeight=Capacidade (Peso)
capacityVolume=Capacidade (Volume)
driver=Motorista
driverId=ID Motorista
driverName=Nome
document=Documento/CPF
capacityIndicators=Indicadores de Capacidade
plan=PLANEJAR

# Mensagens
filterRequired=Informe ao menos o ponto de expedição ou cliente.
capacityExceeded=Capacidade do veículo excedida (100%). Reduza a seleção.
capacityWarning=Capacidade acima de 95%. Deseja continuar?
planningSuccess=Freight Order {0} criada com sucesso!
planningError=Erro ao executar planejamento.
searchError=Erro ao buscar documentos.
viewFO=Ver FO
newPlanning=Novo Planejamento

# FOs Planejadas
foTitle=Freight Orders Planejadas
foNumber=FO Number
torId=TOR ID
createdAt=Data Criação
createdBy=Criado por
carrierName=Transportadora
driverNameLbl=Motorista
sourceLoc=Origem
destLoc=Destino
totalWeight=Peso Total
totalVolume=Volume Total
foStatus=Status FO
planStatus=Status Planej.
totalCost=Custo Total
currency=Moeda

# Status
statusDraft=Rascunho
statusValidated=Validado
statusFoCreated=FO Criada
statusFuAssigned=FUs Atribuídas
statusError=Erro
statusCancelled=Cancelado
```

---

## 8. Checklist de desenvolvimento SAPUI5

```
[ ] 1. Criar projeto no SAP Business Application Studio (BAS)
        → Tipo: SAP Fiori Application
        → Template: Basic (para telas custom)
        → Conectar ao sistema backend via destination

[ ] 2. Configurar manifest.json
        → Data sources (4 OData services)
        → Modelos
        → Rotas e targets

[ ] 3. Desenvolver na ordem de complexidade crescente:
        → Config.view.xml + Controller (mais simples)
        → Vehicle.view.xml + Controller (CRUD)
        → Driver.view.xml + Controller (CRUD)
        → FreightOrders.view.xml + Controller (consulta)
        → Planning.view.xml + Controller (mais complexo)

[ ] 4. Criar fragments
        → PlanningPanel.fragment.xml
        → CapacityIndicator.fragment.xml
        → VehicleValueHelp.fragment.xml
        → DriverValueHelp.fragment.xml
        → PlanningProgress.fragment.xml
        → PlanningResult.fragment.xml

[ ] 5. Implementar formatter.js

[ ] 6. Traduzir i18n.properties

[ ] 7. Testar em modo preview (BAS)
        → Filtros retornam dados
        → Seleção atualiza capacidade
        → Semáforo muda de cor
        → Botão PLANEJAR habilita/desabilita corretamente
        → Function import executa com sucesso
        → Mensagens de erro são exibidas

[ ] 8. Testar responsividade (tablet 768px)

[ ] 9. Publicar no ABAP Repository (BSP) via BAS deploy
        → Transaction: /UI5/UI5_REPOSITORY_LOAD

[ ] 10. Configurar tile no Fiori Launchpad
        → PFCG: criar papel com tile group
        → Launchpad Designer: adicionar tile

[ ] 11. Testar end-to-end no Fiori Launchpad
```
