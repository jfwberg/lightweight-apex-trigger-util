@IsTest
private class TrgTest {

    // Method and overload methods to create a new User with a profile and single permission set
    private static User runAsUser = Tst.createRunAsUser(
        utl.Tst.STANDARD_USER_PROFILE,
        utl.Tst.TEST_SR_NAME  
    ); 


    @IsTest
    static void populateExternalIdTest() {
       
        utl__Parent_Test_SObject__c parentTestSObject = new utl__Parent_Test_SObject__c(
            Name = 'Test Name'
        );

        utl__Child_Test_SObject__c childTestSObject = new utl__Child_Test_SObject__c(
            Name = 'Test Name'
        );

        System.runAs(runAsUser){
            insert as user parentTestSObject;
            childTestSObject.utl__Parent_Test_SObject__c = parentTestSObject.Id;
            insert as user childTestSObject;
        }

        // Assert that there is a valid External Id after the trigger
        System.Assert.isNotNull(    [SELECT External_Id__c FROM utl__Parent_Test_SObject__c WHERE Id = :parentTestSObject.Id].External_Id__c);
        System.Assert.areEqual(36,  [SELECT External_Id__c FROM utl__Parent_Test_SObject__c WHERE Id = :parentTestSObject.Id].External_Id__c?.length());
        
        // Assert that there is a valid External Id after the trigger
        System.Assert.isNotNull(    [SELECT External_Id__c FROM utl__Child_Test_SObject__c  WHERE Id = :childTestSObject.Id ].External_Id__c);
        System.Assert.areEqual(36,  [SELECT External_Id__c FROM utl__Child_Test_SObject__c  WHERE Id = :childTestSObject.Id ].External_Id__c?.length());
    }


    @IsTest
    static void resetIgnoreTriggersFlagTest() {
        
        utl__Parent_Test_SObject__c parentTestSObject = new utl__Parent_Test_SObject__c(
            Name = 'Test Name',
            utl__Ignore_Triggers__c = true
        );

        utl__Child_Test_SObject__c childTestSObject = new utl__Child_Test_SObject__c(
            Name = 'Test Name',
            utl__Ignore_Triggers__c = true
        );

        System.runAs(runAsUser){
            insert as user parentTestSObject;
            childTestSObject.utl__Parent_Test_SObject__c = parentTestSObject.Id;
            insert as user childTestSObject;
        }

        // Assert that the Ignore Triggers flag is set to false after the trigger
        System.Assert.areEqual(false, [SELECT utl__Ignore_Triggers__c FROM utl__Parent_Test_SObject__c WHERE Id = :parentTestSObject.Id ].utl__Ignore_Triggers__c);
        System.Assert.areEqual(false, [SELECT utl__Ignore_Triggers__c FROM utl__Child_Test_SObject__c  WHERE Id = :childTestSObject.Id  ].utl__Ignore_Triggers__c);
    }


    @IsTest
    static void updateSingleCheckboxAndUpdateParentTest() {
        
        utl__Parent_Test_SObject__c parentTestSObject = new utl__Parent_Test_SObject__c(
            Name = 'Parent 01'
        );

        utl__Child_Test_SObject__c childTestSObject1 = new utl__Child_Test_SObject__c(
            utl__Is_Default__c = true,
            Name = 'Child 01'
        );

        utl__Child_Test_SObject__c childTestSObject2 = new utl__Child_Test_SObject__c(
            Name = 'Child 02'
        );

        System.runAs(runAsUser){
            
            // Select
            insert as user parentTestSObject;
            
            childTestSObject1.utl__Parent_Test_SObject__c = parentTestSObject.Id;
            insert as user childTestSObject1;

            childTestSObject2.utl__Parent_Test_SObject__c = parentTestSObject.Id;
            childTestSObject2.utl__Is_Default__c = true;
            insert as user childTestSObject2;
        }

        // Assert that the second record is now default and the first is no longer the default
        System.Assert.areEqual(false, [SELECT utl__Is_Default__c FROM utl__Child_Test_SObject__c WHERE Id = :childTestSObject1.Id ].utl__Is_Default__c);
        System.Assert.areEqual(true,  [SELECT utl__Is_Default__c FROM utl__Child_Test_SObject__c WHERE Id = :childTestSObject2.Id ].utl__Is_Default__c);

        // Validate that the parent has the correct primary record assigned
        System.Assert.areEqual(
            childTestSObject2.Id,
            [SELECT utl__Primary_Child_Test_sObject__c FROM utl__Parent_Test_SObject__c WHERE Id = :parentTestSObject.Id ].utl__Primary_Child_Test_sObject__c
        );
    }


    @IsTest
    static void preventDefaultChangeTest() {
        
        Exception exceptionToAssert;

        utl__Parent_Test_SObject__c parentTestSObject = new utl__Parent_Test_SObject__c(
            utl__Is_Default__c = true,
            Name = 'Default'
        );

        System.runAs(runAsUser){
            
            // Create the default test record
            insert as user parentTestSObject;
            
            // Cannot delete the default action
            try{
                delete parentTestSObject;
            }catch(Exception e){
                exceptionToAssert = e;
            }
            
            parentTestSObject.utl__Allow_Delete__c = true;
            update parentTestSObject;

            // Delete the record should now work
            delete parentTestSObject;
        }

        // Validate the exception message
        System.Assert.areEqual(true, exceptionToAssert.getMessage().contains('The default record cannot be deleted.'));

        // Validate succesfull delete
        System.Assert.areEqual(0, [SELECT Id FROM utl__Parent_Test_SObject__c].size());
    }


    @IsTest
    static void preventDefaultChangeTestExceptions(){
        
        utl__Parent_Test_SObject__c parentTestSObject = new utl__Parent_Test_SObject__c(
            Name = 'Default To Be',
            utl__Is_Default__c = false
        );

        System.runAs(runAsUser){
           
            try{
                insert new utl__Parent_Test_SObject__c[]{
                    new utl__Parent_Test_SObject__c(
                        Name = 'Default',
                        utl__Is_Default__c = true
                    ),
                    
                    new utl__Parent_Test_SObject__c(
                        Name = 'Default',
                        utl__Is_Default__c = true
                    )
                };
                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('There can be only one default record.'));
            }


            try{
                // Create the default test record
                parentTestSObject.utl__Is_Default__c = true;
                insert as user parentTestSObject;

                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('The default record Name must be'));                
            }

            // Peform plain insert now so update tests can be execute now
            parentTestSObject.utl__Is_Default__c = false;
            insert parentTestSObject;
            
            try{
                // Create the default test record
                parentTestSObject.utl__Is_Default__c = true;
                update parentTestSObject;

                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('The default record Name must be'));              
            }

            // Properly set the default
            parentTestSObject.Name = 'Default';
            parentTestSObject.utl__Is_Default__c = true;
            update parentTestSObject;


            try{                
                delete parentTestSObject;

                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('The default record cannot be deleted.'));
            }



            try{
                parentTestSObject.Name = 'Test Name';
                update parentTestSObject;

                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('The default record Name cannot be changed.'));
            }

            try{
                parentTestSObject.utl__Is_Default__c = false;
                update parentTestSObject;

                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('The default record cannot be updated (Is Default cannot be unchecked).'));
            }

            
            try{
                
                insert new utl__Parent_Test_SObject__c(
                    Name = 'Default',
                    utl__Is_Default__c = true
                );
                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('There can be only one default record.'));
            }



            utl__Parent_Test_SObject__c ptso1 = new utl__Parent_Test_SObject__c(
                Name = 'Default',
                utl__Is_Default__c = false
            );
            insert ptso1;

            utl__Parent_Test_SObject__c ptso2 = new utl__Parent_Test_SObject__c(
                Name = 'Default',
                utl__Is_Default__c = false
            );
            insert ptso2;

            try{
                
                ptso1.utl__Is_Default__c = true;
                update ptso1;
                
                // Make sure this part of the code is not reached without throwing an error
                utl.Tst.assertExceptionHasBeenThrow();

            }catch(Exception e){
                Assert.areEqual(true, e.getMessage().contains('There can be only one default record.'));
            }
        }
    }


   
}
