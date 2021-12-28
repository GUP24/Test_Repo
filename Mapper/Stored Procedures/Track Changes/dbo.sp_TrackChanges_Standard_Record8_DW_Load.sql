CREATE PROCEDURE stage.sp_TrackChanges_Standard_Record8_DW_Load                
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
              
SET  @varSPName = 'sp_TrackChanges_Standard_Record8_DW_Load'                
              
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
SET @fieldList = 'mapRecordType,mapActionCode,CustomerIdentifier,EmployeeIdentifier,CompanyCode,RowBeginDate,'
SET @fieldList = @fieldList + 'RowBeginTime,AccountingCode,AccountingDescriptionText,AverageMICPEarningsAmount,BillingPropertyIdentifier,ChoiceCode,CommissionIndicator,ComponentCode,CostCenterCode,DepartmentLocationText,'
SET @fieldList = @fieldList + 'DivisionIdentifier,DivisionName,EmployeeTypeCode,EthnicGroupCode,FullTimePartTimeCode,FunctionalAreaDescriptionText,GradeCode,GrossBenefitAmount,HighestEducationLevelCode,HumanResourcesGeographicLocationCode,'
SET @fieldList = @fieldList + 'HumanResourcesRepName,LastIncreaseDate,LobIdentifier,LocationCode,ManagerElectronicAddressText,ManagerIdentifier,ManagerName,ManagerPhoneNumberText,NetPayableAmount,OccupationCode,'
SET @fieldList = @fieldList + 'OrganizationGroupIdentifier,PayFrequencyCode,PayGroupIdentifier,PhoneNumberText,PayrollEmployeeIdentifier,PlanCode,PositionEntryCode,ProfessionalExperienceDate,SectorCode,SubscriberIdentifier,'
SET @fieldList = @fieldList + 'SupervisorIdentifier,TaxLocationDescriptionText,TerminationCode,TerminationDescriptionText,WagePeriodIdentifier,WageRate,WalkerFunctionalAreaAddress,WBSCode,WorkersCompensationLocationCode,DepartmentDescriptionText,'
SET @fieldList = @fieldList + 'DivisionCode,JobCode,JobDescriptionText,WarehouseActionCode,WarehouseCurrentRowIndicator,WarehouseLoadTimestamp,AccidentStateCode,CaseNumberIdentifier,DiagnosisConditionDescriptionText,ElectronicAddressText,'
SET @fieldList = @fieldList + 'FacilityCode,FaxNumberText,FirstOfficeVisitDate,HomePhoneNumberText,LastHireDate,LastWorkedDate,LeaveStartDate,MedicalCategoryDescriptionText,MiddleInitialName,NextTreatmentDate,ProviderCityName,ProviderFaxNumberText,'
SET @fieldList = @fieldList + 'ProviderFirstGivenName,ProviderLastName,ProviderMiddleInitialName,ProviderPhoneNumberText,ProviderPostalCode,ProviderStateCode,SupervisorName,SupervisorPhoneNumberText,TaxpayerIdentifier,TaxpayerTypeCode,WorkPhoneNumberText,'
SET @fieldList = @fieldList + 'WorkedHoursQuantity,AnnualSalaryAmount,CityName,EmployeeAdjustedHireDate,EmployeeBirthDate,EmployeeGenderCode,EmployeeOriginalHireDate,EmployeeStatusCode,FirstGivenName,FirstLineAddress,LastName,LastPayIncreaseDate,'
SET @fieldList = @fieldList + 'MaritalStatusCode,MedicalPlanCode,OriginalBenefitDate,PayRate,PostalCode,SalaryClassIdentifier,SecondLineAddress,StateCode,STDPlanCode,STDStartDate,WorkStateCode,FICATaxableIdentifier,FullTimeEquivalentQuantity,'
SET @fieldList = @fieldList + 'HighCompensationIndicator,DepartmentCode,ProcessLevelCode,FTE'
                
SET  @varLogMsg = 'sp_BATL_Archive_Table'              
              
EXEC sp_BATL_Archive_Table @intClientID, @intJobID, 1, 0, 1549, 'CustomerIdentifier,EmployeeIdentifier', 1, 0, 0, @fieldList              
              
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR               
              
IF @@ERROR != 0               
 BEGIN              
  SET @intError = 1              
  GOTO ERRORHANDLER              
 END              
END              
              
               
RETURN              
              
ERRORHANDLER:                
  --Get the SP name              
 SELECT @varSPName = object_name(@@procid)              
              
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
dba.stagetodbo
go
