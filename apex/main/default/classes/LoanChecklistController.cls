public with sharing class LoanChecklistController {
    private static void requireLoan(Id applicationId) {
        if (applicationId == null) {
            throw new AuraHandledException('Select a loan application.');
        }
        if (applicationId.getSObjectType() != Loan_Application__c.SObjectType) {
            throw new AuraHandledException('Open the checklist on a Loan Application record.');
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<Document_Check__c> getChecks(Id applicationId) {
        if (applicationId == null) {
            return new List<Document_Check__c>();
        }
        requireLoan(applicationId);
        try {
            return [SELECT Id, Kind__c, Verified__c
                    FROM Document_Check__c WHERE Application__c = :applicationId
                    WITH USER_MODE ORDER BY Kind__c, Id];
        } catch (QueryException e) {
            throw new AuraHandledException('Cannot read the checklist. Ask your administrator for Document Check and field access.');
        }
    }

    @AuraEnabled
    public static void verifyCheck(Id applicationId, Id checkId) {
        requireLoan(applicationId);
        if (checkId == null) {
            throw new AuraHandledException('Select a document on a loan application.');
        }
        if (checkId.getSObjectType() != Document_Check__c.SObjectType) {
            throw new AuraHandledException('Select a Document Check record.');
        }
        try {
            List<Document_Check__c> matches = [
                SELECT Id, Verified__c FROM Document_Check__c
                WHERE Id = :checkId AND Application__c = :applicationId
                WITH USER_MODE
            ];
            if (matches.isEmpty()) {
                throw new AuraHandledException('Document unavailable for this loan. Refresh the checklist and try again.');
            }
            if (!matches[0].Verified__c) {
                Document_Check__c change = new Document_Check__c(Id = checkId, Verified__c = true);
                update as user change;
            }
        } catch (QueryException e) {
            throw new AuraHandledException('Check your access to this application and its documents.');
        } catch (DmlException e) {
            throw new AuraHandledException('Verification failed. ' + e.getDmlMessage(0));
        }
    }
}