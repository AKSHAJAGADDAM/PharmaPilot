/** Writes the compliance audit trail (Audit_Log__c). Fails loudly: no silent loss of audit entries. */
public with sharing class AuditService {

    public static Audit_Log__c build(String action, String decision, String reasonCode,
                                     Id hcpId, String channel, String source, String details) {
        return new Audit_Log__c(
            Action__c = action,
            Decision__c = decision,
            Reason_Code__c = reasonCode,
            HCP__c = hcpId,
            Channel__c = channel == null ? null : channel.abbreviate(40),
            Source__c = source,
            Performed_By__c = UserInfo.getUserId(),
            Details__c = details == null ? null : details.abbreviate(2000));
    }

    /** One DML statement for any number of entries. */
    public static void write(List<Audit_Log__c> logs) {
        if (logs == null || logs.isEmpty()) { return; }
        insert as user logs;
    }
}
