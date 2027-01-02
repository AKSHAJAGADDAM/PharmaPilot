/**
 * Consent rules engine. Decides ALLOWED, BLOCKED or NEEDS_REVIEW for an HCP and a channel.
 * evaluate() is pure (no SOQL or DML) so every rule can be unit tested exactly.
 * check() is the bulk entry point: one query per object, one audit insert.
 * Rules are documented in docs/02-architecture.md (section 3).
 */
public with sharing class ConsentService {

    public static final String ALLOWED = 'ALLOWED';
    public static final String BLOCKED = 'BLOCKED';
    public static final String NEEDS_REVIEW = 'NEEDS_REVIEW';

    public static final String VALID = 'CONSENT_VALID';
    public static final String MISSING = 'CONSENT_MISSING';
    public static final String WITHDRAWN = 'CONSENT_WITHDRAWN';
    public static final String OPT_OUT_PENDING = 'CONSENT_OPT_OUT_PENDING';
    public static final String NOT_GRANTED = 'CONSENT_NOT_GRANTED';
    public static final String EXPIRED = 'CONSENT_EXPIRED';
    public static final String NOT_YET_EFFECTIVE = 'CONSENT_NOT_YET_EFFECTIVE';
    public static final String CONFLICT = 'CONSENT_CONFLICT';
    public static final String INVALID_REQUEST = 'INVALID_REQUEST';

    public class Request {
        public Id hcpId;
        public String channel;
    }

    public class Result {
        public String decision;
        public String reasonCode;
        public String message;
    }

    /** Bulk entry point. Results are returned in the same order as the requests. */
    public static List<Result> check(List<Request> requests, String source) {
        List<Result> results = new List<Result>();
        if (requests == null || requests.isEmpty()) { return results; }

        Set<Id> hcpIds = new Set<Id>();
        for (Request r : requests) {
            if (r != null && r.hcpId != null) { hcpIds.add(r.hcpId); }
        }
        Map<Id, Id> individualByAccount = ConsentSelector.individualIdsByAccount(hcpIds);
        Map<Id, List<ContactPointTypeConsent>> consentsByIndividual =
            ConsentSelector.consentsByIndividual(new Set<Id>(individualByAccount.values()));

        Datetime now = Datetime.now();
        List<Audit_Log__c> logs = new List<Audit_Log__c>();

        for (Request r : requests) {
            Result res;
            if (r == null || r.hcpId == null || String.isBlank(r.channel)) {
                res = build(BLOCKED, INVALID_REQUEST, 'An HCP and a channel are required.');
            } else if (!individualByAccount.containsKey(r.hcpId)) {
                res = build(BLOCKED, MISSING, 'No consent identity was found for this HCP.');
            } else {
                List<ContactPointTypeConsent> records = consentsByIndividual.get(individualByAccount.get(r.hcpId));
                res = evaluate(records, r.channel, now);
            }
            results.add(res);
            logs.add(AuditService.build('CHECK_CONSENT', res.decision, res.reasonCode,
                r == null ? null : r.hcpId, r == null ? null : r.channel, source, res.message));
        }
        AuditService.write(logs);
        return results;
    }

    /** Pure rules. Works with API values or labels ('OptIn', 'Opt In', 'opt_in' are equal). */
    public static Result evaluate(List<ContactPointTypeConsent> records, String channel, Datetime now) {
        if (String.isBlank(channel) || now == null) {
            return build(BLOCKED, INVALID_REQUEST, 'A channel is required.');
        }
        String wanted = norm(channel);
        Date today = now.date();

        Integer matching = 0;
        Boolean validOptIn = false;
        Boolean optOut = false;
        Boolean optOutPending = false;
        Boolean hasExpiredOptIn = false;
        Boolean notYet = false;

        if (records != null) {
            for (ContactPointTypeConsent c : records) {
                if (c == null || norm(c.ContactPointType) != wanted) { continue; }
                matching++;
                String status = norm(c.PrivacyConsentStatus);
                if (status == 'optout') {
                    optOut = true;                       // an opt-out always counts
                } else if (status == 'optoutpending') {
                    optOutPending = true;
                } else if (status == 'optin') {
                    if (c.EffectiveTo != null && c.EffectiveTo.date() < today) {
                        hasExpiredOptIn = true;                 // valid THROUGH the end date
                    } else if (c.EffectiveFrom != null && c.EffectiveFrom > now) {
                        notYet = true;
                    } else {
                        validOptIn = true;
                    }
                }
            }
        }

        if (matching == 0) {
            return build(BLOCKED, MISSING, 'No ' + channel + ' consent is on file.');
        }
        if (validOptIn && optOut) {
            return build(NEEDS_REVIEW, CONFLICT,
                'Conflicting ' + channel + ' consent records need compliance review.');
        }
        if (optOut) {
            return build(BLOCKED, WITHDRAWN, channel + ' consent was withdrawn (opted out).');
        }
        if (optOutPending) {
            return build(BLOCKED, OPT_OUT_PENDING,
                'An opt-out for ' + channel + ' is pending, so outreach is blocked.');
        }
        if (validOptIn) {
            return build(ALLOWED, VALID, channel + ' consent is valid.');
        }
        if (hasExpiredOptIn)  {
            return build(BLOCKED, EXPIRED, channel + ' consent has expired.');
        }
        if (notYet) {
            return build(BLOCKED, NOT_YET_EFFECTIVE, channel + ' consent is not effective yet.');
        }
        return build(BLOCKED, NOT_GRANTED, channel + ' consent has not been granted.');
    }

    @TestVisible
    private static String norm(String value) {
        return value == null ? '' : value.toLowerCase().replaceAll('[^a-z]', '');
    }

    private static Result build(String decision, String reasonCode, String message) {
        Result r = new Result();
        r.decision = decision;
        r.reasonCode = reasonCode;
        r.message = message;
        return r;
    }
}
