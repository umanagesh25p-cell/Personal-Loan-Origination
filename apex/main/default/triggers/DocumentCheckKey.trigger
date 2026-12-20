trigger DocumentCheckKey on Document_Check__c (before insert, before update) {
    // The unique field also protects against concurrent inserts.
    Set<Id> parents = new Set<Id>();
    Map<String, Document_Check__c> pending = new Map<String, Document_Check__c>();
    for (Document_Check__c row : Trigger.new) {
        if (row.Application__c == null || String.isBlank(row.Kind__c)) continue;
        String key = String.valueOf(row.Application__c) + '-' + row.Kind__c;
        row.Check_Key__c = key;
        if (Trigger.isUpdate && Trigger.oldMap.get(row.Id).Kind__c == row.Kind__c) continue;
        parents.add(row.Application__c);
        if (pending.containsKey(key)) {
            row.addError('A check for this document type already exists on this application.');
        } else {
            pending.put(key, row);
        }
    }
    // Also catch older rows that predate key generation.
    if (!parents.isEmpty()) {
        for (Document_Check__c existing : [
            SELECT Id, Application__c, Kind__c FROM Document_Check__c
            WHERE Application__c IN :parents WITH SYSTEM_MODE
        ]) {
            String key = String.valueOf(existing.Application__c) + '-' + existing.Kind__c;
            Document_Check__c candidate = pending.get(key);
            if (candidate != null && candidate.Id != existing.Id) {
                candidate.addError('A check for this document type already exists on this application.');
            }
        }
    }
}
