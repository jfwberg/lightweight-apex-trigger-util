trigger ParentTestSObjectTrigger on utl__Parent_Test_SObject__c (before insert, before update, before delete){
     switch on Trigger.operationType {

        when BEFORE_INSERT {
            // Populate the external Id if it is not a valid UUID (Basic check on 36 charcters)
            Trg.populateExternalId(Trigger.new, Schema.utl__Parent_Test_SObject__c.External_Id__c);

            // Reset the Ignore Triggers flag on all records
            Trg.resetIgnoreTriggersFlag(Trigger.new,Schema.utl__Parent_Test_SObject__c.Ignore_Triggers__c);

            // Enforce single immutable Default record (parametrized util)
            Trg.preventDefaultChange(Trigger.new, Schema.utl__Parent_Test_SObject__c.Name, Schema.utl__Parent_Test_SObject__c.utl__Is_Default__c, 'Default', Schema.utl__Parent_Test_SObject__c.utl__Allow_Delete__c);
		}

        when BEFORE_UPDATE {
            // Populate the external Id if it is not a valid UUID (Basic check on 36 charcters)
            Trg.populateExternalId(Trigger.new, Schema.utl__Parent_Test_SObject__c.External_Id__c);

            // Reset the Ignore Triggers flag on all records
            Trg.resetIgnoreTriggersFlag(Trigger.new,Schema.utl__Parent_Test_SObject__c.Ignore_Triggers__c);

            // Enforce single immutable Default record (parametrized util)
            Trg.preventDefaultChange(Trigger.new, Schema.utl__Parent_Test_SObject__c.Name, Schema.utl__Parent_Test_SObject__c.utl__Is_Default__c, 'Default', Schema.utl__Parent_Test_SObject__c.utl__Allow_Delete__c);
		}

        when BEFORE_DELETE {
            // Enforce single immutable Default record (parametrized util)
            Trg.preventDefaultChange(Trigger.old, Schema.utl__Parent_Test_SObject__c.Name, Schema.utl__Parent_Test_SObject__c.utl__Is_Default__c, 'Default', Schema.utl__Parent_Test_SObject__c.utl__Allow_Delete__c);
        }
	}
}