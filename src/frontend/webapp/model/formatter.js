sap.ui.define([], function () {
  "use strict";

  return {

    capacityState: function (fPct) {
      if (!fPct || fPct === 0) { return "None"; }
      if (fPct < 80)  { return "Success"; }
      if (fPct < 95)  { return "Warning"; }
      return "Error";
    },

    trafficLightIcon: function (sLight) {
      switch (sLight) {
        case "G": return "sap-icon://status-positive";
        case "Y": return "sap-icon://status-critical";
        case "R": return "sap-icon://status-negative";
        default:  return "";
      }
    },

    fuStatusState: function (sStatus) {
      if (!sStatus) { return "None"; }
      if (sStatus === "10") { return "Success"; }
      if (sStatus === "20") { return "Warning"; }
      return "None";
    },

    fuStatusIcon: function (sStatus) {
      if (!sStatus) { return ""; }
      if (sStatus === "20") { return "sap-icon://alert"; }
      return "sap-icon://accept";
    },

    planStatusState: function (sStatus) {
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

    formatWeight: function (fWeight) {
      if (!fWeight) { return "—"; }
      return parseFloat(fWeight).toLocaleString("pt-BR", {
        minimumFractionDigits: 0,
        maximumFractionDigits: 0
      });
    },

    formatCapacityKg: function (fCap) {
      if (!fCap) { return "—"; }
      return parseFloat(fCap).toLocaleString("pt-BR") + " kg";
    },

    formatCapacityM3: function (fCap) {
      if (!fCap) { return "—"; }
      return parseFloat(fCap).toLocaleString("pt-BR", {
        minimumFractionDigits: 1
      }) + " m³";
    },

    formatCurrency: function (fValue, sCurrency) {
      if (!fValue) { return "—"; }
      return parseFloat(fValue).toLocaleString("pt-BR", {
        style: "currency",
        currency: sCurrency || "BRL"
      });
    },

    formatTimestamp: function (sTs) {
      if (!sTs) { return "—"; }
      var oDate = new Date(sTs);
      return oDate.toLocaleString("pt-BR");
    },

    logStatusState: function (sStatus) {
      switch (sStatus) {
        case "S": return "Success";
        case "W": return "Warning";
        case "E": return "Error";
        case "I": return "Information";
        default:  return "None";
      }
    },

    logStatusIcon: function (sStatus) {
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
