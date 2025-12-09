trigger ChildTestSObjectTrigger on utl__Child_Test_SObject__c (before insert, before update, after insert, after update){
     switch on Trigger.operationType {

        when BEFORE_INSERT {
            // Populate the external Id if it is not a valid UUID (Basic check on 36 charcters)
            Trg.populateExternalId(Trigger.new, Schema.utl__Child_Test_SObject__c.External_Id__c);

            // Reset the Ignore Triggers flag on all records
            Trg.resetIgnoreTriggersFlag(Trigger.new,Schema.utl__Child_Test_SObject__c.utl__Ignore_Triggers__c);
		}

        when BEFORE_UPDATE {
            // Populate the external Id if it is not a valid UUID (Basic check on 36 charcters)
            Trg.populateExternalId(Trigger.new, Schema.utl__Child_Test_SObject__c.External_Id__c);

            // Reset the Ignore Triggers flag on all records
            Trg.resetIgnoreTriggersFlag(Trigger.new,Schema.utl__Child_Test_SObject__c.utl__Ignore_Triggers__c);
		}

        when AFTER_INSERT {
            Trg.updateSingleCheckboxAndUpdateParent(
                Trigger.new,
                utl__Child_Test_SObject__c.utl__Is_Default__c,
                utl__Parent_Test_SObject__c.utl__Primary_Child_Test_sObject__c,
                utl__Child_Test_SObject__c.utl__Parent_Test_SObject__c,
                utl__Parent_Test_SObject__c.SObjectType
            );
		}

        when AFTER_UPDATE {
			Trg.updateSingleCheckboxAndUpdateParent(
                Trigger.new,
                utl__Child_Test_SObject__c.utl__Is_Default__c,
                utl__Parent_Test_SObject__c.utl__Primary_Child_Test_sObject__c,
                utl__Child_Test_SObject__c.utl__Parent_Test_SObject__c,
                utl__Parent_Test_SObject__c.SObjectType
            );
		}
	}
}