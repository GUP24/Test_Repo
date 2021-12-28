CREATE PROCEDURE [stage].[sp_JobLogic_SpecializedEducation_C02]                                                                                              
      (                                                                                                
       @intClientID    as int,                                                                                                 
       @intJobID      as int,                                                                                              
       @intSystemID  as int,                                                                                              
       @intJobRunLogID  as int,                                                                                              
       @intTestMode    as int,                                                                                                
       @intAuditMode    as int,                                                                                                
       @intTrackChanges as int                                                                                                
      )                                                                                                
                                                                                              
                                                                                              
AS                                                                                              
                                                                                              
/******************************************************************                                                                                              
Purpose : This Proc will run job-specific logic for the Specialized Education C02                                                                                          
                                                                                              
                                                                                                 
Returns :   None                                                                                              
                                                                                              
Authors : P Killalea 23/July/2012                                                                                             
                                                                                              
History:                                                                                         
                                                                                              
Notes:                                                                                                
                                                                                            
Example: EXECUTE [sp_JobLogic_SpecializedEducation_C02]   7038 ,2386  ,3  ,-1  ,0  ,0  ,1                                                                                            
*******************************************************************/                                                                                              
                                                                                              
DECLARE @intError    int                                 
DECLARE @varMessage    varchar(255)                    
DECLARE @varSPName    varchar(50)                                                     
                                                                                              
DECLARE @varStoredProc   varchar(200)                                                    
DECLARE @varLogMsg    varchar(500)                                                                                        
                                                                                     
                                                                                            
DECLARE @vcRegValue VARCHAR(255)                                                                                                 
                                                                                  
                                                                
/*                                           
 DECLARE @intClientID  int                                         
 DECLARE @intJobID   int                                                                                              
 DECLARE @intJobRunLogID  int                                                                                            
 DECLARE @intTestMode  int                                                                  
 DECLARE @intAuditMode  int                                                                                              
 DECLARE @intTrackChanges int                                                                                              
                                                       
 SET  @intClientID  = 22032                                                                                           
 SET  @intJobID    = 2032                                                                                      
 SET  @intJobRunLogID  = -1                                                                                              
 SET  @intTestMode   = 1                                                                                              
 SET  @intAuditMode  = 0                                                         
 SET  @intTrackChanges = 0                                                                                              
*/                                                                                              
                                                                                      
BEGIN TRY                                                                                              
                                                                                              
 Set @varSPName = 'sp_JobLogic_SpecializedEducation_C02'                                                                                            
                                                                                                                                                              
                                                                                        
/******************************************************************                        
  Add the Header Record                                                                                                       
*******************************************************************/                                                                                                       
                        
SET @varLogMsg = ' Add the Header Record '                                                             
                                                                    
INSERT INTO DataIOGenericBSWIFT                                                                                              
 (                                                                                        
 [mapJobID],                                                                                               
 [mapJobRunLogID],                                                                             
 [mapDirectionFlag],                                                                                               
 [mapSystemID],                                                            
 [mapClientID],                                         
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                               
 [KeyField2],                                                                           
 [KeyField3],                               
 [Field1],                                                                                               
 [Field2],    
 [Field3],                                                                                               
 [Field4],    
 [Field5],                                                                                               
 [Field6],    
 [Field7],                                                                                               
 [Field8],    
 [Field9],                                                                                               
 [Field10],    
 [Field11],                                                                                               
 [Field12],    
 [Field13],                                                                                               
 [Field14],    
 [Field15],                                                                                               
 [Field16],    
 [Field17],                                                                                               
 [Field18],    
 [Field19],                                                                                               
 [Field20],    
 [Field21],                                                                                               
 [Field22],    
 [Field23],                                                                                               
 [Field24],    
 [Field25],                                                                                               
 [Field26],    
 [Field27],                                                                                               
 [Field28],    
 [Field29],                                                                                               
 [Field30],    
 [Field31],    
 [Field32],    
 [Field33]                                                                         
                                                                                 
)                                                                                        
                                                            
                                                                                        
                                  
(                                                                  
SELECT DISTINCT                                                                                               
 @intJobID,                                                                                               
 @intJobRunLogID,                                                                    
 '0',                                                                                          
 '1',                                                                                         
 @intClientID,                                                                                               
 'H',               
 -1,                                                                                              
 'H',                                                    
 'H',                                                                                          
 'ClientName',                                                              
 'ClientDivisionName',    
 'Salutation',   
 'First Name',                                         
 'Middle Name',    
 'Last Name',    
 'SSN',    
 'IndividualID',    
 'Email',    
 'Phone',    
 'Phone2',    
 'Address1',    
 'Address2',    
 'City',    
 'State',    
 'PostalCode',     
 'Country',    
 'PremiumAddressSameAsPrimary',    
 'PremiumAddress1',    
 'PremiumAddress2',    
 'PremiumCity',    
 'PremiumStateOrProvince',    
 'PremiumPostalCode',    
 'PremiumCountry',    
 'SEX',    
 'Birth Date',    
 'TobaccoUse',    
 'EmployeeType',    
 'EmployeePayrollType',    
 'YearsOfService',    
 'PremiumCouponType',    
 'UsesHCTC',    
 'Active'    
     
)                                                                                    
                                                                                         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                                                   
                                                                          
                                                                               
/******************************************************************                        
  Add the EMP Records                                                                                                       
*******************************************************************/                                                                                                       
                        
SET @varLogMsg = 'Add the EMP Records'                                                             
                                                                    
INSERT INTO DataIOGenericBSWIFT                                                                                              
 (                                                                                        
 [mapJobID],                                                                                               
 [mapJobRunLogID],                                                                                               
 [mapDirectionFlag],                                                                                               
 [mapSystemID],                                                            
 [mapClientID],                                         
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                               
 [KeyField2],                                                                           
 [KeyField3],                               
 [Field1],                                                                                               
 [Field2],    
 [Field3],                                                                                               
 [Field4],    
 [Field5],                                                                                               
 [Field6],    
 [Field7],                                                                                               
 [Field8],    
 [Field9],                                                                                               
 [Field10],    
 [Field11],                                                                                               
 [Field12],    
 [Field13],                                                                                               
 [Field14],    
 [Field15],                                                                                               
 [Field16],    
 [Field17],                                                                                               
 [Field18],    
 [Field19],                                                                                               
 [Field20],    
 [Field21],                                       
 [Field22],    
 [Field23],                                                                                               
 [Field24],    
 [Field25],                                                                                               
 [Field26],    
 [Field27],                               
 [Field28],    
 [Field29],                                                                                               
 [Field30],    
 [Field31],    
 [Field32],    
 [Field33]                                                                         
                                                                                 
)                                                                                        
                                                          
                                                                                        
                                  
(                                                                  
SELECT DISTINCT                                                                                               
 @intJobID,                                                                                               
 @intJobRunLogID,                                                                    
 '0',                                                                                          
 '1',                                                                                         
 @intClientID,                                                                                               
 'EMP',                                                                                              
 EMP.MemberID,               
 EMP.MemberID,                                                    
 EMP.MemberID,                                                                                          
 'Specialized Education Services Inc 16773',                                                              
 Case EMP.DivisionCode
	When 'KDZ' Then 'EELDS LLC'
	When '4GV' Then 'Specialized Education of Arizona Inc'
	When 'KDN' Then 'Specialized Education of California Inc'
	When 'KDM' Then 'Specialized Education of Connecticut Inc'
	When 'KDT' Then 'Specialized Education of DC Inc'
	When 'KDE' Then 'Specialized Education of Delaware Inc'
	When 'F51' Then 'Specialized Education of Illinois Inc'
	When '49B' Then 'Specialized Education of Massachusetts Inc'
	When 'KDQ' Then 'Specialized Education of MD Inc'
	When '4Z5' Then 'Specialized Education of Missouri Inc'
	When 'KSE' Then 'Specialized Education of Rhode Island Inc'
	When '3Z4' Then 'Specialized Education of Virginia Inc'
	When 'KDA' Then 'Specialized Education Services Inc'
	When '6NT' Then 'Success Schools Services LLC'
 End,
 EMP.NamePrefix,    
 EMP.NameFirst,                                         
 EMP.NameMiddle,    
 EMP.NameLast,    
 REPLACE(EMP.SSN,'-',''),    
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 EMP.Address1,    
 EMP.Address2,    
 EMP.City,    
 EMP.State,    
 EMP.Zip,    
 CASE     
 WHEN EMP.Country = 'USA' THEN NULL    
 ELSE EMP.Country    
 END,    
/*********************************************************************************************************************************************/
'PremiumAddressSameAsPrimary',    
'PremiumAddress1',    
'PremiumAddress2',    
'PremiumCity',    
'PremiumStateOrProvince',    
'PremiumPostalCode',    
'PremiumCountry',    
/*********************************************************************************************************************************************/
 EMP.GenderCode,    
 convert (VarChar(10),EMP.BirthDate,101),    
 'UNKNOWN',    
 'UNKNOWN',    
 'UNKNOWN',    
 NULL,    
 'COUPONBOOK',    
 'FALSE',    
 'TRUE'    
     
FROM DataIOMember EMP      
INNER JOIN DataIOMemberCoverage MC    
ON MC.MemberID = EMP.MemberID    
AND MC.PlanID IN (78232,78645,78648,79032,78649)    
AND EMP.mapJobID = MC.mapJobID    
    
WHERE EMP.mapJobID = @intJobID     
AND EMP.RelationCode = 1    
     
)     
                                                                                 
                                                                                         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                                                   
                    
    
/******************************************************************                        
  Add the EVENT Records                                                                                                       
*******************************************************************/                                                                                                       
                        
SET @varLogMsg = 'Add the EVENT Records'                                                             
                                                                    
INSERT INTO DataIOGenericBSWIFT                                     
 (                                                                                        
 [mapJobID],                                                                                               
 [mapJobRunLogID],                                                                                               
 [mapDirectionFlag],                                                                             
 [mapSystemID],                                                            
 [mapClientID],                                         
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                               
 [KeyField2],                                                                           
 [KeyField3],                               
 [Field1],                                                                                               
 [Field2],    
 [Field3],                                                                                               
 [Field4],    
 [Field5],                                                                                               
 [Field6],    
 [Field7],                                                                                               
 [Field8]                                                                   
)                                                                                        
(SELECT DISTINCT                                                                                               
 @intJobID,                                                                                               
 @intJobRunLogID,                                                                    
 '0',                                                                                          
 '1',                                                                                         
 @intClientID,                                                                                               
 'EVENT',                                                                                              
 ME.MemberID,               
 ME.MemberID,               
 MC.PlanID,                                                                                          
 'TERMINATION',                                                              
 convert (VarChar(10),MC.CoverageEndDate,101),    
 convert (VarChar(10),MC.CoverageBeginDate,101),    
 REPLACE(ME.SSN,'-',''),                                         
 NULL,    
 NULL,    
 NULL,    
 NULL    
     
     
FROM DataIOMember ME    
INNER JOIN DataIOMemberCoverage MC      
ON ME.MemberID = MC.MemberID    
AND ME.MapJobID = MC.MapjobID    
AND MC.mapErrorCode IS NULL    
AND MC.PlanID IN (78232,78645,78648,79032,78649)    
    
WHERE ME.mapJobID = @intJobID     
     
)     
                                                                                 
                                                                                         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR       
                                                                                                     
    
/******************************************************************                        
  Add the PLAN Records                                                                                                       
*******************************************************************/                                                   
                        
SET @varLogMsg = 'Add the PLAN Records'                                                             
                                                                    
INSERT INTO DataIOGenericBSWIFT                                                                                              
 (                                                                                        
 [mapJobID],                                                                      
 [mapJobRunLogID],                                                                                               
 [mapDirectionFlag],                                                                                               
 [mapSystemID],                                                            
 [mapClientID],                                         
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                               
 [KeyField2],                                                                           
 [KeyField3],                               
 [Field1],                                                                                               
 [Field2],    
 [Field3],                                                                                               
 [Field4],    
 [Field5],                                                                                               
 [Field6],    
 [Field7],                                                                                               
 [Field8],    
 [Field9],                                                                                               
 [Field10],    
 [Field11],                                                                                               
 [Field12],    
 [Field13],                                                                                               
 [Field14],    
 [Field15]                                                                      
                                                                                 
)                                                                                        
                                                          
                                                                                        
                                  
(                                                                  
SELECT DISTINCT                                                                                               
 @intJobID,                                                                                               
 @intJobRunLogID,                                                                    
 '0',                                                                                          
 '1',                                                                                         
 @intClientID,                                                                                               
 'PLAN',                                                                                              
 ME.MemberID,               
 ME.MemberID,               
 MC.PlanID,                                                                                          
 Case CBP.ImportCode
	When 'P001' Then 'CIGNA Medical OAP Copay'
	When 'P002' Then 'CIGNA Medical OAP Copay (CA)'
	When 'P011' Then 'CIGNA Dental PPO	P011'
	When 'P013' Then 'CIGNA Dental Choice'
	When 'P021' Then 'CIGNA Vision'
 End,
 Cast (Month(DateAdd (Month,1,GetDate ())) As VarChar(2)) + '/01/' + Cast (Year(DateAdd (Month,1,GetDate ())) As VarChar(4)),
 NULL,    
 CASE MC.TierID    
 WHEN '7' THEN 'EE+CHILDREN'       
 WHEN '1' THEN 'EE'    
 WHEN '3' THEN 'EE+SPOUSE'    
 WHEN '8' THEN 'EE+FAMILY'       
 END,                                   
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 NULL,    
 'FALSE',    
/*********************************************************************************************************************************************/
'-Mapping Tab-'    
/*********************************************************************************************************************************************/
     
FROM DataIOMember ME    
INNER JOIN DataIOMemberCoverage MC      
ON ME.MemberID = MC.MemberID    
AND ME.MapJobID = MC.MapjobID    
AND MC.mapErrorCode IS NULL    
AND MC.PlanID IN (78232,78645,78648,79032,78649)    
Inner Join DataIOClientBenefitPlan  CBP
ON CBP.MapJobID = MC.MapjobID    
AND CBP.mapErrorCode IS NULL    
AND CBP.PlanID = MC.PlanID
WHERE ME.mapJobID = @intJobID     
     
)     
                                                                                 
                                                                                         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
    
/******************************************************************                        
  Add the DEP Records                                                 
*******************************************************************/                                                                                                       
                        
SET @varLogMsg = 'Add the DEP Records'                                                             
                                                                    
INSERT INTO DataIOGenericBSWIFT                                                                                              
 (                                                                                        
 [mapJobID],                                                                                               
 [mapJobRunLogID],                                                                                               
 [mapDirectionFlag],                                                                                               
 [mapSystemID],                                                            
 [mapClientID],                                         
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                               
 [KeyField2],                                                                           
 [KeyField3],                               
 [Field1],                                                                                               
 [Field2],    
 [Field3],                                                                                               
 [Field4],    
 [Field5],                                                                                               
 [Field6],    
 [Field7],                                                                                               
 [Field8],    
 [Field9],                                                                                               
 [Field10],    
 [Field11],                                                                                               
 [Field12],    
 [Field13],                                                                                               
 [Field14],    
 [Field15],    
 [Field16],    
 [Field17],                                                                                               
 [Field18],    
 [Field19],                                                                                               
 [Field20]                                                                     
                                                                                 
)                                                                                        
                                                          
                                                                                        
                                  
(                                                                  
SELECT DISTINCT                                                                                               
 @intJobID,                                                                                               
 @intJobRunLogID,                                                                    
 '0',                                                                                          
 '1',                                                                                         
 @intClientID,                                                                                               
 'DEP',                                                                                              
 EMP.MemberID,               
 EMP.MemberID,                                                                                          
 DEP.MemberID,                                                                                          
 REPLACE(DEP.SSN,'-',''),                                                              
 CASE DEP.RelationCode    
 WHEN '7' THEN 'Spouse'    
 WHEN '18' THEN 'Child'    
 END,    
 NULL,    
 DEP.NameFirst,                                   
 DEP.NameMiddle,    
 DEP.NameLast,    
 NULL,    
 NULL,    
 NULL,    
/*********************************************************************************************************************************************/
'-TrueIfSameAsEmp-',    
 --Address Stuff--    
NULL,    
NULL,    
NULL,    
NULL,    
NULL,    
NULL,    
NULL,    
/*********************************************************************************************************************************************/
 DEP.GenderCode,    
 convert (VarChar(10),DEP.BirthDate,101),    
 'FALSE'     
     
FROM DataIOMember DEP    
INNER JOIN DataIOMember EMP      
ON DEP.SubscriberID = EMP.SubscriberID    
AND DEP.mapJobID = EMP.mapJobID    
    
WHERE DEP.mapJobID = @intJobID AND DEP.RelationCode != 1     
     
)     
                                                                                 
                                                                                         
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
    
/******************************************************************                        
  Add the INITIAL Records                                                                                                       
*******************************************************************/                                                                                                       
                        
SET @varLogMsg = 'Add the INITIAL Records'                                                             
                                                                    
INSERT INTO DataIOGenericBSWIFT                                                                                              
 (                                                                                        
 [mapJobID],                                                                                               
 [mapJobRunLogID],                                                                                               
 [mapDirectionFlag],                                                                                               
 [mapSystemID],                                                            
 [mapClientID],                                         
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                               
 [KeyField2],                                                                           
 [KeyField3],                               
 [Field1]                                                                                             
                                                                               
)                                                                                        
                                                          
                                                                                        
                                  
(                                                                  
SELECT DISTINCT                                                                                               
 @intJobID,                                                                                               
 @intJobRunLogID,                                                                    
 '0',                                                           
 '1',                                                                                         
 @intClientID,                                                                                               
 'INITIAL',                                                                                          
 EMP.MemberID,               
 DEP.MemberID,                                                                                          
 DEP.MemberID,                                                                                          
 Case CBP.ImportCode
	When 'P001' Then 'CIGNA Medical OAP Copay'
	When 'P002' Then 'CIGNA Medical OAP Copay (CA)'
	When 'P011' Then 'CIGNA Dental PPO	P011'
	When 'P013' Then 'CIGNA Dental Choice'
	When 'P021' Then 'CIGNA Vision'
  End
     
FROM DataIOMember DEP    
INNER JOIN DataIOMember EMP      
ON DEP.SubscriberID = EMP.SubscriberID    
AND DEP.mapJobID = EMP.mapJobID  
INNER JOIN DataIOMemberCoverage MC      
ON DEP.MemberID = MC.MemberID    
AND DEP.MapJobID = MC.MapjobID    
AND MC.mapErrorCode IS NULL    
AND MC.PlanID IN (78232,78645,78648,79032,78649)  
Inner Join DataIOClientBenefitPlan  CBP
ON CBP.MapJobID = MC.MapjobID    
AND CBP.mapErrorCode IS NULL    
AND CBP.PlanID = MC.PlanID
WHERE DEP.mapJobID = @intJobID AND DEP.RelationCode != 1     
    
)     
                                                                                 
                                                                     
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
    
                                                                                          
END TRY                                                                                   
                                                                             
BEGIN CATCH                                                                                              
--Get the SP Name from the SysObjects Table                                                                     
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                                                                            
                                                                                            
   -- Store the Error Message in the var                        
     
                                                                         
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                                
  
    
      
        
          
            
                                                                                               
   --This will Raise the Error with the SP Name :: Error Message Set Above            
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                    
                                                                                               
   /*************************************************************************                                                                                            
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                                            
   *************************************************************************/                                                                                            
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                                            
                                 
                                                                                               
   RAISERROR(@varMessage, 16, 1)                                                                                            
                                                                  
   END CATCH; 
   
 Go
 
 Exec dba.StageToDbo
 Go