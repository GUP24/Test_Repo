create procedure stage.sp_DataIO_Move_FML_And_BAS_to_DataIO_Ally
       (
        @intClientID  int,
        @intJobID    int,
        @intSystemID  int,
        @intDirectionFlag int
       )
AS Begin

/******************************************************************
Purpose : This Proc will populate the Ally  DataIO table(s) with FML & BAS data

Table(s):
 sp_DataIO_Move_FML_to_DataIO_All
 sp_DataIO_Move_TCS_to_DataIO_All
 dwMapRecord8

Inputs  :   mapClientID
   mapJobID
   mapSystemID
   mapJobRunLogID
   mapDirectionFlag

Returns :   None

Authors : Séamus Cunningham  30/March/2015

History:

Notes:
-- EXEC DBA.StageToDBO
*******************************************************************/

Declare @intError int
Declare @varMessage varchar(2000)
Declare @varSPName varchar(100)
Declare @varLogMsg varchar(255)

Declare @intEmployersID int = @intClientID
Declare @intJobsID int = @intJobID

Declare @intJobRunLogID int
Declare @vcRegValue varchar(255)

SET  @varSPName = 'sp_DataIO_Move_FML_And_BAS_to_DataIO_Ally'

Begin Try

 /******************************************************************
  Get JobRunLogID
 *******************************************************************/
 Set @varLogMsg = 'Get JobRunLogID'

 Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue Output

 Set @intJobRunLogID = @vcRegValue

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/*************************************************************************
Move FML Data to DataIO
*************************************************************************/
EXEC sp_DataIO_Move_FML_to_DataIO_All @intEmployersID, @intJobsID, 3, 1

/*************************************************************************
Move TCS data to DataIO
*************************************************************************/
EXEC sp_DataIO_Move_TCS_to_DataIO_All @intEmployersID, @intJobsID, 3, 1

/*************************************************************************
 Move Record 8 data into the dwMapRecord8 table
*************************************************************************/

 Set @varLogMsg = 'Move BAS data into the dwMapRecord8 table'

 Insert Into dwMapRecord8 (
  mapDataChangeDate,
  mapJobID,
  mapJobRunLogID,
  mapDirectionFlag,
  mapSystemID,
  mapClientID,
  mapRecordType,
  mapActionCode,
  mapErrorCode,
  CustomerIdentifier,
  EmployeeIdentifier,
  CompanyCode,
  RowBeginDate,
  RowBeginTime,
  AccountingCode,
  AccountingDescriptionText,
  AverageMICPEarningsAmount,
  BillingPropertyIdentifier,
  ChoiceCode,
  CommissionIndicator,
  ComponentCode,
  CostCenterCode,
  DepartmentCode,
  DepartmentLocationText,
  DivisionIdentifier,
  DivisionName,
  EmployeeTypeCode,
  EthnicGroupCode,
  FullTimePartTimeCode,
  FunctionalAreaDescriptionText,
  GradeCode,
  GrossBenefitAmount,
  HighestEducationLevelCode,
  HumanResourcesGeographicLocationCode,
  HumanResourcesRepName,
  LastIncreaseDate,
  LobIdentifier,
  LocationCode,
  ManagerElectronicAddressText,
  ManagerIdentifier,
  ManagerName,
  ManagerPhoneNumberText,
  NetPayableAmount,
  OccupationCode,
  OrganizationGroupIdentifier,
  PayFrequencyCode,
  PayGroupIdentifier,
  PhoneNumberText,
  PayrollEmployeeIdentifier,
PlanCode,
  PositionEntryCode,
  ProfessionalExperienceDate,
  SectorCode,
  SubscriberIdentifier,
  SupervisorIdentifier,
  TaxLocationDescriptionText,
  TerminationCode,
  TerminationDescriptionText,
  WagePeriodIdentifier,
  WageRate,
  WalkerFunctionalAreaAddress,
  WBSCode,
  WorkersCompensationLocationCode,
  DepartmentDescriptionText,
  DivisionCode,
  JobCode,
  JobDescriptionText,
  WarehouseActionCode,
  WarehouseCurrentRowIndicator,
  WarehouseLoadTimestamp,
  AccidentStateCode,
  CaseNumberIdentifier,
  DiagnosisConditionDescriptionText,
  ElectronicAddressText,
  FacilityCode,
  FaxNumberText,
  FirstOfficeVisitDate,
  HomePhoneNumberText,
  LastHireDate,
  LastWorkedDate,
  LeaveStartDate,
  MedicalCategoryDescriptionText,
  MiddleInitialName,
  NextTreatmentDate,
  ProviderCityName,
  ProviderFaxNumberText,
  ProviderFirstGivenName,
  ProviderLastName,
  ProviderMiddleInitialName,
  ProviderPhoneNumberText,
  ProviderPostalCode,
  ProviderStateCode,
  SupervisorName,
  SupervisorPhoneNumberText,
  TaxpayerIdentifier,
  TaxpayerTypeCode,
  WorkPhoneNumberText,
  WorkedHoursQuantity,
  AnnualSalaryAmount,
  CityName,
  EmployeeAdjustedHireDate,
  EmployeeBirthDate,
  EmployeeGEnderCode,
  EmployeeOriginalHireDate,
  EmployeeStatusCode,
  FirstGivenName,
  FirstLineAddress,
  LastName,
  LastPayIncreaseDate,
  MaritalStatusCode,
  MedicalPlanCode,
  OriginalBenefitDate,
  PayRate,
  PostalCode,
  ProcessLevelCode,
  SalaryClassIdentifier,
  SecondLineAddress,
  StateCode,
  STDPlanCode,
  STDStartDate,
  WorkStateCode,
  FICATaxableIdentifier,
  FullTimeEquivalentQuantity,
  HighCompensationIndicator)
 Select mapDataChangeDate,
  @intJobID,
  mapJobRunLogID,
  1,
  mapSystemID,
  mapClientID,
  mapRecordType,
  NULL,
  NULL,
  CustomerIdentifier,
  EmployeeIdentifier,
  CompanyCode,
  RowBeginDate,
  RowBeginTime,
  AccountingCode,
  AccountingDescriptionText,
  AverageMICPEarningsAmount,
  BillingPropertyIdentifier,
  ChoiceCode,
  CommissionIndicator,
  ComponentCode,
  CostCenterCode,
  DepartmentCode,
  DepartmentLocationText,
  DivisionIdentifier,
  DivisionName,
  EmployeeTypeCode,
  EthnicGroupCode,
  FullTimePartTimeCode,
  FunctionalAreaDescriptionText,
  GradeCode,
  GrossBenefitAmount,
  HighestEducationLevelCode,
  HumanResourcesGeographicLocationCode,
  HumanResourcesRepName,
  LastIncreaseDate,
  LobIdentifier,
  LocationCode,
  ManagerElectronicAddressText,
  ManagerIdentifier,
  ManagerName,
  ManagerPhoneNumberText,
  NetPayableAmount,
  OccupationCode,
  OrganizationGroupIdentifier,
  PayFrequencyCode,
  PayGroupIdentifier,
  PhoneNumberText,
  PayrollEmployeeIdentifier,
  PlanCode,
  PositionEntryCode,
  ProfessionalExperienceDate,
  SectorCode,
  SubscriberIdentifier,
  SupervisorIdentifier,
  TaxLocationDescriptionText,
  TerminationCode,
  TerminationDescriptionText,
  WagePeriodIdentifier,
  WageRate,
  WalkerFunctionalAreaAddress,
  WBSCode,
  WorkersCompensationLocationCode,
  DepartmentDescriptionText,
  DivisionCode,
  JobCode,
  JobDescriptionText,
  WarehouseActionCode,
  WarehouseCurrentRowIndicator,
  WarehouseLoadTimestamp,
  AccidentStateCode,
  CaseNumberIdentifier,
  DiagnosisConditionDescriptionText,
  ElectronicAddressText,
  FacilityCode,
  FaxNumberText,
  FirstOfficeVisitDate,
  HomePhoneNumberText,
  LastHireDate,
  LastWorkedDate,
  LeaveStartDate,
  MedicalCategoryDescriptionText,
  MiddleInitialName,
  NextTreatmentDate,
  ProviderCityName,
  ProviderFaxNumberText,
  ProviderFirstGivenName,
  ProviderLastName,
  ProviderMiddleInitialName,
  ProviderPhoneNumberText,
  ProviderPostalCode,
  ProviderStateCode,
  SupervisorName,
  SupervisorPhoneNumberText,
  TaxpayerIdentifier,
  TaxpayerTypeCode,
  WorkPhoneNumberText,
  WorkedHoursQuantity,
  AnnualSalaryAmount,
  CityName,
  EmployeeAdjustedHireDate,
  EmployeeBirthDate,
  EmployeeGEnderCode,
  EmployeeOriginalHireDate,
  EmployeeStatusCode,
  FirstGivenName,
  FirstLineAddress,
  LastName,
  LastPayIncreaseDate,
  MaritalStatusCode,
  MedicalPlanCode,
  OriginalBenefitDate,
  PayRate,
  PostalCode,
  ProcessLevelCode,
  SalaryClassIdentifier,
  SecondLineAddress,
  StateCode,
  STDPlanCode,
  STDStartDate,
  WorkStateCode,
  FICATaxableIdentifier,
  FullTimeEquivalentQuantity,
  HighCompensationIndicator
 From dwMapRecord8ArchiveHistory
 Where mapArchiveIsCurrent = 1
  And CustomerIdentifier = (Select SourceExternalID
 From mapEmployers me
 Inner Join mapJobs mj On me.mapEmployersID = mj.mapEmployersID
 Where mj.mapJobsID = @intJobID)

 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

End Try

Begin Catch
 --Get the SP Name
 SELECT @varSPName = OBJECT_NAME(@@PROCID)

 -- Store the Error Message in the var
 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)
 --This will Raise the Error with the SP Name :: Error Message Set Above
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

 /*************************************************************************
 Log Error and Conclude Job Logging to mapDataProcessorMonitor
 *************************************************************************/
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0

 RaisError(@varMessage, 16, 1)

End Catch

End

go
dba.stagetodbo
go
