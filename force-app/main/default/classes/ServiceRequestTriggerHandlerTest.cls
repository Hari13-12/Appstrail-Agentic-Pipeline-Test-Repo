@IsTest
private class ServiceRequestTriggerHandlerTest {
    private static Id cachedAccountId;

    @TestSetup
    static void createAccount() {
        insert new Account(Name = 'Service Request Test Account');
    }

    private static Id accountId() {
        if (cachedAccountId == null) {
            cachedAccountId = [SELECT Id FROM Account WHERE Name = 'Service Request Test Account' LIMIT 1].Id;
        }
        return cachedAccountId;
    }

    private static Service_Request__c request(String type, String title) {
        return new Service_Request__c(
            Account__c = accountId(),
            Request_Title__c = title,
            Description__c = 'Test description',
            Request_Type__c = type,
            Request_Date__c = Date.today()
        );
    }

    @IsTest
    static void assignsTechnicalDefaultsAndGeneratesNumber() {
        Service_Request__c request = request('Technical', 'Technical issue');

        Test.startTest();
        insert request;
        Test.stopTest();

        Service_Request__c saved = [
            SELECT Request_Number__c, Account__c, Priority__c, Status__c
            FROM Service_Request__c
            WHERE Id = :request.Id
        ];
        System.assertNotEquals(null, saved.Request_Number__c);
        System.assertEquals(accountId(), saved.Account__c);
        System.assertEquals('High', saved.Priority__c);
        System.assertEquals('New', saved.Status__c);
    }

    @IsTest
    static void assignsMediumPriorityForBillingAndGeneral() {
        List<Service_Request__c> requests = new List<Service_Request__c>{
            request('Billing', 'Billing issue'),
            request('General', 'General issue')
        };

        insert requests;

        for (Service_Request__c saved : [
            SELECT Priority__c, Status__c
            FROM Service_Request__c
            WHERE Id IN :requests
        ]) {
            System.assertEquals('Medium', saved.Priority__c);
            System.assertEquals('New', saved.Status__c);
        }
    }

    @IsTest
    static void handlesNullRequestType() {
        Service_Request__c request = request(null, 'Unclassified issue');
        insert request;

        Service_Request__c saved = [SELECT Priority__c, Status__c FROM Service_Request__c WHERE Id = :request.Id];
        System.assertEquals(null, saved.Priority__c);
        System.assertEquals('New', saved.Status__c);
    }

    @IsTest
    static void assignsDefaultsForBulkInsert() {
        List<Service_Request__c> requests = new List<Service_Request__c>();
        for (Integer i = 0; i < 200; i++) {
            String type = Math.mod(i, 3) == 0 ? 'Technical' : (Math.mod(i, 3) == 1 ? 'Billing' : 'General');
            requests.add(request(type, 'Bulk issue ' + i));
        }

        Test.startTest();
        insert requests;
        Test.stopTest();

        for (Service_Request__c saved : [
            SELECT Request_Number__c, Request_Type__c, Priority__c, Status__c
            FROM Service_Request__c
            WHERE Id IN :requests
        ]) {
            System.assertNotEquals(null, saved.Request_Number__c);
            System.assertEquals('New', saved.Status__c);
            System.assertEquals(saved.Request_Type__c == 'Technical' ? 'High' : 'Medium', saved.Priority__c);
        }
    }

    @IsTest
    static void validationRulesPreventInvalidRequests() {
        Service_Request__c missingTitle = request('General', 'Missing title');
        missingTitle.Request_Title__c = null;
        Database.SaveResult missingTitleResult = Database.insert(missingTitle, false);
        System.assertEquals(false, missingTitleResult.isSuccess());

        Service_Request__c missingDescription = request('General', 'Missing description');
        missingDescription.Description__c = null;
        Database.SaveResult missingDescriptionResult = Database.insert(missingDescription, false);
        System.assertEquals(false, missingDescriptionResult.isSuccess());
        System.assert(missingDescriptionResult.getErrors()[0].getMessage().contains('Description is required'));

        Service_Request__c missingAccount = request('General', 'Missing account');
        missingAccount.Account__c = null;
        Database.SaveResult missingAccountResult = Database.insert(missingAccount, false);
        System.assertEquals(false, missingAccountResult.isSuccess());

        Service_Request__c missingDate = request('General', 'Missing date');
        missingDate.Request_Date__c = null;
        Database.SaveResult missingDateResult = Database.insert(missingDate, false);
        System.assertEquals(false, missingDateResult.isSuccess());

        Service_Request__c futureRequest = request('General', 'Future request');
        futureRequest.Request_Date__c = Date.today().addDays(1);
        Database.SaveResult futureResult = Database.insert(futureRequest, false);
        System.assertEquals(false, futureResult.isSuccess());
        System.assert(futureResult.getErrors()[0].getMessage().contains('Request Date cannot be a future date'));
    }
}
