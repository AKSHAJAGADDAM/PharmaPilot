System.debug('SYN ACCOUNTS=' + [SELECT COUNT() FROM Account WHERE Synthetic_Data__c = true] + ' VISITS=' + [SELECT COUNT() FROM Visit WHERE Synthetic_Data__c = true]);
