CREATE PROCEDURE [stage].[sp_TrackChanges_Centura_Record8_DW_Load]                
        (                  
          @intClientID   as int,                   
          @intJobID    as int,               
          @intJobRunLogID  as int,                  
          @intTestMode   as int,                  
          @intAuditMode   as int,              
          @intTrackChanges  as int                       
        )                  
                
                
AS                
              
/******************************************************************                
Purpose : This Proc will perform post-track change logic to the              
   standard Record8 DW Loads              
                
Inputs  :   ClientID                
   JobID                
   LoadLogID                
   TestMode                
   AuditMode                
   Print SQL Only                  
                
Returns :   None                
                
Authors : Jeremy Gannaway   04/15/2011              
                
History: Jeremy Gannaway   03/07/2012              
    -Added extra fields to compare when archiving.  This is              
    for AOL, fields added - FirstGivenName, StateCode              
                
    Gaye Finn 03/16/2012 Added WorkedHoursQuantity for AOL       
          
          
    Gaye Finn 12/20/1012 Added PayRate,FTE,ProcessLevelCode,SalaryClassIdentifier For Wheaton      
    
    Gaye Finn 03/20/2013 Modified Field List as production error meant the field list was not parsed correctly    
Notes:                 
              
Example: EXEC dbo.[sp_TrackChanges_Standard_Record8_DW_Load] @intClientID=20026,               
              @intJobID=1548,               
              @intJobRunLogID =-1,              
              @intTestMode=0,              
              @intAuditMode=0,              
              @intTrackChanges=1              
                            
*******************************************************************/                
                
DECLARE @intError   int                
DECLARE @varMessage   varchar(2000)                
DECLARE @varSPName   varchar(100)                
DECLARE @varLogMsg   varchar(255)              
              
SET  @varSPName = object_name(@@procid)            
              
/*************************************************************************                
 Update Terms Already Reported                
*************************************************************************/                
SET @varLogMsg = 'Update Terms Already Reported'                
                
UPDATE dw              
SET mapErrorCode = 99              
FROM dwMapRecord8 dw              
 INNER JOIN dwMapRecord8ArchiveHistory dwA              
  ON dw.mapJobID = dwA.mapJobID              
  AND dw.mapDirectionFlag = dwA.mapDirectionFlag              
  AND dw.CustomerIdentifier = dwA.CustomerIdentifier               
  AND dw.EmployeeIdentifier = dwA.EmployeeIdentifier               
  AND dw.mapActionCode = dwA.mapActionCode              
WHERE dw.mapJobID = @intJobID              
 AND dw.mapDirectionFlag = 0              
 AND dw.mapActionCode = 'T'              
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR               
              
IF @@ERROR != 0               
 BEGIN              
  SET @intError = 1              
  GOTO ERRORHANDLER              
 END              
              
/*************************************************************************                
 Dynamic Mapping 2              
*************************************************************************/                
SET @varLogMsg = 'Dynamic Mapping 2'                
                
EXEC sp_br_DataIO_DynamicMapping @intClientID,                
         @intJobID,                
         1,                
         @intJobRunLogID,                
         2              
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
              
IF @@ERROR != 0               
 BEGIN              
  SET @intError = 1              
  GOTO ERRORHANDLER              
 END              
              
/*************************************************************************              
 Archive Data - sp_BATL_Archive_Table              
*************************************************************************/               
IF(@intTestMode = 0)              
BEGIN              
              
UPDATE dw              
SET mapErrorCode = NULL              
FROM dwMapRecord8 dw              
WHERE dw.mapJobID = @intJobID              
 AND dw.mapDirectionFlag = 0              
 AND dw.mapActionCode = 'T'              
              
DECLARE @fieldList varchar(8000)              
SET @fieldList = 'mapRecordType,mapActionCode,CustomerIdentifier,EmployeeIdentifier,CompanyCode,'
set @FieldList = @FieldList + 'RowBeginDate,RowBeginTime,AccountingCode,AccountingDescriptionText,'
set @FieldList = @FieldList + 'AverageMICPEarningsAmount,BillingPropertyIdentifier,ChoiceCode,CommissionIndicator,'
set @FieldList = @FieldList + 'ComponentCode,CostCenterCode,DepartmentLocationText,DivisionIdentifier,DivisionName,'
set @FieldList = @FieldList + 'EmployeeTypeCode,EthnicGroupCode,FullTimePartTimeCode,FunctionalAreaDescriptionText,'
set @FieldList = @FieldList + 'GradeCode,GrossBenefitAmount,HighestEducationLevelCode,HumanResourcesGeographicLocationCode,'
set @FieldList = @FieldList + 'HumanResourcesRepName,LastIncreaseDate,LobIdentifier,LocationCode,ManagerElectronicAddressText,'
set @FieldList = @FieldList + 'ManagerIdentifier,ManagerName,ManagerPhoneNumberText,NetPayableAmount,OccupationCode,'
set @FieldList = @FieldList + 'OrganizationGroupIdentifier,PayFrequencyCode,PayGroupIdentifier,PhoneNumberText,'
set @FieldList = @FieldList + 'PayrollEmployeeIdentifier,PlanCode,PositionEntryCode,ProfessionalExperienceDate,SectorCode,'
set @FieldList = @FieldList + 'SubscriberIdentifier,SupervisorIdentifier,TaxLocationDescriptionText,TerminationCode,'
set @FieldList = @FieldList + 'TerminationDescriptionText,WagePeriodIdentifier,WageRate,WalkerFunctionalAreaAddress,'
set @FieldList = @FieldList + 'WBSCode,WorkersCompensationLocationCode,DepartmentDescriptionText,DivisionCode,JobCode,'
set @FieldList = @FieldList + 'JobDescriptionText,WarehouseActionCode,WarehouseCurrentRowIndicator,WarehouseLoadTimestamp,'
set @FieldList = @FieldList + 'AccidentStateCode,CaseNumberIdentifier,DiagnosisConditionDescriptionText,ElectronicAddressText,'
set @FieldList = @FieldList + 'FacilityCode,FaxNumberText,FirstOfficeVisitDate,HomePhoneNumberText,LastHireDate,LastWorkedDate,'
set @FieldList = @FieldList + 'LeaveStartDate,MedicalCategoryDescriptionText,MiddleInitialName,NextTreatmentDate,ProviderCityName,'
set @FieldList = @FieldList + 'ProviderFaxNumberText,ProviderFirstGivenName,ProviderLastName,ProviderMiddleInitialName,'
set @FieldList = @FieldList + 'ProviderPhoneNumberText,ProviderPostalCode,ProviderStateCode,SupervisorName,SupervisorPhoneNumberText,'
set @FieldList = @FieldList + 'TaxpayerIdentifier,TaxpayerTypeCode,WorkPhoneNumberText,WorkedHoursQuantity,AnnualSalaryAmount,CityName,'
set @FieldList = @FieldList + 'EmployeeAdjustedHireDate,EmployeeBirthDate,EmployeeGenderCode,EmployeeOriginalHireDate,'
set @FieldList = @FieldList + 'EmployeeStatusCode,FirstGivenName,FirstLineAddress,LastName,LastPayIncreaseDate,MaritalStatusCode,'
set @FieldList = @FieldList + 'MedicalPlanCode,OriginalBenefitDate,PayRate,PostalCode,SalaryClassIdentifier,SecondLineAddress,'
set @FieldList = @FieldList + 'StateCode,STDPlanCode,STDStartDate,WorkStateCode,FICATaxableIdentifier,FullTimeEquivalentQuantity,'
set @FieldList = @FieldList + 'HighCompensationIndicator,DepartmentCode,ProcessLevelCode,FTE'

                            
                               
SET  @varLogMsg = 'sp_BATL_Archive_Table'              
              
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1549, 'CustomerIdentifier,EmployeeIdentifier,EmployeeTypeCode,EthnicGroupCode', 1, 0, 0, @fieldList              
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR               
              
IF @@ERROR != 0               
 BEGIN              
  SET @intError = 1              
  GOTO ERRORHANDLER              
 END              
END              
              
               
RETURN              
              
ERRORHANDLER:                
  --Get the SP Name
 SELECT @varSPName = object_name(@@PROCID)              
              
 -- Store the Error Message in the var              
 SELECT @varMessage =               
  CASE @intError              
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'              
   ELSE 'General Error at ' + Cast(@intError as varchar)              
  END              
              
 --This will Raise the Error with the SP Name :: Error Message Set Above              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')              
               
 /*************************************************************************              
  Log Error and Conclude Job Logging to mapDataProcessorMonitor              
 *************************************************************************/              
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0              
               
               
 RAISERROR(@varMessage, 16, 1)              
              
 RETURN 

go
DBA.stagetodbo
go