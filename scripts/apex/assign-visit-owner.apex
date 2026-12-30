User rep = [SELECT Id FROM User WHERE FirstName = 'Priya' AND LastName = 'Rep' LIMIT 1];
List<Visit> vs = [SELECT Id FROM Visit WHERE Synthetic_Data__c = true];
for (Visit v : vs) { v.OwnerId = rep.Id; }
update vs;
System.debug('OWNER UPDATED: ' + vs.size());
