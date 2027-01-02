@IsTest
public class PPTestUtil {

    /** Restricted picklists need API values; resolve them from a label or value. */
    public static String apiValue(Schema.SObjectField field, String labelOrValue) {
        for (Schema.PicklistEntry e : field.getDescribe().getPicklistValues()) {
            if (e.isActive() && (e.getLabel() == labelOrValue || e.getValue() == labelOrValue)) {
                return e.getValue();
            }
        }
        throw new IllegalArgumentException('No picklist value matching ' + labelOrValue);
    }

    /** Person Account doctor with a linked Individual. */
    public static Account doctor(String lastName) {
        Individual ind = new Individual(FirstName = 'Test', LastName = lastName);
        insert ind;
        Id personRt = [SELECT Id FROM RecordType
                       WHERE SobjectType = 'Account' AND IsPersonType = true LIMIT 1].Id;
        Account a = new Account(RecordTypeId = personRt, FirstName = 'Test',
                                LastName = lastName, PersonIndividualId = ind.Id);
        insert a;
        return [SELECT Id, PersonIndividualId FROM Account WHERE Id = :a.Id];
    }

    /** Person Account with NO Individual (cannot have consent). */
    public static Account doctorWithoutIndividual(String lastName) {
        Id personRt = [SELECT Id FROM RecordType
                       WHERE SobjectType = 'Account' AND IsPersonType = true LIMIT 1].Id;
        Account a = new Account(RecordTypeId = personRt, FirstName = 'Test', LastName = lastName);
        insert a;
        return a;
    }

    public static ContactPointTypeConsent consent(Id individualId, String channel, String status,
                                                  Datetime fromDt, Datetime toDt) {
        ContactPointTypeConsent c = new ContactPointTypeConsent(
            Name = 'Test ' + channel + ' ' + status,
            PartyId = individualId,
            ContactPointType = apiValue(ContactPointTypeConsent.ContactPointType, channel),
            PrivacyConsentStatus = apiValue(ContactPointTypeConsent.PrivacyConsentStatus, status),
            EffectiveFrom = fromDt,
            EffectiveTo = toDt);
        insert c;
        return c;
    }
}
