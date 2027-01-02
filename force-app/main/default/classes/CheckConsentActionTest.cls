@IsTest
private class CheckConsentActionTest {

    private static CheckConsentAction.Request req(Id hcpId, String channel) {
        CheckConsentAction.Request r = new CheckConsentAction.Request();
        r.hcpId = hcpId;
        r.channel = channel;
        return r;
    }

    @IsTest static void returnsResponsesInOrderAndUsesAgentSource() {
        Account allowed = PPTestUtil.doctor('ActionAllowed');
        Account blocked = PPTestUtil.doctor('ActionBlocked');
        PPTestUtil.consent(allowed.PersonIndividualId, 'Email', 'Opt In', Datetime.now().addDays(-5), null);
        PPTestUtil.consent(blocked.PersonIndividualId, 'Email', 'Opt Out', Datetime.now().addDays(-5), null);

        List<CheckConsentAction.Response> out = CheckConsentAction.check(new List<CheckConsentAction.Request>{
            req(allowed.Id, 'Email'), req(blocked.Id, 'Email') });

        Assert.areEqual(2, out.size());
        Assert.areEqual('ALLOWED', out[0].decision);
        Assert.isTrue(out[0].isAllowed);
        Assert.areEqual('BLOCKED', out[1].decision);
        Assert.isFalse(out[1].isAllowed);
        Assert.areEqual('CONSENT_WITHDRAWN', out[1].reasonCode);
        Assert.isFalse(String.isBlank(out[1].message));
        Assert.areEqual(2, [SELECT COUNT() FROM Audit_Log__c WHERE Source__c = 'Agent']);
    }

    @IsTest static void missingChannelIsBlocked() {
        Account doc = PPTestUtil.doctor('ActionNoChannel');
        List<CheckConsentAction.Response> out = CheckConsentAction.check(new List<CheckConsentAction.Request>{ req(doc.Id, null) });
        Assert.areEqual('BLOCKED', out[0].decision);
        Assert.areEqual('INVALID_REQUEST', out[0].reasonCode);
        Assert.isFalse(out[0].isAllowed);
    }
}
