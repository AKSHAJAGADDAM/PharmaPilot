@IsTest
private class ConsentCheckTest {

    private static ConsentService.Request req(Id hcpId, String channel) {
        ConsentService.Request r = new ConsentService.Request();
        r.hcpId = hcpId;
        r.channel = channel;
        return r;
    }

    @IsTest static void allowedEndToEndAndAudited() {
        Account doc = PPTestUtil.doctor('AllowedDoc');
        PPTestUtil.consent(doc.PersonIndividualId, 'Email', 'Opt In', Datetime.now().addDays(-10), Datetime.now().addDays(90));
        Test.startTest();
        List<ConsentService.Result> res = ConsentService.check(new List<ConsentService.Request>{ req(doc.Id, 'Email') }, 'System');
        Test.stopTest();
        Assert.areEqual(ConsentService.ALLOWED, res[0].decision);
        List<Audit_Log__c> logs = [SELECT Decision__c, Reason_Code__c, HCP__c, Channel__c, Source__c, Action__c
                                   FROM Audit_Log__c WHERE HCP__c = :doc.Id];
        Assert.areEqual(1, logs.size());
        Assert.areEqual('ALLOWED', logs[0].Decision__c);
        Assert.areEqual('CONSENT_VALID', logs[0].Reason_Code__c);
        Assert.areEqual('CHECK_CONSENT', logs[0].Action__c);
        Assert.areEqual('System', logs[0].Source__c);
    }

    @IsTest static void blockedWhenPhoneWithdrawn() {
        Account doc = PPTestUtil.doctor('PhoneOptOut');
        PPTestUtil.consent(doc.PersonIndividualId, 'Phone', 'Opt Out', Datetime.now().addDays(-50), null);
        List<ConsentService.Result> res = ConsentService.check(new List<ConsentService.Request>{ req(doc.Id, 'Phone') }, 'Agent');
        Assert.areEqual(ConsentService.BLOCKED, res[0].decision);
        Assert.areEqual(ConsentService.WITHDRAWN, res[0].reasonCode);
        Assert.areEqual(1, [SELECT COUNT() FROM Audit_Log__c WHERE HCP__c = :doc.Id AND Decision__c = 'BLOCKED']);
    }

    @IsTest static void conflictEndToEnd() {
        Account doc = PPTestUtil.doctor('Conflict');
        PPTestUtil.consent(doc.PersonIndividualId, 'Email', 'Opt In', Datetime.now().addDays(-100), Datetime.now().addDays(100));
        PPTestUtil.consent(doc.PersonIndividualId, 'Email', 'Opt Out', Datetime.now().addDays(-5), null);
        List<ConsentService.Result> res = ConsentService.check(new List<ConsentService.Request>{ req(doc.Id, 'Email') }, 'Agent');
        Assert.areEqual(ConsentService.NEEDS_REVIEW, res[0].decision);
        Assert.areEqual(ConsentService.CONFLICT, res[0].reasonCode);
    }

    @IsTest static void channelIsolationEndToEnd() {
        Account doc = PPTestUtil.doctor('EmailOnly');
        PPTestUtil.consent(doc.PersonIndividualId, 'Email', 'Opt In', Datetime.now().addDays(-10), null);
        List<ConsentService.Result> res = ConsentService.check(new List<ConsentService.Request>{
            req(doc.Id, 'Email'), req(doc.Id, 'Phone') }, 'Agent');
        Assert.areEqual(ConsentService.ALLOWED, res[0].decision);
        Assert.areEqual(ConsentService.BLOCKED, res[1].decision);
        Assert.areEqual(ConsentService.MISSING, res[1].reasonCode);
    }

    @IsTest static void missingWhenNoIndividual() {
        Account doc = PPTestUtil.doctorWithoutIndividual('NoIndividual');
        List<ConsentService.Result> res = ConsentService.check(new List<ConsentService.Request>{ req(doc.Id, 'Email') }, 'Agent');
        Assert.areEqual(ConsentService.BLOCKED, res[0].decision);
        Assert.areEqual(ConsentService.MISSING, res[0].reasonCode);
    }

    @IsTest static void invalidRequestsFailClosedAndAreAudited() {
        List<ConsentService.Result> res = ConsentService.check(new List<ConsentService.Request>{
            req(null, 'Email'), null }, 'Agent');
        Assert.areEqual(2, res.size());
        Assert.areEqual(ConsentService.INVALID_REQUEST, res[0].reasonCode);
        Assert.areEqual(ConsentService.INVALID_REQUEST, res[1].reasonCode);
        Assert.areEqual(2, [SELECT COUNT() FROM Audit_Log__c WHERE Reason_Code__c = 'INVALID_REQUEST']);
    }

    @IsTest static void emptyInputReturnsEmpty() {
        Assert.areEqual(0, ConsentService.check(new List<ConsentService.Request>(), 'Agent').size());
        Assert.areEqual(0, ConsentService.check(null, 'Agent').size());
    }

    @IsTest static void bulkOfFiftyKeepsOrderAndAuditsOnce() {
        List<Account> docs = new List<Account>();
        for (Integer i = 0; i < 50; i++) {
            Account d = PPTestUtil.doctor('Bulk' + i);
            if (Math.mod(i, 2) == 0) {
                PPTestUtil.consent(d.PersonIndividualId, 'Email', 'Opt In', Datetime.now().addDays(-10), null);
            }
            docs.add(d);
        }
        List<ConsentService.Request> reqs = new List<ConsentService.Request>();
        for (Account d : docs) { reqs.add(req(d.Id, 'Email')); }
        Test.startTest();
        List<ConsentService.Result> res = ConsentService.check(reqs, 'Agent');
        Integer queries = Limits.getQueries();
        Test.stopTest();
        Assert.areEqual(50, res.size());
        for (Integer i = 0; i < 50; i++) {
            Assert.areEqual(Math.mod(i, 2) == 0 ? ConsentService.ALLOWED : ConsentService.BLOCKED, res[i].decision, 'index ' + i);
        }
        Assert.areEqual(50, [SELECT COUNT() FROM Audit_Log__c WHERE Action__c = 'CHECK_CONSENT']);
        Assert.isTrue(queries < 10, 'consent check must not query per record, used ' + queries);
    }
}
