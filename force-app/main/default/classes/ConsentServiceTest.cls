@IsTest
private class ConsentServiceTest {

    private static final Datetime NOW = Datetime.newInstance(2027, 1, 10, 12, 0, 0);

    private static ContactPointTypeConsent rec(String channel, String status, Datetime fromDt, Datetime toDt) {
        return new ContactPointTypeConsent(ContactPointType = channel, PrivacyConsentStatus = status,
                                           EffectiveFrom = fromDt, EffectiveTo = toDt);
    }

    private static ConsentService.Result run(List<ContactPointTypeConsent> records, String channel) {
        return ConsentService.evaluate(records, channel, NOW);
    }

    private static void expect(ConsentService.Result r, String decision, String reason) {
        Assert.areEqual(decision, r.decision, 'decision');
        Assert.areEqual(reason, r.reasonCode, 'reason code');
        Assert.isFalse(String.isBlank(r.message), 'message must not be blank');
    }

    @IsTest static void allowedWithFutureEnd() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', NOW.addDays(-30), NOW.addDays(30)) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void allowedWithOpenDates() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', null, null) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void allowedOnLastDay() {
        Datetime endOfToday = Datetime.newInstance(2027, 1, 10, 23, 59, 59);
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', NOW.addDays(-30), endOfToday) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void allowedWhenEndsExactlyNow() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', NOW.addDays(-1), NOW) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void allowedWhenStartsExactlyNow() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', NOW, NOW.addDays(5)) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void allowedWithSeveralValidOptIns() {
        expect(run(new List<ContactPointTypeConsent>{
            rec('Email', 'Opt In', NOW.addDays(-10), NOW.addDays(10)),
            rec('Email', 'Opt In', NOW.addDays(-5), null) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void expiredYesterday() {
        Datetime endYesterday = Datetime.newInstance(2027, 1, 9, 23, 59, 59);
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', NOW.addDays(-300), endYesterday) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.EXPIRED);
    }
    @IsTest static void notYetEffective() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', NOW.addDays(1), NOW.addDays(300)) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.NOT_YET_EFFECTIVE);
    }
    @IsTest static void missingWhenNoRecords() {
        expect(run(new List<ContactPointTypeConsent>(), 'Email'), ConsentService.BLOCKED, ConsentService.MISSING);
    }
    @IsTest static void missingWhenRecordsNull() {
        expect(run(null, 'Email'), ConsentService.BLOCKED, ConsentService.MISSING);
    }
    @IsTest static void missingWhenOnlyOtherChannel() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', null, null) }, 'Phone'),
            ConsentService.BLOCKED, ConsentService.MISSING);
    }
    @IsTest static void channelIsolation() {
        List<ContactPointTypeConsent> recs = new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', null, null) };
        expect(run(recs, 'Email'), ConsentService.ALLOWED, ConsentService.VALID);
        expect(run(recs, 'Phone'), ConsentService.BLOCKED, ConsentService.MISSING);
    }
    @IsTest static void withdrawn() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Phone', 'Opt Out', NOW.addDays(-200), null) }, 'Phone'),
            ConsentService.BLOCKED, ConsentService.WITHDRAWN);
    }
    @IsTest static void optOutPending() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Phone', 'Opt Out Pending', NOW.addDays(-1), null) }, 'Phone'),
            ConsentService.BLOCKED, ConsentService.OPT_OUT_PENDING);
    }
    @IsTest static void optOutPendingBeatsValidOptIn() {
        expect(run(new List<ContactPointTypeConsent>{
            rec('Email', 'Opt In', null, null), rec('Email', 'Opt Out Pending', NOW.addDays(-1), null) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.OPT_OUT_PENDING);
    }
    @IsTest static void conflictNeedsReview() {
        expect(run(new List<ContactPointTypeConsent>{
            rec('Email', 'Opt In', NOW.addDays(-200), NOW.addDays(300)),
            rec('Email', 'Opt Out', NOW.addDays(-10), null) }, 'Email'),
            ConsentService.NEEDS_REVIEW, ConsentService.CONFLICT);
    }
    @IsTest static void optOutBeatsExpiredOptIn() {
        Datetime endYesterday = Datetime.newInstance(2027, 1, 9, 23, 59, 59);
        expect(run(new List<ContactPointTypeConsent>{
            rec('Email', 'Opt In', NOW.addDays(-300), endYesterday), rec('Email', 'Opt Out', NOW.addDays(-5), null) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.WITHDRAWN);
    }
    @IsTest static void validOptInBeatsExpiredOptIn() {
        Datetime endYesterday = Datetime.newInstance(2027, 1, 9, 23, 59, 59);
        expect(run(new List<ContactPointTypeConsent>{
            rec('Email', 'Opt In', NOW.addDays(-300), endYesterday), rec('Email', 'Opt In', NOW.addDays(-5), null) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void optInPendingNotGranted() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Phone', 'Opt In Pending', NOW.addDays(-2), null) }, 'Phone'),
            ConsentService.BLOCKED, ConsentService.NOT_GRANTED);
    }
    @IsTest static void seenNotGranted() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Seen', null, null) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.NOT_GRANTED);
    }
    @IsTest static void notSeenNotGranted() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', 'Not Seen', null, null) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.NOT_GRANTED);
    }
    @IsTest static void blankStatusNotGranted() {
        expect(run(new List<ContactPointTypeConsent>{ rec('Email', null, null, null) }, 'Email'),
            ConsentService.BLOCKED, ConsentService.NOT_GRANTED);
    }
    @IsTest static void apiValuesAndLabelsAreEquivalent() {
        for (String s : new List<String>{ 'Opt In', 'OptIn', 'opt_in', 'OPT IN', 'opt-in' }) {
            expect(run(new List<ContactPointTypeConsent>{ rec('Email', s, null, null) }, 'Email'),
                ConsentService.ALLOWED, ConsentService.VALID);
        }
    }
    @IsTest static void channelMatchingIgnoresCase() {
        expect(run(new List<ContactPointTypeConsent>{ rec('email', 'Opt In', null, null) }, 'EMAIL'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void blankChannelIsInvalid() {
        expect(run(new List<ContactPointTypeConsent>(), ''), ConsentService.BLOCKED, ConsentService.INVALID_REQUEST);
        expect(run(new List<ContactPointTypeConsent>(), null), ConsentService.BLOCKED, ConsentService.INVALID_REQUEST);
    }
    @IsTest static void nullRecordsInListAreSkipped() {
        expect(run(new List<ContactPointTypeConsent>{ null, rec('Email', 'Opt In', null, null) }, 'Email'),
            ConsentService.ALLOWED, ConsentService.VALID);
    }
    @IsTest static void messageMentionsChannel() {
        ConsentService.Result r = run(new List<ContactPointTypeConsent>{ rec('Phone', 'Opt Out', null, null) }, 'Phone');
        Assert.isTrue(r.message.contains('Phone'), 'message should name the channel');
    }
    @IsTest static void bulkEvaluationIsCheap() {
        List<ContactPointTypeConsent> recs = new List<ContactPointTypeConsent>{ rec('Email', 'Opt In', null, null) };
        for (Integer i = 0; i < 200; i++) {
            Assert.areEqual(ConsentService.ALLOWED, run(recs, 'Email').decision);
        }
    }
    @IsTest static void normStripsEverythingButLetters() {
        Assert.areEqual('optin', ConsentService.norm(' Opt_In-1 '));
        Assert.areEqual('', ConsentService.norm(null));
    }
}
