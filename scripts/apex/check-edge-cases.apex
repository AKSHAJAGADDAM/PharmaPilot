List<Account> docs = [SELECT Id, LastName FROM Account
                      WHERE FirstName = 'Edge' AND Synthetic_Data__c = true ORDER BY LastName];
List<String> channels = new List<String>{ 'Email', 'Phone' };
List<ConsentService.Request> reqs = new List<ConsentService.Request>();
List<String> labels = new List<String>();
for (Account a : docs) {
    for (String ch : channels) {
        ConsentService.Request r = new ConsentService.Request();
        r.hcpId = a.Id;
        r.channel = ch;
        reqs.add(r);
        labels.add(a.LastName + ' | ' + ch);
    }
}
List<ConsentService.Result> res = ConsentService.check(reqs, 'System');
for (Integer i = 0; i < res.size(); i++) {
    System.debug('EDGE | ' + labels[i] + ' | ' + res[i].decision + ' | ' + res[i].reasonCode);
}
