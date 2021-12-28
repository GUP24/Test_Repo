Create Procedure  [STAGE].sp_DataIO_Move_FML_to_DataIO_HCALawson_RunTest (   
 @intClientID int,   
 @intJobID int,   
 @intSystemID int,   
 @intDirectionFlag int)   
  
As Begin   
   
/******************************************************************   
Purpose : This Proc will populate the HCA DataIO table(s) with FLM data   
   
Table(s):  DataIOFMLEvent   
   DataIOFMLEmployee  
   DataIOFMLLeave  
   DataIOFMLLeaveProtectionStatus  
   DataIOFMLRefLeaveClassification  
   DataIOFMLRefLeaveProtectionType  
   DataIOFMLPolicyHolderReportGroup     
   DataIOFMLRefLeaveProtectionType  
   DataIOFMLRefProtectionStatusReason  
   dwMapRecord8  
  
Inputs : mapClientID   
   mapJobID   
   mapSystemID   
   mapDirectionFlag   
   
Returns : None   
   
Authors : Sean Macklin 22-Aug-2011  
   
History:   
   
Notes:   
   
*******************************************************************/   
   
Declare @intError int   
Declare @varMessage varchar(2000)   
Declare @varSPName varchar(100)   
Declare @varLogMsg varchar(255)   
Declare @varDWGroupID varchar(20)   
Declare @varClientGroupID varchar(20)   
  
Declare @intJobRunLogID int   
Declare @vcRegValue varchar(255)   
Declare @dteRunDate Char(8)   
  
Set @varSPName = (Select Name From SysObjects Where ID = @@PROCID)   
  
Set DateFormat MDY   
  
Begin Try   
  
 /******************************************************************   
  Get JobRunLogID   
 *******************************************************************/   
 Set @varLogMsg = 'Get JobRunLogID'  
  
 Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'CurrentJobRunLogID', @vcRegValue Output   
  
 Set @intJobRunLogID = @vcRegValue   
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
 /******************************************************************   
  Set Run Date   
 *******************************************************************/   
 Set @varLogMsg = 'Set Run Date'   
  
 Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue Output   
  
 If (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)   
 Begin  
  Set @dteRunDate = Convert(VarChar,GetDate(),112)  
 End  
 Else  
 Begin  
  Set @dteRunDate = Convert(VarChar,CONVERT(datetime, @vcRegValue),112)  
 End  
  
 Set @vcRegValue = NULL   
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
 /*************************************************************************   
  Move FML data into the DataIOFMLEvent table   
 *************************************************************************/   
  
 Set @varLogMsg = 'Move FML data into the DataIOFMLEvent table'   
  
 Insert Into DataIOFMLEvent (   
  mapJobID,  
  mapJobRunLogID,  
  mapDirectionFlag,  
  mapSystemID,  
  mapClientID,  
  mapRecordType,  
  mapActionCode,  
  mapErrorCode,  
  mapDataChangeDate,  
  EmployeePartyID,  
  EventID,  
  BeginDate,  
  EndDate,  
  ProjectedEndDate,  
  RequestDate,  
  LastWorkDate,  
  RTWDate,  
  RTWDateTypeCode,  
  HoursLast12MonthsQuantity,  
  OpenLeaveIndicatorCode,  
  ClosedReasonCode,  
  EmployerApprovedLeaveIndicatorCode,  
  ChronicConditionIndicatorCode,  
  SicknessAccidentIndicatorCode,  
  STDNotificationDate,  
  ReasonForLeaveID,  
  ReasonForLeaveDetailedID,  
  ServiceAgreementID,  
  LeaveApproverName,  
  LeaveInitiatorName,  
  IntakeCompleteTimestamp,  
  CreateUserID,  
  UpdateUserID,  
  CreateDate,  
  UpdateDate)  
 Select  
  @intJobID,  
  @intJobRunLogID,  
  @intDirectionFlag,  
  @intSystemID,  
  @intClientID,  
  NULL,  
  NULL,  
  NULL,  
  EV.mapJobRunDate,  
  EV.FMLEmployee_PartyID,  
  EV.EventID,  
  EV.BeginDate,  
  EV.EndDate,  
  EV.ProjectedEndDate,  
  EV.RequestDate,  
  EV.LastWorkDate,  
  EV.RTWDate,  
  IsNull (EV.RTWDateTypeCode,''),  
  EV.HoursLast12MonthsQuantity,  
  EV.OpenLeaveIndicatorCode,  
  EV.ClosedReasonCode,  
  EV.EmployerApprovedLeaveIndicatorCode,  
  EV.ChronicConditionIndicatorCode,  
  EV.SicknessAccidentIndicatorCode,  
  EV.STDNotificationDate,  
  EV.FMLRefReasonForLeave_ID,  
  EV.FMLRefReasonForLeaveDescription_ID,  
  EV.ServiceAgreementID,  
  EV.LeaveApproverName,  
  EV.LeaveInitiatorName,  
  EV.IntakeCompleteTimestamp,  
  EV.CreateUserID,  
  EV.UpdateUserID,  
  EV.CreateDate,  
  EV.UpdateDate  
 From FMLEvent EV   
 Where EV.mapJobID = 1642   
  And Convert(VarChar,EV.mapJobRunDate,112) = @dteRunDate   
 --  And @dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112)    
 --  And @dteRunDate < Convert (Char(8),Cast (Ev.EndDate As DateTime),112)    
  And ISNULL(HistoricIndicatorCode,'N') <> 'Y'  
  And    
  (    
   (@dteRunDate >= Convert (Char(8),Cast (Ev.BeginDate As DateTime),112)    
    And     
   @dteRunDate <= Convert (Char(8),Cast (Ev.EndDate As DateTime),112))    
       
   Or DateDiff(dd, UpdateDate, @dteRunDate) < 2    
  )    
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
 /*************************************************************************   
  Move FML data into the DataIOFMLLeave table   
 *************************************************************************/   
    
 Set @varLogMsg = 'Move FML data into the DataIOFMLLeave table'   
    
 Insert Into DataIOFMLLeave (   
  mapJobID,  
  mapJobRunLogID,  
  mapDirectionFlag,  
  mapSystemID,  
  mapClientID,  
  mapRecordType,  
  mapActionCode,  
  mapErrorCode,  
  mapDataChangeDate,  
  PeriodID,  
  PhaseID,  
  ClassificationID,  
  WorkScheduleID,  
  EventID,  
  BeginDate,  
  EndDate,  
  RequestDate,  
  PeriodTypeCode,  
  CancelledIndicatorCode,  
  HoursPerWeekScheduledOffQuantity,  
  CreateDate,  
  UpdateDate)   
 Select  
  @intJobID,  
  @intJobRunLogID,  
  @intDirectionFlag,  
  @intSystemID,  
  @intClientID,  
  NULL,  
  NULL,  
  NULL,  
  EP.mapJobRunDate,  
  EP.PeriodID,  
  EP.PhaseID,  
  EP.FMLRefLeavePeriodClassification_ClassificationID,  
  EP.WorkScheduleID,  
  EP.FMLEvent_EventID,  
  EP.BeginDate,  
  EP.EndDate,  
  EP.RequestDate,  
  EP.PeriodTypeCode,  
  EP.CancelledIndicatorCode,  
  EP.HoursPerWeekScheduledOffQuantity,  
  EP.CreateDate,  
  EP.UpdateDate  
 From FMLEventLeavePeriod EP   
 Where EP.mapJobID = 1642   
  And Convert(VarChar,EP.mapJobRunDate,112) = @dteRunDate   
--  And @dteRunDate >= Convert (Char(8),Cast (EP.BeginDate As DateTime),112)  
--  And @dteRunDate < Convert (Char(8),Cast (EP.EndDate As DateTime),112)  
  And EP.PeriodID = (Select Top 1  EP2.PeriodID  
       From FMLEventLeavePeriod EP2  
       Where EP.mapJobID = EP2.mapJobID  
        And Convert(VarChar,EP.mapJobRunDate,112) = EP2.mapJobRunDate  
        And EP.FMLEvent_EventID = EP2.FMLEvent_EventID  
        And @dteRunDate >= Convert (Char(8),Cast (EP2.BeginDate As DateTime),112)  
        And EP2.PeriodTypeCode = 'FULL'  
       Order By  
         EP2.UpdateDate Desc)           
         --Case EP2.FMLRefLeavePeriodClassification_ClassificationID When 0 Then 0 Else 1 End,  
         --EP2.EndDate Desc,  
         --EP2.BeginDate Desc)  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
 /*************************************************************************   
  Move FML data into the DataIOFMLLeaveProtectionStatus table   
 *************************************************************************/   
  
 Set @varLogMsg = 'Move FML data into the DataIOFMLLeaveProtectionStatus table'   
  
 Insert Into DataIOFMLLeaveProtectionStatus (   
  mapJobID,  
  mapJobRunLogID,  
  mapDirectionFlag,  
  mapSystemID,  
  mapClientID,  
  mapRecordType,  
  mapActionCode,  
  mapErrorCode,  
  mapDataChangeDate,  
  EventID,  
  PeriodID,  
  ProtectionTypeID,  
  ProtectionStatusID,  
  ProtectionStatusDescription,  
  ProtectionStatusReasonID,  
  DaysProtectionAvailable,  
  HoursProtectionAvailable,  
  MinutesProtectionAvailable,  
  WeeksProtectionAvailable,  
  DaysProtectionTaken,  
  HoursProtectionTaken,  
  MinutesProtectionTaken,  
  WeeksProtectionTaken,  
  CreateDate,  
  UpdateDate)   
 Select   
  @intJobID,  
  @intJobRunLogID,  
  @intDirectionFlag,  
  @intSystemID,  
  @intClientID,  
  NULL,  
  NULL,  
  NULL,  
  EPPS.mapJobRunDate,  
  EPPS.FMLEvent_EventID,  
  EPPS.FMLEventLeavePeriod_PeriodID,  
  EPPS.ProtectionTypeID,  
  EPPS.ProtectionStatusID,  
  EPPS.ProtectionStatusDescription,  
  EPPS.FLMRefProtectionStatusReason_ID,  
  EPPS.DaysProtectionAvailable,  
  EPPS.HoursProtectionAvailable,  
  EPPS.MinutesProtectionAvailable,  
  EPPS.WeeksProtectionAvailable,  
  EPPS.DaysProtectionTaken,  
  EPPS.HoursProtectionTaken,  
  EPPS.MinutesProtectionTaken,  
  EPPS.WeeksProtectionTaken,  
  EPPS.CreateDate,  
  EPPS.UpdateDate  
 From FMLEventLeavePeriodProtectionStatus EPPS   
 Where EPPS.mapJobID = 1642   
  And Convert(VarChar,EPPS.mapJobRunDate,112) = @dteRunDate   
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
 /*************************************************************************                                      
 Move FML data into the DataIOFMLRefLeaveClassification table                                      
 *************************************************************************/                                       
               
 Set @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveClassification table'                             
                                      
 Insert Into DataIOFMLRefLeaveClassification (          
  mapJobID,  
  mapJobRunLogID,  
  mapDirectionFlag,  
  mapSystemID,  
  mapClientID,  
  mapRecordType,  
  mapActionCode,  
  mapErrorCode,  
  ClassificationID,  
  ShortDescription,  
  LongDescription,  
  FMLACoverageIndicatorCode,  
  OtherCoverageIndicatorCode,  
  STDCoverageIndicatorCode,  
  StatusProtectionsIndicatorCode,  
  WorkersCompensationIndicatorCode,  
  MaintainedByMethodCode,  
  ActiveIndicatorCode,  
  CreateRecordUserId,  
  UpdateRecordUserId,  
  CreateDate,  
  UpdateDate)          
 Select  
  @intJobID,  
  @intJobRunLogID,  
  @intDirectionFlag,  
  @intSystemID,  
  @intClientID,  
  NULL,  
  NULL,  
  NULL,  
  REFCLS.ClassificationID,  
  REFCLS.ShortDescription,  
  REFCLS.LongDescription,  
  REFCLS.FMLACoverageIndicatorCode,  
  REFCLS.OtherCoverageIndicatorCode,  
  REFCLS.STDCoverageIndicatorCode,  
  REFCLS.StatusProtectionsIndicatorCode,  
  REFCLS.WorkersCompensationIndicatorCode,  
  REFCLS.MaintainedByMethodCode,  
  REFCLS.ActiveIndicatorCode,  
  REFCLS.CreateRecordUserId,  
  REFCLS.UpdateRecordUserId,  
  REFCLS.CreateDate,  
  REFCLS.UpdateDate  
 From FMLRefLeavePeriodClassification REFCLS  
 Where REFCLS.mapJobID = 1642                                      
  And Convert(VarChar,REFCLS.mapJobRunDate,112) = @dteRunDate   
  
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
 /*************************************************************************   
  Move FML data into the DataIOFMLEmployee table   
 *************************************************************************/   
  
 Set @varLogMsg = 'Move FML data into the DataIOFMLEmployee table'   
  
 Insert Into DataIOFMLEmployee (   
  mapJobID,  
  mapJobRunLogID,  
  mapDirectionFlag,  
  mapSystemID,  
  mapClientID,  
  mapRecordType,  
  mapActionCode,  
  mapErrorCode,  
  mapDataChangeDate,  
  PartyID,  
  EmployerPartyId,  
  Prefix,  
  Suffix,  
  LastName,  
  FirstName,  
  MiddleName,  
  Gender,  
  DateOfBirth,  
  MaritalStatus,  
  TaxPayerID,  
  TaxPayerIDType,  
  PartyIDLocationCode,  
  EmployeeID,  
  JobTitle,  
  OriginalHireDate,  
  HireDate,  
  STDCoverageBeginDate,  
  EconomicHardshipIndicatorCode,  
  SpouseEmployedBySameEmployerIndicator,  
  KeyEmployeeIndicator,  
  ReportGroupId,  
  EarningsTypeCode,  
  WeekEarningsAmount,  
  CreateDate,  
  UpdateDate)  
 Select Distinct  
  @intJobID,  
  @intJobRunLogID,  
  @intDirectionFlag,  
  @intSystemID,  
  @intClientID,  
  NULL,  
  NULL,  
  NULL,  
  IND.mapJobRunDate,  
  IND.PartyID,  
  IND.EmployerPartyId,  
  IND.Prefix,  
  IND.Suffix,  
  IND.LastName,  
  IND.FirstName,  
  IND.MiddleName,  
  IND.Gender,  
  IND.DateOfBirth,  
  IND.MaritalStatus,  
  TX.TaxPayerID,  
  TX.TaxPayerIDType,  
  EMP.PartyIDLocationCode,  
  EMP.EmployeeID,  
  EMP.JobTitle,  
  EMP.OriginalHireDate,  
  EMP.HireDate,  
  EMP.STDCoverageBeginDate,  
  EMP.EconomicHardshipIndicatorCode,  
  EMP.SpouseEmployedBySameEmployerIndicator,  
  EMP.KeyEmployeeIndicator,  
  EMP.ReportGroupId,  
  EMP.EarningsTypeCode,  
  EMP.WeekEarningsAmount,  
  IND.CreateDate,  
  IND.UpdateDate  
 From FMLEmployeeIndividual IND   
 Left Join FMLEmployeeTaxPayer TX  
  On IND.PartyID = TX.PartyId  
  And IND.mapJobID=TX.mapJobID  
  And Convert(VarChar,TX.mapJobRunDate,112) = @dteRunDate   
 Left Join FMLEmployeeEmploymentInfo EMP  
  On IND.PartyID = EMP.PartyId  
  And IND.mapJobID=EMP.mapJobID  
  And Convert(VarChar,EMP.mapJobRunDate,112) = @dteRunDate   
 Where IND.mapJobID = 1642   
  And Convert(VarChar,IND.mapJobRunDate,112) = @dteRunDate   
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR   
  
 /*************************************************************************     
 Move FML data into the DataIOFMLPolicyHolderReportGroup table     
 *************************************************************************/     
  
 Set @varLogMsg = 'Move FML data into the DataIOFMLPolicyHolderReportGroup table'     
  
 Insert Into DataIOFMLPolicyHolderReportGroup (     
  mapJobID,    
  mapJobRunLogID,    
  mapDirectionFlag,    
  mapSystemID,    
  mapClientID,    
  mapRecordType,    
  mapActionCode,    
  mapErrorCode,    
  mapDataChangeDate,    
  EmployeePartyID,     
  ReportGroupId,     
  BeginDate,     
  EndDate,     
  LongName,     
  ShortName,     
  CreateDate,     
  UpdateDate,     
  EmployerPartyID)    
 Select Distinct    
  @intJobID,    
  @intJobRunLogID,    
  @intDirectionFlag,    
  @intSystemID,    
  @intClientID,    
  NULL,    
  NULL,    
  NULL,    
  RG.mapJobRunDate,    
  RG.PartyID,     
  RG.ReportGroupId,     
  RG.BeginDate,     
  RG.EndDate,     
  RG.LongName,     
  RG.ShortName,     
  RG.CreateDate,     
  RG.UpdateDate,     
  RG.EmployerPartyID    
  From FMLPolicyHolderReportGroup RG      
 Where RG.mapJobID = 1642     
 And Convert(VarChar,RG.mapJobRunDate,112) = @dteRunDate     
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
  
 /*************************************************************************     
 Move FML data into the DataIOFMLRefLeaveProtectionType table     
 *************************************************************************/     
  
 Set @varLogMsg = 'Move FML data into the DataIOFMLRefLeaveProtectionType table'     
  
 Insert Into DataIOFMLRefLeaveProtectionType (     
  mapJobID,   
  mapJobRunLogID,   
  mapDirectionFlag,   
  mapSystemID,   
  mapClientID,   
  mapRecordType,   
  mapActionCode,   
  mapErrorCode,   
  mapDataChangeDate,   
  ProtectionTypeID,   
  PartyId,   
  SituationId,   
  FMLAConcurrentIndicatorCode,   
  SecondaryJurisdictionCode,   
  EntitlementModeCode,   
  FrequencyModeCode,   
  ProtectionJurisdictionTypeCode,   
  EntitlementDaysQuantity,   
  ProtectionEntitlementFrequencyQuantity,   
  ShortDescription,   
  LongDescription,   
  Comment,   
  ActiveIndicatorCode,   
  CreateRecordUserId,   
  UpdateRecordUserId,   
  CreateDate,   
  UpdateDate)    
 Select Distinct    
  @intJobID,    
  @intJobRunLogID,    
  @intDirectionFlag,    
  @intSystemID,    
  @intClientID,    
  NULL,    
  NULL,    
  NULL,    
  PT.mapJobRunDate,  
  PT.ProtectionTypeID,   
  PT.PartyId,   
  PT.SituationId,   
  PT.FMLAConcurrentIndicatorCode,   
  PT.SecondaryJurisdictionCode,   
  PT.EntitlementModeCode,   
  PT.FrequencyModeCode,   
  PT.ProtectionJurisdictionTypeCode,   
  PT.EntitlementDaysQuantity,   
  PT.ProtectionEntitlementFrequencyQuantity,   
  PT.ShortDescription,   
  PT.LongDescription,   
  PT.Comment,   
  PT.ActiveIndicatorCode,   
  PT.CreateRecordUserId,   
  PT.UpdateRecordUserId,   
  PT.CreateDate,   
  PT.UpdateDate      
 From FMLRefLeavePeriodProtectionType PT      
 Where PT.mapJobID = 1642     
 And Convert(VarChar,PT.mapJobRunDate,112) = @dteRunDate     
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR     
  
 /*************************************************************************     
 Move FML data into the DataIOFMLRefProtectionStatusReason table     
 *************************************************************************/     
  
 Set @varLogMsg = 'Move FML data into the DataIOFMLRefProtectionStatusReason table'     
  
 Insert Into DataIOFMLRefProtectionStatusReason (     
  mapJobID,   
  mapJobRunLogID,   
  mapDirectionFlag,   
  mapSystemID,   
  mapClientID,   
  mapRecordType,   
  mapActionCode,   
  mapErrorCode,   
  mapDataChangeDate,   
  ID,   
  StatusID,   
  ShortDescription,   
  LongDescription,   
  CreateDate,   
  UpdateDate)    
 Select Distinct    
  @intJobID,   
  @intJobRunLogID,   
  @intDirectionFlag,   
  @intSystemID,   
  @intClientID,   
  NULL,   
  NULL,   
  NULL,   
  PSR.mapJobRunDate,   
  PSR.ID,   
  PSR.StatusID,   
  PSR.ShortDescription,   
  PSR.LongDescription,   
  PSR.CreateDate,   
  PSR.UpdateDate     
 From FMLRefProtectionStatusReason PSR  
 Where PSR.mapJobID = 1642    
 And Convert(VarChar,PSR.mapJobRunDate,112) = @dteRunDate     
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR  
  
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
  LocationCode,  
  TaxpayerIdentifier,  
  EmployeeStatusCode)  
 Select Distinct  
  AH.mapDataChangeDate,   
  @intJobID,   
  AH.mapJobRunLogID,   
  1,   
  AH.mapSystemID,   
  AH.mapClientID,   
  AH.mapRecordType,   
  NULL,   
  NULL,   
  AH.CustomerIdentifier,   
  AH.EmployeeIdentifier,   
  AH.CompanyCode,   
  AH.LocationCode,   
  AH.TaxpayerIdentifier,  
  AH.EmployeeStatusCode  
 From dwMapRecord8ArchiveHistory AH   
 Inner Join DataIOFMLEmployee Emp  
  On Emp.mapJobID = @intJobId  
  And Emp.mapDirectionFlag = 1  
  And AH.TaxpayerIdentifier = Emp.TaxPayerID  
 Where AH.mapArchiveIsCurrent = 1   
  And AH.CustomerIdentifier = (Select SourceExternalID From mapEmployers me Inner Join mapJobs mj On me.mapEmployersID = mj.mapEmployersID Where mj.mapJobsID = 1642)  
    
  --And AH.mapRecordId = (Select Top 1 AH2.mapRecordId  
  --      From dwMapRecord8ArchiveHistory AH2  
  --      Left Outer Join tcsIndividualInfo TCS  
  --       On TCS.mapJobID = AH2.mapJobID  
  --       And TCS.EmployeeID = AH2.EmployeeIdentifier  
  --      Where AH2.mapArchiveIsCurrent = 1   
  --       And AH2.CustomerIdentifier = AH.CustomerIdentifier   
  --       And AH2.EmployeeIdentifier = AH.EmployeeIdentifier  
  --      Order By AH2.EmployeeIdentifier,  
  --        Case AH2.EmployeeStatusCode  
  --        When '01' Then 1  
  --        When '05' Then 1  
  --        When '02' Then 2  
  --        When '03' Then 3  
  --        When '04' Then 4  
  --        When '07' Then 5  
  --        When '08' Then 5  
  --        Else 6  
  --       End,  
  --       Case  
  --        When AH2.EmployeeStatusCode In ('07','08') Then TCS.EmployTerminationDate  
  --        Else TCS.WorkWeekScheduledHourQuantity  
  --       End,  
  --       Case  
  --        When AH2.EmployeeStatusCode In ('01','05','03') Then TCS.EmployHireDate  
  --        Else Null  
  --       End Desc,  
  --       Case  
  --        When AH2.EmployeeStatusCode In ('02','04') Then TCS.EmployHireDate  
  --        Else Null  
  --       End)  
  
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
