@IsTest
private class ServiceRequestTriggerHandlerTest {
    private static Id testAccountId;

    @TestSetup
    static void createData() {
        insert new Account(Name = 'Service Request Test Account');
    }

    private static Id accountId() {
        if (testAccountId == null) {
            testAccountId = [SELECT Id FROM Account WHERE Name = 'Service Request Test Account' LIMIT 1].Id;
        }
        return testAccountId;
    }

    private static Service_Request__c request(String requestType, Integer indexValue) {
        return new Service_Request__c(
            Request_Title__c = 'Request ' + indexValue,
            Description__c = 'Test description ' + indexValue,
            Account__c = accountId(),
            Request_Type__c = requestType,
            Request_Date__c = Date.today()
        );
    }

    @IsTest
    static void assignsTechnicalDefaultsAndNumber() {
        Service_Request__c item = request('Technical', 1);
        item.Priority__c = 'Medium';
        item.Status__c = 'Closed';

        Test.startTest();
        insert item;
        Test.stopTest();

        Service_Request__c saved = [SELECT Request_Number__c, Account__c, Priority__c, Status__c
                                    FROM Service_Request__c WHERE Id = :item.Id];
        System.assertNotEquals(null, saved.Request_Number__c);
        System.assertEquals(accountId(), saved.Account__c);
        System.assertEquals('High', saved.Priority__c);
        System.assertEquals('New', saved.Status__c);
    }

    @IsTest
    static void assignsMediumForBillingAndGeneral() {
        List<Service_Request__c> requests = new List<Service_Request__c>{
            request('Billing', 2), request('General', 3)
        };

        Test.startTest();
        insert requests;
        Test.stopTest();

        for (Service_Request__c saved : [SELECT Priority__c, Status__c FROM Service_Request__c WHERE Id IN :requests]) {
            System.assertEquals('Medium', saved.Priority__c);
            System.assertEquals('New', saved.Status__c);
        }
    }

    @IsTest
    static void supportsBulkInsert() {
        List<Service_Request__c> requests = new List<Service_Request__c>();
        for (Integer i = 0; i < 200; i++) {
            requests.add(request(Math.mod(i, 2) == 0 ? 'Technical' : 'General', i + 10));
        }

        Test.startTest();
        insert requests;
        Test.stopTest();

        Set<Id> requestIds = new Map<Id, Service_Request__c>(requests).keySet();
        for (Service_Request__c saved : [SELECT Request_Type__c, Priority__c, Status__c
                                         FROM Service_Request__c WHERE Id IN :requestIds]) {
            System.assertEquals(saved.Request_Type__c == 'Technical' ? 'High' : 'Medium', saved.Priority__c);
            System.assertEquals('New', saved.Status__c);
        }
    }

    @IsTest
    static void handlesNullRequestTypeWithoutThrowing() {
        Service_Request__c item = new Service_Request__c();
        ServiceRequestTriggerHandler.beforeInsert(new List<Service_Request__c>{ item });
        System.assertEquals('Medium', item.Priority__c);
        System.assertEquals('New', item.Status__c);
    }

    @IsTest
    static void rejectsMissingRequiredValues() {
        Service_Request__c item = new Service_Request__c(
            Description__c = 'Description', Account__c = accountId(),
            Request_Type__c = 'General', Request_Date__c = Date.today()
        );
        Database.SaveResult result = Database.insert(item, false);
        System.assertEquals(false, result.isSuccess());

        Service_Request__c missingDescription = request('General', 500);
        missingDescription.Description__c = null;
        result = Database.insert(missingDescription, false);
        System.assertEquals(false, result.isSuccess());
    }

    @IsTest
    static void rejectsFutureDateWithConfiguredMessage() {
        Service_Request__c item = request('General', 501);
        item.Request_Date__c = Date.today().addDays(1);
        Database.SaveResult result = Database.insert(item, false);
        System.assertEquals(false, result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('Request Date cannot be a future date'));
    }
}
