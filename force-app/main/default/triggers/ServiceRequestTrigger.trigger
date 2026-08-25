trigger ServiceRequestTrigger on Service_Request__c (before insert) {
    if (Trigger.isBefore && Trigger.isInsert) {
        ServiceRequestTriggerHandler.beforeInsert(Trigger.new);
    }
}
